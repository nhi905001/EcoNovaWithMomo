const SellerProfile = require('../../models/seller/sellerProfile.model');
const User = require('../../models/User');
// const { cloudinary } = require('../../middlewares/upload');
const QRCode = require('qrcode');
const AppError = require('../../utils/AppError');
const cloudinary = require('../../config/cloudinary.config');


// Lấy hoặc tự động tạo profile
exports.getProfile = async (req, res, next) => {
  try {
    let profile = await SellerProfile.findByUserId(req.user.id);

    if (!profile) {
      const user = await User.findById(req.user.id);
      if (!user) throw new AppError('User not found', 404);

      // Tự động tạo profile với thông tin cơ bản từ user
      profile = await SellerProfile.create({
        userId: req.user.id,
        shopInfo: {
          name: `${user.username}'s Shop`,
          description: '',
          address: '',
          phone: user.phone || '',
          email: user.email || '',
          imageUrl: '',
        },
        ownerInfo: {
          name: user.username || '',
          phone: user.phone || '',
          email: user.email || '',
          taxCode: '',
          businessLicense: '',
          documents: [],
        },
        bankInfo: {
          bankName: '',
          accountNumber: '',
          accountOwner: user.username || '',
        },
        statistics: {
          totalProducts: 0,
          totalOrders: 0,
          rating: 0,
          totalReviews: 0,
          revenue: 0,
        },
      });
    }

    res.status(200).json({ success: true, data: profile });
  } catch (err) {
    next(err);
  }
};

// Tạo profile thủ công (nếu cần)
exports.createProfile = async (req, res, next) => {
  try {
    const exists = await SellerProfile.findByUserId(req.user.id);
    if (exists) throw new AppError('Profile exists', 400);

    const user = await User.findById(req.user.id);
    if (!user) throw new AppError('User not found', 404);

    const profile = await SellerProfile.create({
      userId: req.user.id,
      shopInfo: req.body.shopInfo || {
        name: `${user.username}'s Shop`,
        description: '',
        address: '',
        phone: user.phone || '',
        email: user.email || '',
      },
      ownerInfo: req.body.ownerInfo || {
        name: user.username || '',
        phone: user.phone || '',
        email: user.email || '',
        taxCode: '',
        businessLicense: '',
        documents: [],
      },
      bankInfo: req.body.bankInfo || {
        bankName: '',
        accountNumber: '',
        accountOwner: user.username || '',
      },
      statistics: {
        totalProducts: 0,
        totalOrders: 0,
        rating: 0,
        totalReviews: 0,
        revenue: 0,
      },
    });

    res.status(201).json({ success: true, data: profile });
  } catch (err) {
    next(err);
  }
};

// Cập nhật thông tin cửa hàng
exports.updateShopInfo = async (req, res, next) => {
  try {
    let profile = await SellerProfile.findByUserId(req.user.id);
    
    // Nếu chưa có profile thì tạo mới
    if (!profile) {
      const user = await User.findById(req.user.id);
      if (!user) throw new AppError('User not found', 404);

      profile = await SellerProfile.create({
        userId: req.user.id,
        shopInfo: {
          name: req.body.name || `${user.username}'s Shop`,
          description: req.body.description || '',
          address: req.body.address || '',
          phone: req.body.phone || user.phone || '',
          email: req.body.email || user.email || '',
          imageUrl: req.body.imageUrl || '',
        },
        ownerInfo: {
          name: user.username || '',
          phone: user.phone || '',
          email: user.email || '',
          taxCode: '',
          businessLicense: '',
          documents: [],
        },
        bankInfo: {
          bankName: '',
          accountNumber: '',
          accountOwner: user.username || '',
        },
        statistics: {
          totalProducts: 0,
          totalOrders: 0,
          rating: 0,
          totalReviews: 0,
          revenue: 0,
        },
      });
    } else {
      // Update existing profile
      profile.shopInfo = { ...profile.shopInfo, ...req.body };
      await profile.save();
    }

    res.json({ success: true, data: profile.shopInfo });
  } catch (err) {
    next(err);
  }
};

