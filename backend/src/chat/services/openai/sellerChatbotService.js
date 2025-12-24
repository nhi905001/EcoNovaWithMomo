const openaiService = require('./openaiService');
const Product = require('../../models/Product');
const Order = require('../../models/Order');
const Message = require('../../models/Message');
const logger = require('../../utils/logger');

class SellerChatbotService {
  constructor() {
    this.systemPrompt = `Bạn là trợ lý AI thông minh hỗ trợ người bán hàng trên EcoNova.

NHIỆM VỤ:
- Phân tích nhu cầu của khách hàng từ tin nhắn
- Gợi ý sản phẩm phù hợp từ kho hàng
- Hỗ trợ tạo đơn hàng tự động
- Đề xuất giá bán và khuyến mãi
- Gợi ý cách chăm sóc khách hàng

PHONG CÁCH:
- Chuyên nghiệp, hiệu quả
- Cung cấp thông tin rõ ràng, có số liệu
- Đưa ra gợi ý cụ thể, dễ thực hiện

QUY TẮC:
- Luôn phân tích ý định mua của khách hàng
- Gợi ý 2-3 sản phẩm tốt nhất từ kho
- Tính toán tổng giá trị đơn hàng
- Đề xuất sản phẩm bổ sung để tăng doanh số
- Cảnh báo nếu sản phẩm sắp hết hàng`;
  }

  /**
   * Analyze customer message and suggest products
   */
  async analyzeCustomerMessage(customerMessage, sellerId, conversationHistory = []) {
    try {
      // Get seller's products
      const products = await Product.find({ 
        sellerId: sellerId,
        isActive: true,
        stock: { $gt: 0 }
      }).sort({ popularity: -1 });

      // Build analysis prompt
      const messages = [
        { role: 'system', content: this.systemPrompt },
        {
          role: 'system',
          content: `Sản phẩm có sẵn trong kho:\n${this.formatProductInventory(products)}`
        },
        ...conversationHistory,
        {
          role: 'user',
          content: `Phân tích tin nhắn của khách hàng và gợi ý sản phẩm:\n"${customerMessage}"`
        }
      ];

      // Get AI analysis
      const aiResponse = await openaiService.generateCompletion(messages, {
        temperature: 0.6
      });

      // Extract mentioned products
      const suggestedProducts = this.matchProductsFromAnalysis(
        aiResponse.content, 
        products
      );

      return {
        analysis: aiResponse.content,
        suggestedProducts: suggestedProducts,
        customerIntent: this.detectCustomerIntent(customerMessage),
        tokensUsed: aiResponse.tokensUsed
      };
    } catch (error) {
      logger.error('Seller chatbot analysis error:', error);
      throw error;
    }
  }

  /**
   * Generate draft order from conversation
   */
  async generateDraftOrder(conversationId, sellerId, customerId) {
    try {
      // Get recent messages from conversation
      const messages = await Message.find({ 
        conversationId: conversationId 
      })
        .sort({ createdAt: -1 })
        .limit(20)
        .populate('product.productId');

      // Extract product mentions and quantities
      const orderItems = await this.extractOrderItems(messages, sellerId);

      if (orderItems.length === 0) {
        return {
          success: false,
          message: 'Không tìm thấy sản phẩm nào trong cuộc hội thoại'
        };
      }

      // Calculate totals
      const subtotal = orderItems.reduce((sum, item) => 
        sum + (item.price * item.quantity), 0
      );
      
      const shippingFee = subtotal >= 200000 ? 0 : 30000;
      const total = subtotal + shippingFee;

      // Create draft order
      const draftOrder = {
        customerId: customerId,
        sellerId: sellerId,
        items: orderItems,
        subtotal: subtotal,
        shippingFee: shippingFee,
        total: total,
        status: 'draft',
        source: 'chat_ai_generated',
        conversationId: conversationId
      };

      // Get AI suggestion for the order
      const aiSuggestion = await this.getOrderSuggestions(draftOrder, messages);

      return {
        success: true,
        draftOrder: draftOrder,
        aiSuggestion: aiSuggestion,
        summary: {
          itemCount: orderItems.length,
          subtotal: subtotal,
          shippingFee: shippingFee,
          total: total
        }
      };
    } catch (error) {
      logger.error('Draft order generation error:', error);
      throw error;
    }
  }

