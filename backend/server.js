require('dotenv').config();
const express = require('express');
const mongoose = require('mongoose');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const http = require('http');

// Import Chat & Utils
const SocketHandler = require('./src/chat/socket/socketHandler');
const logger = require('./src/chat/utils/logger');

const app = express();

// =====================
// 🔹 MIDDLEWARES
// =====================
app.use(helmet()); 
app.use(cors({
  origin: process.env.FRONTEND_URL || '*', 
  credentials: true,
}));
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true, limit: '10mb' }));

// Log request (Development mode)
if (process.env.NODE_ENV === 'development') {
  app.use(morgan('dev'));
}

// Static files
app.use('/uploads', express.static('uploads'));

// =====================
// 🔹 DATABASE CONNECTION
// =====================
mongoose
  .connect(process.env.MONGODB_URI || 'mongodb://localhost:27017/vegetable-shop')
  .then(() => console.log('✅ MongoDB connected successfully'))
  .catch((err) => {
    console.error('❌ MongoDB connection error:', err);
    process.exit(1); 
  });

// =====================
// 🔹 ROUTES IMPORT
// =====================
const authRoutes = require('./src/routes/auth');
const sellerProfileRoutes = require('./src/routes/seller/sellerProfile.routes');
const categoryRoutes = require('./src/routes/seller/category.routes');
const productRoutes = require('./src/routes/seller/product.routes');
const buyerProductRoutes = require('./src/routes/buyer/product.routes');

// 🔥 CHAT ROUTES
const conversationRoutes = require('./src/routes/chat/conversation.routes');
const messageRoutes = require('./src/routes/chat/message.routes');

// Order Routes
const orderRoutesSeller = require('./src/routes/seller/order.routes');
const orderRoutes = require('./src/routes/buyer/order.routes');

// MoMo Payment Routes
const momoPayRoutes = require('./src/routes/buyer/momopay.routes');
// =====================
// 🔹 ROUTES REGISTRATION
// =====================
app.use('/api/auth', authRoutes);
app.use('/api/seller/profile', sellerProfileRoutes);
app.use('/api/seller/categories', categoryRoutes);
app.use('/api/seller/products', productRoutes);
app.use('/api/products', buyerProductRoutes);

// Order APIs
app.use('/api/seller/orders', orderRoutesSeller);
app.use('/api/orders', orderRoutes);

// Chat APIs
app.use('/api/chat/conversations', conversationRoutes);
app.use('/api/chat/messages', messageRoutes); // Đã sửa lại path cho chuẩn logic

// MoMo Payment APIs
app.use('/api', momoPayRoutes);

// Health check
app.get('/api/health', (req, res) => {
  res.json({
    success: true,
    message: 'Server is running',
    timestamp: new Date().toISOString(),
    env: process.env.NODE_ENV,
  });
});

// =====================
// 🔹 ERROR HANDLING
// =====================

// 404 Handler
app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: 'Route not found',
  });
});

// Global Error Handler
app.use((err, req, res, next) => {
  console.error('=== ERROR ===');
  console.error('Path:', req.originalUrl);
  console.error('Error:', err);

  let statusCode = err.status || 500;
  let message = err.message || 'Internal server error';

  // Xử lý lỗi validation Mongoose
  if (err.name === 'ValidationError') {
    statusCode = 400;
    const errors = Object.values(err.errors).map((e) => ({
      field: e.path,
      message: e.message,
    }));
    return res.status(statusCode).json({
      success: false,
      message: 'Dữ liệu không hợp lệ',
      errors,
    });
  }

  // Lỗi duplicate key (unique constraint)
  if (err.code === 11000) {
    statusCode = 409;
    message = 'Dữ liệu đã tồn tại trong hệ thống';
  }

  res.status(statusCode).json({
    success: false,
    message,
    ...(process.env.NODE_ENV === 'development' && { stack: err.stack }),
  });
});

// =====================
// 🔹 SERVER & SOCKET INIT
// =====================
const server = http.createServer(app);
new SocketHandler(server); // Khởi tạo Socket.io

const PORT = process.env.PORT || 5000;

server.listen(PORT, '0.0.0.0', () => {
  console.log(`🚀 Server running on port ${PORT}`);
  console.log(`📡 Socket.IO ready`);
  logger.info(`Server started in ${process.env.NODE_ENV || 'development'}`);
});

// =====================
// 🔹 GRACEFUL SHUTDOWN
// =====================
process.on('SIGTERM', () => {
  logger.info('SIGTERM received, shutting down...');
  server.close(() => {
    mongoose.connection.close(false, () => {
      process.exit(0);
    });
  });
});

process.on('unhandledRejection', (err) => {
  logger.error('Unhandled Promise Rejection:', err);
  server.close(() => process.exit(1));
});