const mongoose = require("mongoose");

const MessageSchema = new mongoose.Schema(
  {
    conversationId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Conversation",
      required: true,
    },
    senderId: {
      type: String,
      required: true,
    },
    senderModel: {
      type: String,
      enum: ["User", "Seller", "Bot"],
      required: true,
    },
    senderRole: {
      type: String, // user, seller, bot
      required: true,
    },
    type: {
      type: String,
      enum: ["text", "image", "product", "order", "products"],
      default: "text",
    },
    content: {
      type: String,
      default: "",
    },
    product: {
      productId: String,
      productName: String,
      productImage: String,
      productPrice: Number,
      productWeight: String,
    },
    order: {
      orderId: String,
      orderNumber: String,
      totalAmount: Number,
      status: String,
    },
    isAiGenerated: {
      type: Boolean,
      default: false,
    },
    aiMetadata: {
      model: String,
      tokensUsed: Number,
      intent: String,
    },
    readBy: [
      {
        userId: String,
        readAt: Date,
      },
    ],
    status: {
      type: String,
      enum: ["sent", "delivered", "read"],
      default: "sent",
    },
  },
  {
    timestamps: true,
  }
);

module.exports = mongoose.model("Message", MessageSchema);
