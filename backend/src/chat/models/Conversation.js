const mongoose = require("mongoose");

const ConversationSchema = new mongoose.Schema(
  {
    // =========================
    // Loại hội thoại
    // =========================
    type: {
      type: String,
      enum: ["user_seller", "chatbot"],
      default: "user_seller",
      required: true,
    },

    // =========================
    // Người mua (buyer / user)
    // =========================
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "User",
      required: true,
      index: true,
    },

    // =========================
    // Người bán (seller)
    // chatbot => null
    // =========================
    sellerId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Seller",
      default: null,
      index: true,
    },

    // =========================
    // Trạng thái hội thoại
    // =========================
    isActive: {
      type: Boolean,
      default: true,
    },

    // =========================
    // Tin nhắn cuối (CHAT LIST)
    // =========================
    lastMessage: {
      content: { type: String, default: "" },
      type: {
        type: String,
        enum: ["text", "image", "product", "order", "system"],
        default: "text",
      },
      senderId: {
        type: mongoose.Schema.Types.ObjectId,
        refPath: "lastMessage.senderModel",
        default: null,
      },
      senderModel: {
        type: String,
        enum: ["User", "Seller", "Bot"],
        default: null,
      },
      senderRole: {
        type: String,
        enum: ["user", "seller", "bot"],
        default: null,
      },
      timestamp: {
        type: Date,
        default: null,
      },
    },

    // =========================
    // Unread counter (RẤT QUAN TRỌNG)
    // =========================
    unreadCount: {
      user: { type: Number, default: 0 },
      seller: { type: Number, default: 0 },
    },

    // =========================
    // Trạng thái đơn hàng (nếu có)
    // =========================
    orderStatus: {
      type: String,
      enum: ["none", "draft", "pending", "confirmed", "completed", "cancelled"],
      default: "none",
    },
  },
  {
    timestamps: true, // createdAt / updatedAt
  }
);

// =========================
// Index tối ưu query chat list
// =========================
ConversationSchema.index({ userId: 1, sellerId: 1 });
ConversationSchema.index({ type: 1 });
ConversationSchema.index({ "lastMessage.timestamp": -1 });

module.exports = mongoose.model("Conversation", ConversationSchema);
