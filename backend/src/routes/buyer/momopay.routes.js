const express = require('express');
const router = express.Router();

const { 
  createMoMoPayment, 
  momoIPN, 
  momoRedirectCallback,
  checkPaymentStatus,
} = require('../../controllers/buyer/momopay.controller');

// Tạo thanh toán MoMo
router.post('/payment/momo', createMoMoPayment);

// IPN callback từ MoMo (server-to-server)
router.post('/payment/momo/ipn', momoIPN);

// Redirect callback (optional - nếu MoMo redirect qua web trước)
router.get('/payment/momo/callback', momoRedirectCallback);

// Check trạng thái thanh toán
router.get('/payment/momo/status/:tempOrderId', checkPaymentStatus);

module.exports = router;