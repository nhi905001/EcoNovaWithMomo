const express = require('express');
const router = express.Router();

const orderController = require('../../controllers/seller/order.controller');
const { authenticateToken } = require('../../middlewares/auth.middleware');

// ✅ Seller routes với authenticateToken
router.get('/', authenticateToken, orderController.getSellerOrders);
router.get('/:orderId', authenticateToken, orderController.getOrderDetail);
router.patch('/:orderId/status', authenticateToken, orderController.updateOrderStatus);

module.exports = router;