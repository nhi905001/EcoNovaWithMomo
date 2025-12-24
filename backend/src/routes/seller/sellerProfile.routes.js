const express = require('express');
const router = express.Router();

const {
  getProfile,
  createProfile,
  updateShopInfo,
  updateOwnerInfo,
  updateBankInfo,
  uploadAvatar,
  uploadDocument,
  deleteDocument,
  generateQRCode,
  getStatistics,
  updateStatistics,
} = require('../../controllers/seller/sellerProfile.controller');

const { protect, authorize } = require('../../middlewares/auth.middleware');
const { sellerUpload } = require('../../middlewares/upload');

router.use(protect);
router.use(authorize('seller', 'admin'));

// Lấy và tạo profile
router
  .route('/')
  .get(getProfile)
  .post(createProfile);

// Thêm routes cho shop, owner, bank (POST và PUT)
router
  .route('/shop')
  .post(updateShopInfo)  // Tạo mới hoặc update
  .put(updateShopInfo);

router
  .route('/owner')
  .post(updateOwnerInfo)  // Tạo mới hoặc update
  .put(updateOwnerInfo);

router
  .route('/bank')
  .post(updateBankInfo)  // Tạo mới hoặc update
  .put(updateBankInfo);

// Upload avatar
router.post(
  '/avatar',
  sellerUpload.single('avatar'),
  uploadAvatar
);

// Documents
router.post(
  '/documents',
  sellerUpload.single('document'),
  uploadDocument
);

router.delete(
  '/documents/:documentId',
  deleteDocument
);

// QR Code
router.post('/qr-code', generateQRCode);

// Statistics
router.get('/statistics', getStatistics);

router.put(
  '/statistics',
  authorize('admin'),
  updateStatistics
);

module.exports = router;