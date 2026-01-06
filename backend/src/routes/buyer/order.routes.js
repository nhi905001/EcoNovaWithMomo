const express = require('express');
const router = express.Router();

const orderController = require('../../controllers/buyer/order.controller');
const { authenticateToken } = require('../../middlewares/auth.middleware');

// Buyer routes
router.post('/', authenticateToken, orderController.createOrder);
router.get('/', authenticateToken, orderController.getOrders);

// Cancel order (chỉ khi đang confirmed hoặc pending)
router.patch('/:orderId/cancel', authenticateToken, orderController.cancelOrder);

// Confirm received (chỉ khi đang shipping)
router.patch('/:orderId/confirm-received', authenticateToken, orderController.confirmReceived);

module.exports = router;