const socketIO = require('socket.io');
const jwt = require('jsonwebtoken');
const Message = require('../models/Message');
console.log("DEBUG Message Model:", Message);

const Conversation = require('../models/Conversation');
const userChatbotService = require('../services/openai/userChatbotService');
const sellerChatbotService = require('../services/openai/sellerChatbotService');
const logger = require('../utils/logger');

class SocketHandler {
  constructor(server) {
    this.io = socketIO(server, {
      cors: {
        origin: process.env.SOCKET_CORS_ORIGIN || '*',
        methods: ['GET', 'POST'],
      },
    });

    this.userSockets = new Map(); // userId -> socketId
    this.setupMiddleware();
    this.setupEventHandlers();
  }

  setupMiddleware() {
    // Authentication middleware
    this.io.use(async (socket, next) => {
      try {
        const token =
          socket.handshake.auth?.token || socket.handshake.query?.token;
        if (!token) {
          logger.error('Socket auth error: missing token');
          return next(new Error('Authentication error'));
        }

        const decoded = jwt.verify(token, process.env.JWT_SECRET);

        // 🔥 Lấy userId từ nhiều dạng payload khác nhau
        let userId =
          decoded.userId ||
          decoded.id ||
          decoded._id ||
          (decoded.user && (decoded.user._id || decoded.user.id));

        // 🔥 Lấy role
        let role =
          decoded.role ||
          decoded.userRole ||
          (decoded.user && decoded.user.role) ||
          'buyer';

        if (!userId) {
          logger.error(
            'Socket auth error: no userId in token payload',
            decoded
          );
          return next(new Error('Authentication error'));
        }

        socket.userId = String(userId);
        socket.userRole = role;

        logger.info(
          `Socket auth success userId=${socket.userId}, role=${socket.userRole}`
        );

        next();
      } catch (error) {
        logger.error('Socket auth error:', error);
        next(new Error('Authentication error'));
      }
    });
  }

  setupEventHandlers() {
    this.io.on('connection', (socket) => {
      logger.info(
        `User connected: ${socket.userId} (${socket.userRole})`
      );

      // Store socket connection
      this.userSockets.set(socket.userId, socket.id);

      // Join user's personal room
      socket.join(`user:${socket.userId}`);

      // Join all user's conversations
      this.joinUserConversations(socket);

      // Setup event listeners based on role
      if (socket.userRole === 'user' || socket.userRole === 'buyer') {
        this.setupUserEvents(socket);
      } else if (socket.userRole === 'seller') {
        this.setupSellerEvents(socket);
      }

      // Common events
      this.setupCommonEvents(socket);

      socket.on('disconnect', () => {
        logger.info(`User disconnected: ${socket.userId}`);
        this.userSockets.delete(socket.userId);
      });
    });
  }

  async joinUserConversations(socket) {
    try {
      const conversations = await Conversation.find({
        $or: [{ userId: socket.userId }, { sellerId: socket.userId }],
        isActive: true,
      });

      conversations.forEach((conv) => {
        socket.join(`conversation:${conv._id}`);
      });

      logger.info(
        `User ${socket.userId} joined ${conversations.length} conversations`
      );
    } catch (error) {
      logger.error('Error joining conversations:', error);
    }
  }

