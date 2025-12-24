const mongoose = require('mongoose');

const conversationSchema = new mongoose.Schema({
  type: {
    type: String,
    enum: ['user_seller', 'user_bot', 'seller_bot'],
    required: true
  },
  
  // Participants
  userId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: function() {
      return this.type !== 'seller_bot';
    }
  },
  
  sellerId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Seller',
    required: function() {
      return this.type === 'user_seller' || this.type === 'seller_bot';
    }
  },
  
  // Metadata
  shopName: String,
  shopImage: String,
  shopCategory: String, // 'Rau củ', 'Trái cây', 'Củ quả', 'Nấm'
  
  // Last message info
  lastMessage: {
    content: String,
    type: {
      type: String,
      enum: ['text', 'product', 'order', 'image', 'payment_link']
    },
    senderId: mongoose.Schema.Types.ObjectId,
    senderRole: {
      type: String,
      enum: ['user', 'seller', 'bot']
    },
    timestamp: Date
  },
  
  // Unread counts
  unreadCount: {
    user: { type: Number, default: 0 },
    seller: { type: Number, default: 0 }
  },
  
  // Order status if related to order
  orderStatus: {
    type: String,
    enum: ['pending', 'processing', 'completed', 'cancelled']
  },
  
  // Active status
  isActive: {
    type: Boolean,
    default: true
  },
  
  // AI context for bot conversations
  aiContext: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'ChatBotContext'
  }
  
}, {
  timestamps: true
});

// Indexes for performance
conversationSchema.index({ userId: 1, sellerId: 1 });
conversationSchema.index({ type: 1, isActive: 1 });
conversationSchema.index({ 'lastMessage.timestamp': -1 });

module.exports = mongoose.model('Conversation', conversationSchema);