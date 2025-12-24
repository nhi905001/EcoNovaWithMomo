const jwt = require('jsonwebtoken');
const { errorResponse } = require('../utils/response.util');

// 1. Hàm xác thực Token
const authenticateToken = (req, res, next) => {
  try {
    const authHeader = req.headers['authorization'];
    const token = authHeader && authHeader.split(' ')[1];

    if (!token) return errorResponse(res, 'Token không hợp lệ', 401);

    jwt.verify(token, process.env.JWT_SECRET || 'your-secret-key-here', (err, user) => {
      if (err) return errorResponse(res, 'Token đã hết hạn hoặc không hợp lệ', 403);
      
      // Chuẩn hóa ID
      req.user = { ...user, id: user.id || user._id };
      next();
    });
  } catch (error) {
    return errorResponse(res, 'Lỗi xác thực', 500);
  }
};

// 2. Hàm kiểm tra quyền hạn
const checkRole = (...roles) => {
  return (req, res, next) => {
    if (!req.user) return errorResponse(res, 'Không có thông tin người dùng', 401);

    if (!roles.includes(req.user.role)) {
      return errorResponse(res, `Bạn không có quyền truy cập. Yêu cầu: ${roles.join(', ')}`, 403);
    }
    next();
  };
};

// 3. EXPORT với đầy đủ tên gọi để tránh lỗi các file cũ
module.exports = {
  authenticateToken, 
  protect: authenticateToken, // Bí danh cho authenticateToken
  checkRole,
  authorize: checkRole        // Bí danh cho checkRole (SỬA LỖI CỦA BẠN TẠI ĐÂY)
};