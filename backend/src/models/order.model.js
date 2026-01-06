const mongoose = require('mongoose');

const orderSchema = new mongoose.Schema({
  buyerId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true
  },

  sellerId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true
  },

  products: [
    {
      productId: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'Product',
        required: true
      },
      quantity: {
        type: Number,
        required: true
      },
      price: {
        type: Number,
        required: true
      },
      size: String
    }
  ],

  // ✅ THÔNG TIN GIAO HÀNG
  deliveryInfo: {
    name: {
      type: String,
      required: true
    },
    phone: {
      type: String,
      required: true
    },
    address: {
      type: String,
      required: true
    }
  },

  // ✅ PHƯƠNG THỨC GIAO HÀNG & THANH TOÁN
  deliveryMethod: {
    type: String,
    enum: ['standard', 'express'],
    default: 'standard'
  },

  paymentMethod: {
    type: String,
    enum: ['cod', 'wallet', 'momo', 'banking'],
    default: 'cod'
  },

  // ✅ MÃ GIẢM GIÁ
  promoCode: {
    type: String,
    default: null
  },

  // ✅ CHI TIẾT GIÁ
  subtotal: {
    type: Number,
    required: true
  },

  shippingFee: {
    type: Number,
    default: 0
  },

  discount: {
    type: Number,
    default: 0
  },

  total: {
    type: Number,
    required: true
  },

  // ✅ TRẠNG THÁI ĐƠN HÀNG
  status: {
    type: String,
    enum: ['pending', 'confirmed', 'shipping', 'completed', 'cancelled'],
    default: 'pending'
  },

  // ✅ THÔNG TIN THANH TOÁN MOMO (MỚI THÊM)
  paymentInfo: {
    tempOrderId: String,      // ID tạm từ MoMo
    transId: String,          // Transaction ID từ MoMo
    paymentStatus: {
      type: String,
      enum: ['pending', 'paid', 'failed'],
      default: 'pending'
    },
    paidAt: Date,
  },

  // ✅ THÔNG TIN HỦY ĐƠN
  cancelledAt: Date,
  cancelledBy: {
    type: String,
    enum: ['buyer', 'seller', 'system'],
  },

  // ✅ THÔNG TIN HOÀN THÀNH
  completedAt: Date,

}, { timestamps: true });

module.exports = mongoose.model('Order', orderSchema);