  setupUserEvents(socket) {
  //-----------------------------------------
  // ⭐ CHATBOT INIT — tạo conversation chatbot nếu chưa có
  //-----------------------------------------
  socket.on("chatbot:init", async () => {
    try {
      // Tìm conversation chatbot của user
      let conv = await Conversation.findOne({
        userId: socket.userId,
        type: "chatbot",
        isActive: true,
      });

      // Nếu chưa có → tạo mới
      if (!conv) {
        conv = await Conversation.create({
          userId: socket.userId,
          sellerId: null,       // chatbot không có seller
          type: "chatbot",
          isActive: true,
          lastMessage: {
            content: "",
            type: "text",
            senderRole: "ai",
            timestamp: new Date(),
          },
        });
      }

      // Join room
      socket.join(`conversation:${conv._id}`);

      // Trả conversationId về Flutter
      socket.emit("chatbot:ready", {
        conversationId: conv._id.toString(),
      });

      logger.info(`Chatbot session ready for user ${socket.userId}`);

    } catch (err) {
      logger.error("chatbot:init error:", err);
      socket.emit("error", { message: "Chatbot init error" });
    }
  });

  //-----------------------------------------
  // ⭐ USER GỬI TIN NHẮN CHO SELLER
  //-----------------------------------------
  socket.on("user:send_message", async (data) => {
    try {
      await this.handleUserMessage(socket, data);
    } catch (error) {
      socket.emit("error", { message: "Failed to send message" });
      logger.error("User message error:", error);
    }
  });

  //-----------------------------------------
  // ⭐ USER CHAT WITH CHATBOT
  //-----------------------------------------
  socket.on("user:chatbot_query", async (data) => {
    try {
      await this.handleUserChatbot(socket, data);
    } catch (error) {
      socket.emit("error", { message: "Chatbot error" });
      logger.error("User chatbot error:", error);
    }
  });

  //-----------------------------------------
  // ⭐ TYPING INDICATOR
  //-----------------------------------------
  socket.on("user:typing", async (data) => {
    const { conversationId } = data;
    socket.to(`conversation:${conversationId}`).emit("user:typing", {
      conversationId,
      userId: socket.userId,
    });
  });
}


  setupSellerEvents(socket) {
    // Send message to customer
    socket.on('seller:send_message', async (data) => {
      try {
        await this.handleSellerMessage(socket, data);
      } catch (error) {
        socket.emit('error', { message: 'Failed to send message' });
        logger.error('Seller message error:', error);
      }
    });

    // Request AI product suggestions
    socket.on('seller:request_ai_suggestion', async (data) => {
      try {
        await this.handleSellerAISuggestion(socket, data);
      } catch (error) {
        socket.emit('error', { message: 'AI suggestion error' });
        logger.error('Seller AI error:', error);
      }
    });

    // Generate draft order
    socket.on('seller:generate_draft_order', async (data) => {
      try {
        await this.handleGenerateDraftOrder(socket, data);
      } catch (error) {
        socket.emit('error', { message: 'Draft order error' });
        logger.error('Draft order error:', error);
      }
    });

    // Confirm order
    socket.on('seller:confirm_order', async (data) => {
      try {
        await this.handleConfirmOrder(socket, data);
      } catch (error) {
        socket.emit('error', { message: 'Order confirmation error' });
        logger.error('Order confirm error:', error);
      }
    });

    // Typing indicator
    socket.on('seller:typing', async (data) => {
      const { conversationId } = data;
      socket.to(`conversation:${conversationId}`).emit('seller:typing', {
        conversationId,
        sellerId: socket.userId,
      });
    });
  }

  setupCommonEvents(socket) {
    // Mark message as read
    socket.on('message:read', async (data) => {
      try {
        const { messageId } = data;
        await Message.findByIdAndUpdate(messageId, {
          $push: {
            readBy: {
              userId: socket.userId,
              readAt: new Date(),
            },
          },
          status: 'read',
        });

        socket
          .to(`conversation:${data.conversationId}`)
          .emit('message:read', {
            messageId,
            userId: socket.userId,
          });
      } catch (error) {
        logger.error('Mark read error:', error);
      }
    });

    // Join conversation
    socket.on('join_conversation', async (data) => {
      const { conversationId } = data;
      socket.join(`conversation:${conversationId}`);
    });

    // Leave conversation
    socket.on('leave_conversation', async (data) => {
      const { conversationId } = data;
      socket.leave(`conversation:${conversationId}`);
    });
  }