// Cập nhật thông tin chủ shop
exports.updateOwnerInfo = async (req, res, next) => {
  try {
    const profile = await SellerProfile.findByUserId(req.user.id);
    if (!profile) throw new AppError('Profile not found', 404);

    // Chỉ cho phép update taxCode và businessLicense
    // Các trường name, phone, email lấy từ User không cho update
    if (req.body.taxCode !== undefined) {
      profile.ownerInfo.taxCode = req.body.taxCode;
    }
    if (req.body.businessLicense !== undefined) {
      profile.ownerInfo.businessLicense = req.body.businessLicense;
    }
    
    await profile.save();

    res.json({ success: true, data: profile.ownerInfo });
  } catch (err) {
    next(err);
  }
};

// Cập nhật thông tin ngân hàng
exports.updateBankInfo = async (req, res, next) => {
  try {
    const profile = await SellerProfile.findByUserId(req.user.id);
    if (!profile) throw new AppError('Profile not found', 404);

    profile.bankInfo = { ...profile.bankInfo, ...req.body };
    await profile.save();

    res.json({ success: true, data: profile.bankInfo });
  } catch (err) {
    next(err);
  }
};

// Upload avatar
exports.uploadAvatar = async (req, res, next) => {
  try {
    if (!req.file) throw new AppError('No file', 400);

    const profile = await SellerProfile.findByUserId(req.user.id);
    if (!profile) throw new AppError('Profile not found', 404);

    if (profile.shopInfo.avatarPublicId) {
      await cloudinary.uploader.destroy(profile.shopInfo.avatarPublicId);
    }

    profile.shopInfo.imageUrl = req.file.path;
    profile.shopInfo.avatarPublicId = req.file.filename;
    await profile.save();

    res.json({ success: true, imageUrl: req.file.path });
  } catch (err) {
    next(err);
  }
};

// Upload document
exports.uploadDocument = async (req, res, next) => {
  try {
    if (!req.file || !req.body.documentType)
      throw new AppError('Invalid data', 400);

    const profile = await SellerProfile.findByUserId(req.user.id);
    if (!profile) throw new AppError('Profile not found', 404);

    const document = {
      type: req.body.documentType,
      name: req.file.originalname,
      url: req.file.path,
      publicId: req.file.filename,
      uploadedAt: new Date(),
    };

    profile.ownerInfo.documents.push(document);
    await profile.save();

    res.json({ success: true, data: document });
  } catch (err) {
    next(err);
  }
};

// Delete document
exports.deleteDocument = async (req, res, next) => {
  try {
    const profile = await SellerProfile.findByUserId(req.user.id);
    if (!profile) throw new AppError('Profile not found', 404);

    const doc = profile.ownerInfo.documents.id(req.params.documentId);
    if (!doc) throw new AppError('Document not found', 404);

    if (doc.publicId) await cloudinary.uploader.destroy(doc.publicId);

    doc.remove();
    await profile.save();

    res.json({ success: true });
  } catch (err) {
    next(err);
  }
};

// Generate QR Code
exports.generateQRCode = async (req, res, next) => {
  try {
    const profile = await SellerProfile.findByUserId(req.user.id);
    if (!profile?.bankInfo?.accountNumber)
      throw new AppError('Bank info missing', 400);

    const qrData = JSON.stringify({
      bankName: profile.bankInfo.bankName,
      accountNumber: profile.bankInfo.accountNumber,
      accountOwner: profile.bankInfo.accountOwner,
    });
    
    const qrBase64 = await QRCode.toDataURL(qrData);

    const upload = await cloudinary.uploader.upload(qrBase64, {
      folder: 'seller-qrcode',
    });

    profile.bankInfo.qrCodeUrl = upload.secure_url;
    await profile.save();

    res.json({ success: true, qrCodeUrl: upload.secure_url });
  } catch (err) {
    next(err);
  }
};

// Get statistics
exports.getStatistics = async (req, res, next) => {
  try {
    const profile = await SellerProfile.findByUserId(req.user.id);
    if (!profile) throw new AppError('Profile not found', 404);

    res.json({ success: true, data: profile.statistics });
  } catch (err) {
    next(err);
  }
};

// Update statistics (admin only)
exports.updateStatistics = async (req, res, next) => {
  try {
    const profile = await SellerProfile.findByUserId(req.body.userId);
    if (!profile) throw new AppError('Profile not found', 404);

    profile.statistics = { ...profile.statistics, ...req.body.statistics };
    await profile.save();

    res.json({ success: true, data: profile.statistics });
  } catch (err) {
    next(err);
  }
};