const Product = require('../../models/seller/product.model');
const { successResponse, errorResponse } = require('../../utils/response.util');

// Lấy danh sách sản phẩm (có filter, search, pagination)
const getProducts = async (req, res) => {
  try {
    const {
      page = 1,
      limit = 20,
      category,
      search,
      minPrice,
      maxPrice,
      isOrganic,
      badges,
      sort = '-createdAt' // Mặc định sắp xếp theo mới nhất
    } = req.query;

    const filter = { status: 'active' }; // Chỉ lấy sản phẩm active

    // 🔍 FUZZY SEARCH - Tìm kiếm mờ
    if (search && search.trim() !== '') {
      const searchTerm = search.trim();
      const searchRegex = new RegExp(searchTerm, 'i'); // Case insensitive
      
      filter.$or = [
        { name: searchRegex },
        { description: searchRegex },
        { detailedDescription: searchRegex },
        { origin: searchRegex }
      ];
    }

    if (category) filter.category = category;
    if (isOrganic) filter.isOrganic = isOrganic === 'true';
    
    // Filter theo badges
    if (badges) {
      const badgeArray = badges.split(',').map(b => b.trim());
      filter.badges = { $in: badgeArray };
    }

    // Filter theo giá
    if (minPrice || maxPrice) {
      filter.salePrice = {};
      if (minPrice) filter.salePrice.$gte = parseFloat(minPrice);
      if (maxPrice) filter.salePrice.$lte = parseFloat(maxPrice);
    }

    const products = await Product.find(filter)
      .populate('category', 'name icon')
      .populate('seller', 'username email')
      .sort(sort)
      .limit(parseInt(limit))
      .skip((page - 1) * parseInt(limit));

    const total = await Product.countDocuments(filter);

    return successResponse(res, 'Lấy danh sách sản phẩm thành công', {
      products,
      pagination: {
        total,
        page: parseInt(page),
        limit: parseInt(limit),
        totalPages: Math.ceil(total / parseInt(limit))
      }
    });
  } catch (error) {
    console.error('Get products error:', error);
    return errorResponse(res, 'Không thể lấy danh sách sản phẩm', 500);
  }
};

// Lấy chi tiết 1 sản phẩm
const getProductById = async (req, res) => {
  try {
    const { id } = req.params;

    const product = await Product.findOne({ _id: id, status: 'active' })
      .populate('category', 'name icon description')
      .populate('seller', 'username email phone');

    if (!product) {
      return errorResponse(res, 'Không tìm thấy sản phẩm', 404);
    }

    return successResponse(res, 'Lấy thông tin sản phẩm thành công', product);
  } catch (error) {
    console.error('Get product error:', error);
    return errorResponse(res, 'Không thể lấy thông tin sản phẩm', 500);
  }
};

// Sản phẩm theo category
const getProductsByCategory = async (req, res) => {
  try {
    const { categoryId } = req.params;
    const { page = 1, limit = 20 } = req.query;

    const products = await Product.find({
      category: categoryId,
      status: 'active'
    })
      .populate('category', 'name icon')
      .populate('seller', 'username email')
      .sort('-createdAt')
      .limit(parseInt(limit))
      .skip((page - 1) * parseInt(limit));

    const total = await Product.countDocuments({ category: categoryId, status: 'active' });

    return successResponse(res, 'Lấy sản phẩm theo danh mục thành công', {
      products,
      total,
      page: parseInt(page),
      totalPages: Math.ceil(total / parseInt(limit))
    });
  } catch (error) {
    console.error('Get products by category error:', error);
    return errorResponse(res, 'Không thể lấy sản phẩm theo danh mục', 500);
  }
};

// Sản phẩm nổi bật
const getFeaturedProducts = async (req, res) => {
  try {
    const products = await Product.find({
      isFeatured: true,
      status: 'active'
    })
      .populate('category', 'name icon')
      .populate('seller', 'username email phone')
      .sort('-rating -soldCount')
      .limit(10);

    return successResponse(res, 'Lấy sản phẩm nổi bật thành công', { products });
  } catch (error) {
    console.error('Get featured products error:', error);
    return errorResponse(res, 'Không thể lấy sản phẩm nổi bật', 500);
  }
};

