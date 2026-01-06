const axios = require('axios');
const crypto = require('crypto');
const Order = require('../../models/order.model');
const Product = require('../../models/seller/product.model');
const { verifyMoMoSignature, createMoMoSignature } = require('../../utils/Momo.utils');

exports.createMoMoPayment = async (req, res) => {
  try {
    const { orderData } = req.body;

    if (!orderData) {
      return res.status(400).json({
        message: 'Missing order data',
      });
    }

    // ===== Validation orderData =====
    if (!orderData.products || orderData.products.length === 0) {
      return res.status(400).json({ message: 'Products is required' });
    }

    if (!orderData.deliveryInfo || !orderData.deliveryInfo.name || 
        !orderData.deliveryInfo.phone || !orderData.deliveryInfo.address) {
      return res.status(400).json({ message: 'Delivery info is required' });
    }

    if (!orderData.total || orderData.total <= 0) {
      return res.status(400).json({ message: 'Total is invalid' });
    }

    // ===== MoMo config =====
    const accessKey = process.env.MOMO_ACCESS_KEY || 'F8BBA842ECF85';
    const secretKey = process.env.MOMO_SECRET_KEY || 'K951B6PE1waDMi640xX08PD3vg6EkVlz';
    const partnerCode = process.env.MOMO_PARTNER_CODE || 'MOMO';

    // ===== Tạo orderId tạm thời (chưa lưu vào DB) =====
    const tempOrderId = 'TEMP_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9);
    
    // ===== Lưu orderData vào extraData để dùng sau =====
    const extraData = Buffer.from(JSON.stringify(orderData)).toString('base64');

    // ===== Thông tin thanh toán =====
    const orderInfo = `Thanh toan don hang`;
    const amount = orderData.total.toString();
    const orderId = tempOrderId;
    const requestId = orderId + '-' + new Date().getTime();

    // ===== URLs - Sử dụng deep link =====
    const redirectUrl = process.env.MOMO_REDIRECT_URL || 'econova://momo-result';
    const ipnUrl = process.env.MOMO_IPN_URL || 'https://192.168.1.163:5000/api/payment/momo/ipn';

    const requestType = 'payWithMethod';
    const orderGroupId = '';
    const autoCapture = true;
    const lang = 'vi';

    // ===== Create signature =====
    const signature = createMoMoSignature({
      accessKey,
      amount,
      extraData,
      ipnUrl,
      orderId,
      orderInfo,
      partnerCode,
      redirectUrl,
      requestId,
      requestType,
    }, secretKey);

    console.log('----- CREATING MOMO PAYMENT -----');
    console.log('Temp Order ID:', orderId);
    console.log('Amount:', amount);
    console.log('Redirect URL:', redirectUrl);
    console.log('Signature:', signature);

    // ===== Request body =====
    const requestBody = {
      partnerCode,
      partnerName: 'NongSanApp',
      storeId: 'NongSanStore',
      requestId,
      amount,
      orderId,
      orderInfo,
      redirectUrl,
      ipnUrl,
      lang,
      requestType,
      autoCapture,
      extraData,
      orderGroupId,
      signature,
    };

    // ===== Call MoMo API =====
    const result = await axios.post(
      'https://test-payment.momo.vn/v2/gateway/api/create',
      requestBody,
      {
        headers: {
          'Content-Type': 'application/json',
        },
      }
    );

    console.log('----- MOMO API RESPONSE -----');
    console.log('Result Code:', result.data.resultCode);
    console.log('Message:', result.data.message);
    console.log('Pay URL:', result.data.payUrl);
    console.log('Deep Link:', result.data.deeplink);

    if (result.data.resultCode === 0) {
      // Thành công - trả về payUrl (hoặc deeplink nếu có)
      return res.status(200).json({
        success: true,
        payUrl: result.data.deeplink || result.data.payUrl, // Ưu tiên deeplink
        tempOrderId: tempOrderId,
        deeplink: result.data.deeplink,
        qrCodeUrl: result.data.qrCodeUrl,
      });
    } else {
      // MoMo trả về lỗi
      return res.status(400).json({
        success: false,
        message: result.data.message || 'MoMo payment creation failed',
        resultCode: result.data.resultCode,
      });
    }
  } catch (error) {
    console.error('----- MOMO ERROR -----');
    console.error(error?.response?.data || error.message);

    return res.status(500).json({
      success: false,
      message: 'MoMo payment failed',
      error: error?.response?.data || error.message,
    });
  }
};

