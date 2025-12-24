const Product = require('../../models/seller/product.model');
const Category = require('../../models/seller/category.model');
const { successResponse, errorResponse } = require('../../utils/response.util');
const { cloudinary } = require('../../config/cloudinary.config');

/* =========================
   GET SELLER PRODUCTS
========================= */
exports.getSellerProducts = async (req, res) => {
  try {
    const sellerId = req.user._id || req.user.id;
    const { page = 1, limit = 20, category, status, search } = req.query;

    const filter = { seller: sellerId };
    if (category) filter.category = category;
    if (status) filter.status = status;
    if (search) filter.$text = { $search: search };

    const products = await Product.find(filter)
      .populate('category', 'name icon')
      .sort({ createdAt: -1 })
      .limit(+limit)
      .skip((page - 1) * limit);

    const total = await Product.countDocuments(filter);

    return successResponse(res, 'Lấy danh sách sản phẩm thành công', {
      products,
      pagination: {
        total,
        page: +page,
        limit: +limit,
        totalPages: Math.ceil(total / limit)
      }
    });
  } catch (error) {
    return errorResponse(res, 'Không thể lấy danh sách sản phẩm', 500);
  }
};

/* =========================
   GET PRODUCT DETAIL
========================= */
exports.getProductById = async (req, res) => {
  try {
    const product = await Product.findOne({
      _id: req.params.id,
      seller: req.user._id || req.user.id
    }).populate('category', 'name icon description');

    if (!product) {
      return errorResponse(res, 'Không tìm thấy sản phẩm', 404);
    }

    return successResponse(res, 'Lấy sản phẩm thành công', product);
  } catch (error) {
    return errorResponse(res, 'Không thể lấy sản phẩm', 500);
  }
};

/* =========================
   CREATE PRODUCT
========================= */
exports.createProduct = async (req, res) => {
  try {
    const sellerId = req.user._id || req.user.id;

    if (!req.files || req.files.length === 0) {
      return errorResponse(res, 'Vui lòng upload ít nhất 1 ảnh', 400);
    }

    const images = req.files.map(file => ({
      url: file.path,
      publicId: file.filename
    }));

    const product = await Product.create({
      ...req.body,
      seller: sellerId,
      images,
      salePrice: parseFloat(req.body.salePrice),
      stock: parseInt(req.body.stock),
      weight: parseFloat(req.body.weight),
      isOrganic: req.body.isOrganic === 'true',
      isFeatured: req.body.isFeatured === 'true'
    });

    await Category.findByIdAndUpdate(product.category, {
      $inc: { productsCount: 1 }
    });

    await product.populate('category', 'name icon');

    return successResponse(res, 'Tạo sản phẩm thành công', product, 201);
  } catch (error) {
    return errorResponse(res, error.message, 500);
  }
};

/* =========================
   UPDATE PRODUCT
========================= */
exports.updateProduct = async (req, res) => {
  try {
    const product = await Product.findOne({
      _id: req.params.id,
      seller: req.user._id || req.user.id
    });

    if (!product) {
      return errorResponse(res, 'Không tìm thấy sản phẩm', 404);
    }

    // Append ảnh mới
    if (req.files && req.files.length > 0) {
      const newImages = req.files.map(file => ({
        url: file.path,
        publicId: file.filename
      }));
      product.images.push(...newImages);
    }

    Object.assign(product, req.body);

    await product.save();
    await product.populate('category', 'name icon');

    return successResponse(res, 'Cập nhật sản phẩm thành công', product);
  } catch (error) {
    return errorResponse(res, error.message, 500);
  }
};

/* =========================
   DELETE PRODUCT + CLOUDINARY
========================= */
exports.deleteProduct = async (req, res) => {
  try {
    const product = await Product.findOne({
      _id: req.params.id,
      seller: req.user._id || req.user.id
    });

    if (!product) {
      return errorResponse(res, 'Không tìm thấy sản phẩm', 404);
    }

    // 🔥 XOÁ ẢNH TRÊN CLOUDINARY
    if (product.images && product.images.length > 0) {
      await Promise.all(
        product.images.map(img =>
          cloudinary.uploader.destroy(img.publicId)
        )
      );
    }

    // Giảm category count
    await Category.findByIdAndUpdate(product.category, {
      $inc: { productsCount: -1 }
    });

    await product.deleteOne();

    return successResponse(res, 'Xóa sản phẩm & ảnh Cloudinary thành công');
  } catch (error) {
    return errorResponse(res, error.message, 500);
  }
};

/* =========================
   UPDATE STATUS
========================= */
exports.updateProductStatus = async (req, res) => {
  try {
    const { status } = req.body;

    if (!['active', 'inactive'].includes(status)) {
      return errorResponse(res, 'Trạng thái không hợp lệ', 400);
    }

    const product = await Product.findOneAndUpdate(
      { _id: req.params.id, seller: req.user._id || req.user.id },
      { status },
      { new: true }
    ).populate('category', 'name icon');

    if (!product) {
      return errorResponse(res, 'Không tìm thấy sản phẩm', 404);
    }

    return successResponse(res, 'Cập nhật trạng thái thành công', product);
  } catch (error) {
    return errorResponse(res, error.message, 500);
  }
};
