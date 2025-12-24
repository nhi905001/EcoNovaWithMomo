const mongoose = require('mongoose');

const documentSchema = new mongoose.Schema({
  type: {
    type: String,
    required: true,
    enum: ['business_license', 'id_card', 'food_safety_certificate', 'other'],
  },
  name: {
    type: String,
    required: true,
    trim: true,
  },
  url: {
    type: String,
    required: true,
  },
  publicId: {  // Để dễ xóa trên Cloudinary
    type: String,
  },
  isUploaded: {
    type: Boolean,
    default: false,
  },
  uploadedAt: {
    type: Date,
    default: Date.now,
  },
}, { _id: true });

// =============================================
// SHOP INFO - Thông tin cửa hàng
// =============================================
const shopInfoSchema = new mongoose.Schema({
  name: {
    type: String,
    required: true,
    trim: true,
  },
  description: {
    type: String,
    trim: true,
  },
  address: {
    type: String,
    required: true,
    trim: true,
  },
  phone: {
    type: String,
    required: true,
    match: /^[0-9]{10}$/,
  },
  email: {
    type: String,
    required: true,
    lowercase: true,
    match: /^\S+@\S+\.\S+$/,
  },
  imageUrl: String,
  coverImageUrl: String,
}, { _id: false });

// =============================================
// OWNER INFO - Thông tin chủ shop (có thể đồng bộ từ User sau)
// =============================================
const ownerInfoSchema = new mongoose.Schema({
  name: {
    type: String,
    required: true,
    trim: true,
  },
  phone: {
    type: String,
    required: true,
    match: /^[0-9]{10}$/,
  },
  email: {
    type: String,
    required: true,
    lowercase: true,
    match: /^\S+@\S+\.\S+$/,
  },
  taxCode: {
    type: String,
    required: false,           // Không bắt buộc ngay từ đầu
    unique: true,
    sparse: true,              // Cho phép nhiều null mà vẫn unique
  },
  businessLicense: {
    type: String,
    required: false,           // Có thể để trống ban đầu
    trim: true,
  },
  documents: [documentSchema],
}, { _id: false });

// =============================================
// BANK INFO - Thông tin ngân hàng
// =============================================
const bankInfoSchema = new mongoose.Schema({
  bankName: {
    type: String,
    required: true,
    trim: true,
  },
  accountNumber: {
    type: String,
    required: true,
    trim: true,
  },
  accountOwner: {
    type: String,
    required: true,
    uppercase: true,
    trim: true,
  },
  branchName: {
    type: String,
    trim: true,
  },
  qrCodeUrl: String,
}, { _id: false });

// =============================================
// STATISTICS - Thống kê
// =============================================
const statisticsSchema = new mongoose.Schema({
  totalProducts: { type: Number, default: 0 },
  totalOrders: { type: Number, default: 0 },
  rating: { type: Number, default: 0, min: 0, max: 5 },
  totalReviews: { type: Number, default: 0 },
  revenue: { type: Number, default: 0 },
}, { _id: false });

// =============================================
// MAIN SCHEMA
// =============================================
const sellerProfileSchema = new mongoose.Schema({
  userId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true,
    unique: true,
  },
  shopInfo: {
    type: shopInfoSchema,
    required: true,
  },
  ownerInfo: {
    type: ownerInfoSchema,
    required: true,
  },
  bankInfo: {
    type: bankInfoSchema,
    required: false,  // Có thể cập nhật sau
  },
  statistics: {
    type: statisticsSchema,
    default: {},
  },
  isActive: {
    type: Boolean,
    default: true,
  },
  isVerified: {
    type: Boolean,
    default: false,
  },
  verifiedAt: {
    type: Date,
  },
}, {
  timestamps: true,
  toJSON: { virtuals: true },
  toObject: { virtuals: true },
});

// =============================================
// INDEXES (tối ưu query)
// =============================================
sellerProfileSchema.index({ userId: 1 });
sellerProfileSchema.index({ 'ownerInfo.taxCode': 1 });
sellerProfileSchema.index({ 'ownerInfo.email': 1 }); // Tìm nhanh theo email chủ shop
sellerProfileSchema.index({ 'shopInfo.name': 'text', 'shopInfo.description': 'text' });

// =============================================
// VIRTUALS
// =============================================
sellerProfileSchema.virtual('joinDate').get(function () {
  return this.createdAt;
});

// =============================================
// METHODS
// =============================================
sellerProfileSchema.methods.updateStatistics = async function (data) {
  Object.assign(this.statistics, data);
  return await this.save();
};

sellerProfileSchema.methods.addDocument = async function (document) {
  this.ownerInfo.documents.push(document);
  return await this.save();
};

sellerProfileSchema.methods.removeDocument = async function (documentId) {
  this.ownerInfo.documents = this.ownerInfo.documents.filter(
    (doc) => doc._id.toString() !== documentId
  );
  return await this.save();
};

sellerProfileSchema.methods.verify = async function () {
  this.isVerified = true;
  this.verifiedAt = new Date();
  return await this.save();
};

// =============================================
// STATICS
// =============================================
sellerProfileSchema.statics.findByUserId = function (userId) {
  return this.findOne({ userId }).populate('userId', 'username email phone');
};

sellerProfileSchema.statics.findVerifiedSellers = function () {
  return this.find({ isVerified: true, isActive: true });
};

// =============================================
// PRE-SAVE MIDDLEWARE
// =============================================
sellerProfileSchema.pre('save', function (next) {
  // Uppercase account owner name
  if (this.bankInfo && this.bankInfo.accountOwner) {
    this.bankInfo.accountOwner = this.bankInfo.accountOwner.toUpperCase().trim();
  }

  // Trim các trường string để tránh khoảng trắng thừa
  if (this.ownerInfo) {
    this.ownerInfo.name = this.ownerInfo.name?.trim();
    this.ownerInfo.email = this.ownerInfo.email?.trim().toLowerCase();
  }

  // next();
});

const SellerProfile = mongoose.model('SellerProfile', sellerProfileSchema);

module.exports = SellerProfile;