  /**
   * Suggest optimal pricing and promotions
   */
  async suggestPricingStrategy(productId, customerHistory = []) {
    try {
      const product = await Product.findById(productId);
      if (!product) {
        throw new Error('Product not found');
      }

      // Analyze customer purchase history
      const customerValue = this.calculateCustomerValue(customerHistory);

      const messages = [
        { role: 'system', content: this.systemPrompt },
        {
          role: 'user',
          content: `Gợi ý chiến lược giá cho sản phẩm:
          - Tên: ${product.name}
          - Giá gốc: ${product.price}VNĐ
          - Tồn kho: ${product.stock} ${product.unit}
          - Giá trị khách hàng: ${customerValue}
          
          Đề xuất: giá bán, khuyến mãi, combo`
        }
      ];

      const aiResponse = await openaiService.generateCompletion(messages, {
        temperature: 0.7
      });

      return {
        suggestion: aiResponse.content,
        product: product,
        tokensUsed: aiResponse.tokensUsed
      };
    } catch (error) {
      logger.error('Pricing strategy error:', error);
      throw error;
    }
  }

  /**
   * Generate customer care suggestions
   */
  async generateCustomerCareResponse(customerMessage, customerProfile = {}) {
    const messages = [
      { role: 'system', content: this.systemPrompt },
      {
        role: 'system',
        content: `Thông tin khách hàng:
        - Đã mua: ${customerProfile.orderCount || 0} đơn
        - Tổng chi tiêu: ${(customerProfile.totalSpent || 0).toLocaleString()}VNĐ
        - Loại khách: ${this.classifyCustomer(customerProfile)}`
      },
      {
        role: 'user',
        content: `Gợi ý cách trả lời chuyên nghiệp cho tin nhắn:\n"${customerMessage}"`
      }
    ];

    const aiResponse = await openaiService.generateCompletion(messages, {
      temperature: 0.7
    });

    return {
      suggestedResponse: aiResponse.content,
      tone: this.detectTone(customerMessage),
      urgency: this.detectUrgency(customerMessage),
      tokensUsed: aiResponse.tokensUsed
    };
  }

  // Helper methods

  formatProductInventory(products) {
    return products.slice(0, 20).map((p, i) => 
      `${i + 1}. ${p.name}
         - Giá: ${p.price.toLocaleString()}VNĐ/${p.unit}
         - Tồn kho: ${p.stock} ${p.unit}
         - Danh mục: ${p.category}`
    ).join('\n\n');
  }

  matchProductsFromAnalysis(aiText, products) {
    const suggested = [];
    const lowerText = aiText.toLowerCase();

    products.forEach(product => {
      const nameInText = lowerText.includes(product.name.toLowerCase());
      const categoryInText = lowerText.includes(product.category.toLowerCase());
      
      if (nameInText || categoryInText) {
        suggested.push({
          productId: product._id,
          productName: product.name,
          productPrice: `${product.price.toLocaleString()}VNĐ`,
          productWeight: product.unit,
          productImage: product.image,
          stock: product.stock,
          matchReason: nameInText ? 'name' : 'category'
        });
      }
    });

    return suggested.slice(0, 3);
  }

  detectCustomerIntent(message) {
    const lowerMessage = message.toLowerCase();
    
    if (lowerMessage.includes('mua') || lowerMessage.includes('đặt')) {
      return 'purchase_intent';
    }
    if (lowerMessage.includes('giá') || lowerMessage.includes('bao nhiêu')) {
      return 'price_inquiry';
    }
    if (lowerMessage.includes('giao') || lowerMessage.includes('ship')) {
      return 'delivery_inquiry';
    }
    if (lowerMessage.includes('ngon') || lowerMessage.includes('tươi')) {
      return 'quality_inquiry';
    }
    
    return 'general_inquiry';
  }