// ===== IPN Handler - TẠO ORDER SAU KHI THANH TOÁN THÀNH CÔNG =====
exports.momoIPN = async (req, res) => {
  try {
    console.log('----- MOMO IPN RECEIVED -----');
    console.log(JSON.stringify(req.body, null, 2));

    const {
      orderId,
      resultCode,
      message,
      transId,
      amount,
      extraData,
      signature,
    } = req.body;

    // ===== Verify signature =====
    const secretKey = process.env.MOMO_SECRET_KEY || 'K951B6PE1waDMi640xX08PD3vg6EkVlz';
    const isValid = verifyMoMoSignature(req.body, secretKey);

    if (!isValid) {
      console.error('❌ Invalid signature from MoMo');
      return res.status(400).json({ message: 'Invalid signature' });
    }

    console.log('✅ Signature verified');

    // ===== Giải mã orderData từ extraData =====
    let orderData;
    try {
      const decodedData = Buffer.from(extraData, 'base64').toString('utf-8');
      orderData = JSON.parse(decodedData);
      console.log('📦 Decoded order data:', orderData);
    } catch (error) {
      console.error('❌ Failed to decode extraData:', error);
      return res.status(400).json({ message: 'Invalid extraData' });
    }

    // ===== CHỈ TẠO ORDER KHI THANH TOÁN THÀNH CÔNG =====
    if (resultCode === 0) {
      try {
        // Kiểm tra xem order đã tồn tại chưa (tránh tạo duplicate)
        const existingOrder = await Order.findOne({ 
          'paymentInfo.tempOrderId': orderId 
        });

        if (existingOrder) {
          console.log(`⚠️ Order already exists: ${existingOrder._id}`);
          return res.status(200).json({ 
            message: 'Order already processed',
            resultCode: 0,
            orderId: existingOrder._id,
          });
        }

        // Lấy sellerId từ product đầu tiên
        const firstProduct = await Product.findById(orderData.products[0].productId);
        
        if (!firstProduct) {
          console.error('❌ Product not found');
          return res.status(400).json({ message: 'Product not found' });
        }

        // Tạo order mới
        const newOrder = new Order({
          buyerId: orderData.buyerId,
          sellerId: firstProduct.seller,
          products: orderData.products,
          deliveryInfo: orderData.deliveryInfo,
          deliveryMethod: orderData.deliveryMethod || 'standard',
          paymentMethod: 'momo',
          promoCode: orderData.promoCode,
          subtotal: orderData.subtotal,
          shippingFee: orderData.shippingFee || 0,
          discount: orderData.discount || 0,
          total: orderData.total,
          status: 'confirmed', // Đã thanh toán thành công
          paymentInfo: {
            tempOrderId: orderId,
            transId: transId,
            paidAt: new Date(),
            paymentStatus: 'paid',
          },
        });

        await newOrder.save();

        console.log(`✅ Order created successfully: ${newOrder._id}`);
        console.log('Transaction ID:', transId);

        // Trả về cho MoMo
        return res.status(200).json({ 
          message: 'OK',
          resultCode: 0,
          orderId: newOrder._id,
        });
      } catch (error) {
        console.error('❌ Error creating order:', error);
        return res.status(500).json({ 
          message: 'Error creating order',
          resultCode: 1000 
        });
      }
    } else {
      // Thanh toán thất bại - KHÔNG TẠO ORDER
      console.log(`❌ Payment failed: ${message}`);
      
      return res.status(200).json({ 
        message: 'Payment failed, no order created',
        resultCode: 0 
      });
    }
  } catch (error) {
    console.error('----- MOMO IPN ERROR -----');
    console.error(error);
    return res.status(500).json({ 
      message: 'Error processing IPN',
      resultCode: 1000 
    });
  }
};

// ===== Redirect callback handler (optional, nhưng tốt hơn nên có) =====
exports.momoRedirectCallback = async (req, res) => {
  try {
    console.log('----- MOMO REDIRECT CALLBACK -----');
    console.log('Query params:', req.query);

    const { resultCode, orderId, message } = req.query;

    // Build deep link với parameters
    const deepLink = `econova://momo-result?resultCode=${resultCode}&orderId=${orderId}&message=${encodeURIComponent(message || '')}`;
    
    console.log('Redirecting to:', deepLink);

    // HTML fallback nếu deep link không hoạt động
    const html = `
      <!DOCTYPE html>
      <html>
      <head>
        <title>Đang chuyển hướng...</title>
        <meta charset="UTF-8">
        <script>
          // Tự động redirect sau 1 giây
          setTimeout(() => {
            window.location.href = '${deepLink}';
          }, 1000);
        </script>
      </head>
      <body style="font-family: Arial; text-align: center; padding: 50px;">
        <h2>Đang xử lý thanh toán...</h2>
        <p>Vui lòng chờ trong giây lát</p>
        <p><a href="${deepLink}">Nhấn vào đây nếu không tự động chuyển</a></p>
      </body>
      </html>
    `;

    res.send(html);
  } catch (error) {
    console.error('----- REDIRECT ERROR -----');
    console.error(error);
    res.status(500).send('Error processing redirect');
  }
};

// ===== Check payment status =====
exports.checkPaymentStatus = async (req, res) => {
  try {
    const { tempOrderId } = req.params;
    
    console.log(`🔍 Checking payment status for temp order: ${tempOrderId}`);
    
    // Tìm order theo tempOrderId trong paymentInfo
    const order = await Order.findOne({ 
      'paymentInfo.tempOrderId': tempOrderId 
    })
      .populate('buyerId', 'name email')
      .populate('sellerId', 'username name')
      .populate('products.productId', 'name price images');
    
    if (!order) {
      // Chưa có order = chưa thanh toán
      return res.status(200).json({
        success: true,
        status: 'pending',
        message: 'Payment not completed yet',
      });
    }

    console.log(`✅ Order found - Status: ${order.status}, Payment: ${order.paymentInfo?.paymentStatus}`);

    return res.status(200).json({
      success: true,
      status: order.status,
      paymentStatus: order.paymentInfo?.paymentStatus,
      order: order,
    });
  } catch (error) {
    console.error('----- CHECK STATUS ERROR -----');
    console.error(error);
    return res.status(500).json({
      success: false,
      message: 'Error checking payment status',
    });
  }
};