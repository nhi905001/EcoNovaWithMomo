const Product = require('../../models/seller/product.model');
const Category = require('../../models/seller/category.model');
const { successResponse, errorResponse } = require('../../utils/response.util');

// CHỈ CÓ EXPORTS, KHÔNG CÓ ROUTER Ở ĐÂY
exports.getSellerProducts = async (req, res) => {
  try {
    const sellerId = req.user._id || req.user.id;
    const products = await Product.find({ seller: sellerId }).populate('category', 'name icon');
    return successResponse(res, 'Thành công', { products });
  } catch (error) {
    return errorResponse(res, error.message, 500);
  }
};

exports.getProductById = async (req, res) => {
  try {
    const product = await Product.findById(req.params.id);
    return successResponse(res, 'Thành công', product);
  } catch (error) {
    return errorResponse(res, error.message, 500);
  }
};

exports.createProduct = async (req, res) => {
  try {
    // 1. Lấy sellerId từ token (được middleware protect giải mã)
    const sellerId = req.user?._id || req.user?.id;

    if (!sellerId) {
      return errorResponse(res, 'Không tìm thấy thông tin người bán. Vui lòng đăng nhập lại.', 401);
    }

    if (!req.files || req.files.length === 0) {
      return errorResponse(res, 'Vui lòng upload ít nhất 1 ảnh', 400);
    }

    const images = req.files.map(file => file.path);

    // 2. Gom dữ liệu và ĐẢM BẢO sellerId được gán đúng
    const productData = {
      ...req.body, // Lấy toàn bộ fields từ Flutter
      seller: sellerId, // Gán ID người bán vào đây
      images: images,
      
      // Các phần ép kiểu giữ nguyên như cũ...
      salePrice: parseFloat(req.body.salePrice || 0),
      stock: parseInt(req.body.stock || 0),
      weight: parseFloat(req.body.weight || 0),
      isOrganic: String(req.body.isOrganic) === 'true',
      isFeatured: String(req.body.isFeatured) === 'true',
    };

    // 3. Log ra để kiểm tra chắc chắn trước khi lưu
    console.log("Dữ liệu sắp lưu vào DB:", productData);

    const product = await Product.create(productData);
    
    // ... các bước tiếp theo (Category update, populate) giữ nguyên
    await Category.findByIdAndUpdate(product.category, { $inc: { productsCount: 1 } });
    await product.populate('category', 'name icon');

    return successResponse(res, 'Tạo sản phẩm thành công', product, 201);
  } catch (error) {
    console.error("LỖI TẠO SẢN PHẨM:", error);
    return errorResponse(res, error.message, 500);
  }
};

exports.updateProduct = async (req, res) => {
  try {
    const product = await Product.findByIdAndUpdate(req.params.id, req.body, { new: true });
    return successResponse(res, 'Cập nhật thành công', product);
  } catch (error) {
    return errorResponse(res, error.message, 500);
  }
};

exports.deleteProduct = async (req, res) => {
  try {
    await Product.findByIdAndDelete(req.params.id);
    return successResponse(res, 'Xóa thành công');
  } catch (error) {
    return errorResponse(res, error.message, 500);
  }
};