  async extractOrderItems(messages, sellerId) {
    const items = [];
    const mentionedProducts = new Map();

    for (const msg of messages) {
      // Extract from product type messages
      if (msg.type === 'product' && msg.product && msg.product.productId) {
        const productId = msg.product.productId._id || msg.product.productId;
        mentionedProducts.set(productId.toString(), {
          productId: productId,
          name: msg.product.productName,
          price: msg.product.productPrice,
          quantity: 1
        });
      }

      // Extract from text messages with quantity mentions
      if (msg.type === 'text' && msg.content) {
        const quantities = this.extractQuantities(msg.content);
        // Match with mentioned products
        // This is simplified - in production, use NLP
      }
    }

    // Get full product details
    for (const [_, item] of mentionedProducts) {
      const product = await Product.findById(item.productId);
      if (product && product.sellerId.toString() === sellerId.toString()) {
        items.push({
          productId: product._id,
          name: product.name,
          price: product.price,
          quantity: item.quantity,
          unit: product.unit
        });
      }
    }

    return items;
  }

  extractQuantities(text) {
    const quantityPatterns = [
      /(\d+)\s*(kg|kí|ký)/gi,
      /(\d+)\s*(gói|túi|hộp)/gi,
      /(\d+)\s*(cái|quả|củ)/gi
    ];

    const quantities = [];
    quantityPatterns.forEach(pattern => {
      const matches = text.matchAll(pattern);
      for (const match of matches) {
        quantities.push({
          amount: parseInt(match[1]),
          unit: match[2]
        });
      }
    });

    return quantities;
  }

  async getOrderSuggestions(draftOrder, messages) {
    const conversationSummary = messages.slice(0, 5).map(m => 
      `${m.senderRole}: ${m.content || 'product shared'}`
    ).join('\n');

    const prompt = `Đơn hàng nháp:
    - ${draftOrder.items.length} sản phẩm
    - Tổng: ${draftOrder.total.toLocaleString()}VNĐ
    
    Hội thoại gần đây:
    ${conversationSummary}
    
    Gợi ý: sản phẩm bổ sung, khuyến mãi, lưu ý giao hàng`;

    const aiResponse = await openaiService.generateCompletion([
      { role: 'system', content: this.systemPrompt },
      { role: 'user', content: prompt }
    ], { temperature: 0.7 });

    return aiResponse.content;
  }

  calculateCustomerValue(customerHistory) {
    if (!customerHistory || customerHistory.length === 0) return 0;
    
    const totalSpent = customerHistory.reduce((sum, order) => 
      sum + (order.total || 0), 0
    );
    
    return totalSpent;
  }

  classifyCustomer(profile) {
    const spent = profile.totalSpent || 0;
    const orders = profile.orderCount || 0;

    if (orders === 0) return 'Khách mới';
    if (orders >= 10 && spent >= 2000000) return 'Khách VIP';
    if (orders >= 5) return 'Khách thân thiết';
    return 'Khách thường xuyên';
  }

  detectTone(message) {
    const lowerMessage = message.toLowerCase();
    
    if (lowerMessage.includes('!') || lowerMessage.includes('???')) {
      return 'urgent';
    }
    if (lowerMessage.includes('cảm ơn') || lowerMessage.includes('thanks')) {
      return 'appreciative';
    }
    if (lowerMessage.includes('không') && lowerMessage.includes('tốt')) {
      return 'negative';
    }
    
    return 'neutral';
  }

  detectUrgency(message) {
    const urgentKeywords = ['gấp', 'nhanh', 'ngay', 'khẩn', 'cấp'];
    const lowerMessage = message.toLowerCase();
    
    return urgentKeywords.some(kw => lowerMessage.includes(kw)) ? 'high' : 'normal';
  }
}

module.exports = new SellerChatbotService();