  async handleUserMessage(socket, data) {
    const { conversationId, message, type = 'text' } = data;

    // Create message
    const newMessage = await Message.create({
      conversationId,
      senderId: socket.userId,
      senderModel: 'User',
      senderRole: 'user',
      type,
      content: message,
      status: 'sent',
    });

    // Update conversation
    await Conversation.findByIdAndUpdate(conversationId, {
      'lastMessage.content': message,
      'lastMessage.type': type,
      'lastMessage.senderId': socket.userId,
      'lastMessage.senderRole': 'user',
      'lastMessage.timestamp': new Date(),
      $inc: { 'unreadCount.seller': 1 },
    });

    // Emit to conversation room
    this.io.to(`conversation:${conversationId}`).emit('message:received', {
      message: newMessage,
      conversationId,
    });

    // Send notification to seller
    const conversation = await Conversation.findById(conversationId);
    if (conversation?.sellerId) {
      this.io
        .to(`user:${conversation.sellerId}`)
        .emit('notification:new_message', {
          conversationId,
          from: socket.userId,
          message: message.substring(0, 100),
        });
    }
  }

  async handleUserChatbot(socket, data) {
    const { message, conversationId } = data;

    // Get conversation history
    const history = await this.getConversationHistory(conversationId, 10);

    // Get AI response
    const aiResponse = await userChatbotService.generateResponse(
      message,
      history,
      { userId: socket.userId }
    );

    // Save user message
    await Message.create({
      conversationId,
      senderId: socket.userId,
      senderModel: 'User',
      senderRole: 'user',
      type: 'text',
      content: message,
    });

    // Save AI response
    const aiMessage = await Message.create({
      conversationId,
      senderId: 'bot',
      senderModel: 'Bot',
      senderRole: 'bot',
      type: 'text',
      content: aiResponse.message,
      isAiGenerated: true,
      aiMetadata: {
        model: 'gpt-4-turbo',
        tokensUsed: aiResponse.tokensUsed,
        intent: aiResponse.intent,
      },
    });

    // If products suggested, send them (lưu thêm message nếu cần)
    if (aiResponse.products && aiResponse.products.length > 0) {
      await Message.create({
        conversationId,
        senderId: 'bot',
        senderModel: 'Bot',
        senderRole: 'bot',
        type: 'products',
        isAiGenerated: true,
        // TODO: lưu products trong field riêng nếu muốn
      });
    }

    // Update conversation
    await Conversation.findByIdAndUpdate(conversationId, {
      'lastMessage.content': aiResponse.message,
      'lastMessage.type': 'text',
      'lastMessage.senderRole': 'bot',
      'lastMessage.timestamp': new Date(),
    });

    // Emit response
    socket.emit('chatbot:response', {
      message: aiResponse.message,
      products: aiResponse.products,
      intent: aiResponse.intent,
      conversationId,
    });
  }

  async handleSellerMessage(socket, data) {
    const { conversationId, message, type = 'text', productId, orderId } = data;

    const messageData = {
      conversationId,
      senderId: socket.userId,
      senderModel: 'Seller',
      senderRole: 'seller',
      type,
      content: message,
      status: 'sent',
    };

    // Add product info if type is 'product'
    if (type === 'product' && productId) {
      const Product = require('../models/Product');
      const product = await Product.findById(productId);
      if (product) {
        messageData.product = {
          productId: product._id,
          productName: product.name,
          productImage: product.image,
          productPrice: product.price,
          productWeight: product.unit,
        };
      }
    }

    // Add order info if type is 'order'
    if (type === 'order' && orderId) {
      const Order = require('../models/Order');
      const order = await Order.findById(orderId);
      if (order) {
        messageData.order = {
          orderId: order._id,
          orderNumber: order.orderNumber,
          totalAmount: order.total,
          status: order.status,
        };
      }
    }

    const newMessage = await Message.create(messageData);

    // Update conversation
    await Conversation.findByIdAndUpdate(conversationId, {
      'lastMessage.content': message,
      'lastMessage.type': type,
      'lastMessage.senderId': socket.userId,
      'lastMessage.senderRole': 'seller',
      'lastMessage.timestamp': new Date(),
      $inc: { 'unreadCount.user': 1 },
    });

    // Emit to conversation room
    this.io.to(`conversation:${conversationId}`).emit('message:received', {
      message: newMessage,
      conversationId,
    });

    // Send notification to user
    const conversation = await Conversation.findById(conversationId);
    if (conversation?.userId) {
      this.io
        .to(`user:${conversation.userId}`)
        .emit('notification:new_message', {
          conversationId,
          from: socket.userId,
          shopName: conversation.shopName,
        });
    }
  }

