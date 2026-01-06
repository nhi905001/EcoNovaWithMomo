const express = require('express');
const router = express.Router();
const productController = require('../../controllers/seller/product.controller');
const { protect, authorize } = require('../../middlewares/auth.middleware');
const { productUpload } = require('../../middlewares/upload');

router.use(protect);
router.use(authorize('seller'));

// Viết thủ công từng dòng, không dùng vòng lặp hay gán biến lạ
router.get('/', productController.getSellerProducts);
router.get('/:id', productController.getProductById);
router.post('/', productUpload.array('images', 10), productController.createProduct);
router.put('/:id', productUpload.array('images', 10), productController.updateProduct);
router.delete('/:id', productController.deleteProduct);

module.exports = router;