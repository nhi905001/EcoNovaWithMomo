const express = require('express');
const router = express.Router();
const categoryController = require('../../controllers/seller/category.controller');

const { protect, authorize } = require('../../middlewares/auth.middleware');
const { categoryUpload } = require('../../middlewares/upload');

router.use(protect);
router.use(authorize('seller'));

router.post(
  '/upload-category',
  categoryUpload.single('icon'),
  (req, res) => {
    try {
      if (!req.file) {
        return res.status(400).json({
          success: false,
          message: 'Không có file icon được upload'
        });
      }

      return res.status(200).json({
        success: true,
        message: 'Upload icon thành công',
        data: {
          url: req.file.path,
          publicId: req.file.filename
        }
      });
    } catch (error) {
      console.error('Upload category icon error:', error);
      return res.status(500).json({
        success: false,
        message: 'Lỗi khi upload icon'
      });
    }
  }
);

// GET /api/seller/categories
router.get('/', categoryController.getAllCategories);

// GET /api/seller/categories/:id
router.get('/:id', categoryController.getCategoryById);

// POST /api/seller/categories
router.post(
  '/',
  categoryUpload.single('icon'),
  categoryController.createCategory
);

// PUT /api/seller/categories/:id
router.put(
  '/:id',
  categoryUpload.single('icon'),
  categoryController.updateCategory
);

// DELETE /api/seller/categories/:id
router.delete('/:id', categoryController.deleteCategory);

module.exports = router;