  async handleSellerAISuggestion(socket, data) {
    const { conversationId, customerMessage } = data;

    const conversation = await Conversation.findById(conversationId);
    if (!conversation) {
      return socket.emit('error', { message: 'Conversation not found' });
    }

    // Get conversation history
    const history = await this.getConversationHistory(conversationId, 15);

    // Get AI analysis and suggestions
    const aiAnalysis = await sellerChatbotService.analyzeCustomerMessage(
      customerMessage,
      socket.userId,
      history
    );

    // Emit suggestions to seller
    socket.emit('seller:ai_suggestion', {
      analysis: aiAnalysis.analysis,
      products: aiAnalysis.suggestedProducts,
      customerIntent: aiAnalysis.customerIntent,
      conversationId,
    });
  }

  async handleGenerateDraftOrder(socket, data) {
    const { conversationId } = data;

    const conversation = await Conversation.findById(conversationId);
    if (!conversation) {
      return socket.emit('error', { message: 'Conversation not found' });
    }

    // Generate draft order using AI
    const draftOrderData = await sellerChatbotService.generateDraftOrder(
      conversationId,
      socket.userId,
      conversation.userId
    );

    if (!draftOrderData.success) {
      return socket.emit('seller:draft_order_error', {
        message: draftOrderData.message,
      });
    }

    // Emit draft order to seller for confirmation
    socket.emit('seller:draft_order_generated', {
      draftOrder: draftOrderData.draftOrder,
      aiSuggestion: draftOrderData.aiSuggestion,
      summary: draftOrderData.summary,
      conversationId,
    });
  }

  async handleConfirmOrder(socket, data) {
    const { conversationId, draftOrder } = data;
    const Order = require('../models/Order');

    // Create actual order
    const newOrder = await Order.create({
      ...draftOrder,
      status: 'pending',
      createdBy: socket.userId,
      confirmedAt: new Date(),
    });

    // Send order message to conversation
    await Message.create({
      conversationId,
      senderId: socket.userId,
      senderModel: 'Seller',
      senderRole: 'seller',
      type: 'order',
      content: `Đơn hàng #${newOrder.orderNumber} đã được tạo`,
      order: {
        orderId: newOrder._id,
        orderNumber: newOrder.orderNumber,
        totalAmount: newOrder.total,
        status: newOrder.status,
      },
    });

    // Update conversation order status
    await Conversation.findByIdAndUpdate(conversationId, {
      orderStatus: 'pending',
      'lastMessage.content': `Đơn hàng #${newOrder.orderNumber}`,
      'lastMessage.type': 'order',
      'lastMessage.timestamp': new Date(),
    });

    // Emit to both parties
    this.io.to(`conversation:${conversationId}`).emit('order:created', {
      order: newOrder,
      conversationId,
    });

    // Send notification to customer
    const conversation = await Conversation.findById(conversationId);
    if (conversation?.userId) {
      this.io
        .to(`user:${conversation.userId}`)
        .emit('notification:order_created', {
          orderId: newOrder._id,
          orderNumber: newOrder.orderNumber,
          shopName: conversation.shopName,
        });
    }
  }

  async getConversationHistory(conversationId, limit = 10) {
    const messages = await Message.find({ conversationId })
      .sort({ createdAt: -1 })
      .limit(limit)
      .lean();

    return messages.reverse().map((msg) => ({
      role: msg.senderRole === 'bot' ? 'assistant' : 'user',
      content: msg.content || `[${msg.type} message]`,
    }));
  }
}

module.exports = SocketHandler;
