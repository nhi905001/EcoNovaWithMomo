const express = require('express');
const router = express.Router();
const productController = require('../../controllers/seller/product.controller');


const { protect, authorize } = require('../../middlewares/auth.middleware');
const { productUpload } = require('../../middlewares/upload');


router.use(protect);
router.use(authorize('seller'));


router.post(
  '/upload-product',
  productUpload.single('image'),
  (req, res) => {
    try {
      if (!req.file) {
        return res.status(400).json({
          success: false,
          message: 'Không có file được upload'
        });
      }

      return res.status(200).json({
        success: true,
        message: 'Upload ảnh thành công',
        data: {
          url: req.file.path,
          publicId: req.file.filename
        }
      });
    } catch (error) {
      console.error('Upload product image error:', error);
      return res.status(500).json({
        success: false,
        message: 'Lỗi khi upload ảnh'
      });
    }
  }
);


// GET /api/seller/products
router.get('/', productController.getSellerProducts);

// GET /api/seller/products/:id
router.get('/:id', productController.getProductById);

// POST /api/seller/products
router.post(
  '/',
  productUpload.array('images', 10),
  productController.createProduct
);

// PUT /api/seller/products/:id
router.put(
  '/:id',
  productUpload.array('images', 10),
  productController.updateProduct
);

// DELETE /api/seller/products/:id
router.delete('/:id', productController.deleteProduct);

module.exports = router;