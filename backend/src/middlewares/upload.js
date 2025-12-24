// middlewares/upload.js
const multer = require('multer');
const { CloudinaryStorage } = require('multer-storage-cloudinary');
const { cloudinary } = require('../config/cloudinary.config');

// ================= PRODUCT =================
const productStorage = new CloudinaryStorage({
  cloudinary,
  params: {
    folder: 'eco_nova/products',
    allowed_formats: ['jpg', 'jpeg', 'png', 'webp', 'gif'],
    transformation: [
      {
        width: 800,
        height: 800,
        crop: 'limit',
        quality: 'auto',
      },
    ],
  },
});

// ================= CATEGORY =================
const categoryStorage = new CloudinaryStorage({
  cloudinary,
  params: {
    folder: 'eco_nova/categories',
    allowed_formats: ['jpg', 'jpeg', 'png', 'webp', 'svg'],
    transformation: [
      {
        width: 512,
        height: 512,
        crop: 'limit',
        quality: 'auto',
      },
    ],
  },
});

// ================= SELLER AVATAR =================
const sellerStorage = new CloudinaryStorage({
  cloudinary,
  params: {
    folder: 'eco_nova/sellers',
    allowed_formats: ['jpg', 'jpeg', 'png', 'webp'],
    transformation: [
      {
        width: 400,
        height: 400,
        crop: 'fill',
        gravity: 'face',
        quality: 'auto',
      },
    ],
  },
});

const productUpload = multer({
  storage: productStorage,
  limits: { fileSize: 5 * 1024 * 1024 },
});

const categoryUpload = multer({
  storage: categoryStorage,
  limits: { fileSize: 5 * 1024 * 1024 },
});

const sellerUpload = multer({
  storage: sellerStorage,
  limits: { fileSize: 3 * 1024 * 1024 },
});

module.exports = {
  productUpload,
  categoryUpload,
  sellerUpload,
};