// Lấy 6 sản phẩm ngẫu nhiên
const getRandomProducts = async (req, res) => {
  try {
    const randomProducts = await Product.aggregate([
      { $match: { status: 'active' } },
      { $sample: { size: 6 } },
      {
        $lookup: {
          from: 'categories',
          localField: 'category',
          foreignField: '_id',
          as: 'category'
        }
      },
      { $unwind: { path: '$category', preserveNullAndEmptyArrays: true } },
      {
        $lookup: {
          from: 'users',
          localField: 'seller',
          foreignField: '_id',
          as: 'seller'
        }
      },
      { $unwind: { path: '$seller', preserveNullAndEmptyArrays: true } },
      {
        $project: {
          name: 1,
          description: 1,
          salePrice: 1,
          originalPrice: 1,
          discount: 1,
          images: 1,
          rating: 1,
          stock: 1,
          unit: 1,
          isOrganic: 1,
          badges: 1,
          'category.name': 1,
          'category.icon': 1,
          'seller.username': 1,
          'seller.email': 1
        }
      }
    ]);

    return successResponse(res, 'Lấy sản phẩm ngẫu nhiên thành công', { products: randomProducts });
  } catch (error) {
    console.error('Get random products error:', error);
    return errorResponse(res, 'Không thể lấy sản phẩm ngẫu nhiên', 500);
  }
};

// 🆕 Sản phẩm liên quan - IMPROVED
const getRelatedProducts = async (req, res) => {
  try {
    const { productId } = req.params;
    const { limit = 6 } = req.query;

    const product = await Product.findById(productId);
    if (!product) {
      return errorResponse(res, 'Không tìm thấy sản phẩm', 404);
    }

    // Strategy 1: Lấy sản phẩm cùng category
    let relatedProducts = await Product.find({
      category: product.category,
      _id: { $ne: productId },
      status: 'active'
    })
      .populate('category', 'name icon')
      .populate('seller', 'username email')
      .sort('-rating -soldCount')
      .limit(parseInt(limit));

    // Strategy 2: Nếu không đủ, lấy thêm sản phẩm cùng badges
    if (relatedProducts.length < parseInt(limit) && product.badges && product.badges.length > 0) {
      const additionalProducts = await Product.find({
        badges: { $in: product.badges },
        _id: { $ne: productId, $nin: relatedProducts.map(p => p._id) },
        status: 'active'
      })
        .populate('category', 'name icon')
        .populate('seller', 'username email')
        .sort('-rating')
        .limit(parseInt(limit) - relatedProducts.length);

      relatedProducts = [...relatedProducts, ...additionalProducts];
    }

    // Strategy 3: Nếu vẫn không đủ, lấy random
    if (relatedProducts.length < parseInt(limit)) {
      const randomProducts = await Product.aggregate([
        {
          $match: {
            _id: { $ne: product._id, $nin: relatedProducts.map(p => p._id) },
            status: 'active'
          }
        },
        { $sample: { size: parseInt(limit) - relatedProducts.length } }
      ]);

      await Product.populate(randomProducts, [
        { path: 'category', select: 'name icon' },
        { path: 'seller', select: 'username email' }
      ]);

      relatedProducts = [...relatedProducts, ...randomProducts];
    }

    return successResponse(res, 'Lấy sản phẩm liên quan thành công', {
      relatedProducts
    });
  } catch (error) {
    console.error('Get related products error:', error);
    return errorResponse(res, 'Không thể lấy sản phẩm liên quan', 500);
  }
};

// 🆕 Gợi ý tìm kiếm (autocomplete)
const getSearchSuggestions = async (req, res) => {
  try {
    const { query } = req.query;

    if (!query || query.trim() === '') {
      return successResponse(res, 'Không có từ khóa tìm kiếm', { suggestions: [] });
    }

    const searchRegex = new RegExp(query.trim(), 'i');

    const suggestions = await Product.find({
      status: 'active',
      $or: [
        { name: searchRegex },
        { description: searchRegex }
      ]
    })
      .select('name images category')
      .populate('category', 'name')
      .limit(10)
      .lean();

    return successResponse(res, 'Lấy gợi ý tìm kiếm thành công', { suggestions });
  } catch (error) {
    console.error('Get search suggestions error:', error);
    return errorResponse(res, 'Không thể lấy gợi ý tìm kiếm', 500);
  }
};

module.exports = {
  getProducts,
  getProductById,
  getProductsByCategory,
  getFeaturedProducts,
  getRandomProducts,
  getRelatedProducts,
  getSearchSuggestions
};