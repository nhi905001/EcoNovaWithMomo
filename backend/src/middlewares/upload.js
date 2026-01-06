const multer = require('multer');
// 1. CHỈ require 'cloudinary' (không thêm .v2 ở đây)
const cloudinary = require('cloudinary'); 
const CloudinaryStorage = require('multer-storage-cloudinary');

// 2. Cấu hình bình thường
cloudinary.v2.config({
  cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
  api_key: process.env.CLOUDINARY_API_KEY,
  api_secret: process.env.CLOUDINARY_API_SECRET,
});

// 3. Truyền đối tượng cloudinary gốc vào (thư viện sẽ tự gọi .v2 bên trong)
const productStorage = CloudinaryStorage({
  cloudinary: cloudinary, 
  folder: 'eco_nova/products',
  allowedFormats: ['jpg', 'jpeg', 'png', 'webp', 'gif'],
  transformation: [{ width: 800, height: 800, crop: 'limit' }],
});

const categoryStorage = CloudinaryStorage({
  cloudinary: cloudinary,
  folder: 'eco_nova/categories',
  allowedFormats: ['jpg', 'jpeg', 'png', 'webp', 'svg'],
  transformation: [{ width: 512, height: 512, crop: 'limit' }],
});

const sellerStorage = CloudinaryStorage({
  cloudinary: cloudinary,
  folder: 'eco_nova/sellers',
  allowedFormats: ['jpg', 'jpeg', 'png', 'webp'],
  transformation: [{ width: 400, height: 400, crop: 'fill', gravity: 'face' }],
});

const productUpload = multer({ storage: productStorage });
const categoryUpload = multer({ storage: categoryStorage });
const sellerUpload = multer({ storage: sellerStorage });

module.exports = {
  productUpload,
  categoryUpload,
  sellerUpload,
};