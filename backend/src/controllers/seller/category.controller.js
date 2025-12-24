const Category = require('../../models/seller/category.model');
const { successResponse, errorResponse } = require('../../utils/response.util');
const { cloudinary } = require('../../config/cloudinary.config');

/* =========================
   GET ALL CATEGORIES
========================= */
exports.getAllCategories = async (req, res) => {
  try {
    const { isActive } = req.query;
    const filter = {};

    if (isActive !== undefined) {
      filter.isActive = isActive === 'true';
    }

    const categories = await Category.find(filter)
      .sort({ createdAt: -1 })
      .select('_id name description icon isActive productsCount createdAt');

    return successResponse(res, 'Lấy danh sách danh mục thành công', {
      categories,
      total: categories.length
    });
  } catch (error) {
    return errorResponse(res, 'Không thể lấy danh sách danh mục', 500);
  }
};

/* =========================
   GET CATEGORY DETAIL
========================= */
exports.getCategoryById = async (req, res) => {
  try {
    const category = await Category.findById(req.params.id);

    if (!category) {
      return errorResponse(res, 'Không tìm thấy danh mục', 404);
    }

    return successResponse(res, 'Lấy danh mục thành công', category);
  } catch (error) {
    return errorResponse(res, 'Không thể lấy thông tin danh mục', 500);
  }
};

/* =========================
   CREATE CATEGORY
========================= */
exports.createCategory = async (req, res) => {
  try {
    const { name, description, isActive } = req.body;

    if (!name || !name.trim()) {
      return errorResponse(res, 'Tên danh mục không được để trống', 400);
    }

    const exists = await Category.findOne({
      name: { $regex: new RegExp(`^${name.trim()}$`, 'i') }
    });

    if (exists) {
      return errorResponse(res, 'Tên danh mục đã tồn tại', 400);
    }

    let icon = null;

    if (req.file) {
      icon = {
        url: req.file.path,
        publicId: req.file.filename
      };
    }

    const category = await Category.create({
      name: name.trim(),
      description: description?.trim() || '',
      icon,
      isActive: isActive !== undefined ? isActive : true,
      createdBy: req.user.id
    });

    return successResponse(res, 'Thêm danh mục thành công', category, 201);
  } catch (error) {
    return errorResponse(res, 'Không thể tạo danh mục', 500);
  }
};

/* =========================
   UPDATE CATEGORY
========================= */
exports.updateCategory = async (req, res) => {
  try {
    const { name, description, isActive } = req.body;

    const category = await Category.findById(req.params.id);
    if (!category) {
      return errorResponse(res, 'Không tìm thấy danh mục', 404);
    }

    // Check duplicate name
    if (name && name.trim() !== category.name) {
      const exists = await Category.findOne({
        name: { $regex: new RegExp(`^${name.trim()}$`, 'i') },
        _id: { $ne: category._id }
      });

      if (exists) {
        return errorResponse(res, 'Tên danh mục đã tồn tại', 400);
      }
    }

    // Update basic fields
    if (name) category.name = name.trim();
    if (description !== undefined) category.description = description?.trim() || '';
    if (isActive !== undefined) category.isActive = isActive;

    // 👉 UPDATE ICON
    if (req.file) {
      // 🔥 Xoá icon cũ trên Cloudinary
      if (category.icon?.publicId) {
        await cloudinary.uploader.destroy(category.icon.publicId);
      }

      category.icon = {
        url: req.file.path,
        publicId: req.file.filename
      };
    }

    await category.save();

    return successResponse(res, 'Cập nhật danh mục thành công', category);
  } catch (error) {
    return errorResponse(res, 'Không thể cập nhật danh mục', 500);
  }
};

/* =========================
   DELETE CATEGORY
========================= */
exports.deleteCategory = async (req, res) => {
  try {
    const category = await Category.findById(req.params.id);

    if (!category) {
      return errorResponse(res, 'Không tìm thấy danh mục', 404);
    }

    if (category.productsCount > 0) {
      return errorResponse(res, 'Không thể xóa danh mục đang có sản phẩm', 400);
    }

    // 🔥 XOÁ ICON CLOUDINARY
    if (category.icon?.publicId) {
      await cloudinary.uploader.destroy(category.icon.publicId);
    }

    await category.deleteOne();

    return successResponse(res, 'Xóa danh mục & icon Cloudinary thành công');
  } catch (error) {
    return errorResponse(res, 'Không thể xóa danh mục', 500);
  }
};
