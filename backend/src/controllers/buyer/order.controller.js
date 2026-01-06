const Order = require('../../models/order.model');
const Product = require('../../models/seller/product.model');

/**
 * =============================
 * CREATE ORDER (BUYER)
 * =============================
 */
exports.createOrder = async (req, res) => {
  try {
    console.log('REQ.USER:', req.user);
    console.log('REQ.BODY:', req.body);

    const {
      products,
      deliveryInfo,
      deliveryMethod,
      paymentMethod,
      promoCode,
      subtotal,
      shippingFee,
      discount,
      total
    } = req.body;

    // ✅ Validation
    if (!products || products.length === 0) {
      return res.status(400).json({ message: 'Products is required' });
    }

    if (!deliveryInfo || !deliveryInfo.name || !deliveryInfo.phone || !deliveryInfo.address) {
      return res.status(400).json({ message: 'Delivery info is required' });
    }

    if (!total || total <= 0) {
      return res.status(400).json({ message: 'Total is invalid' });
    }

    // ✅ Lấy sellerId từ product đầu tiên
    const firstProduct = await Product.findById(products[0].productId);

    if (!firstProduct) {
      return res.status(400).json({ message: 'Product not found' });
    }

    console.log('SELLER ID:', firstProduct.seller);

    // ✅ Tạo order với đầy đủ thông tin
    const order = new Order({
      buyerId: req.user.id,
      sellerId: firstProduct.seller,
      products,
      deliveryInfo,
      deliveryMethod: deliveryMethod || 'standard',
      paymentMethod: paymentMethod || 'cash',
      promoCode,
      subtotal,
      shippingFee: shippingFee || 0,
      discount: discount || 0,
      total,
      status: 'pending' // Bắt đầu với trạng thái "waiting" (chờ xác nhận)
    });

    await order.save();

    console.log('Order created:', order);

    res.status(201).json({
      message: 'Order created successfully',
      order,
    });
  } catch (error) {
    console.error('Create order error:', error);
    res.status(500).json({ error: error.message });
  }
};

/**
 * =============================
 * GET ORDERS OF BUYER
 * =============================
 */
exports.getOrders = async (req, res) => {
  try {
    const orders = await Order.find({ buyerId: req.user.id })
      .populate('sellerId', 'username name phone')
      .populate({
        path: 'products.productId',
        select: 'name images price weight'
      })
      .sort({ createdAt: -1 });

    console.log("Orders found:", orders.length);

    res.json(orders);
  } catch (error) {
    console.error('Get orders error:', error);
    res.status(500).json({ error: error.message });
  }
};

/**
 * =============================
 * CANCEL ORDER (BUYER)
 * =============================
 */
exports.cancelOrder = async (req, res) => {
  try {
    const { orderId } = req.params;

    const order = await Order.findById(orderId);

    if (!order) {
      return res.status(404).json({ message: 'Order not found' });
    }

    // Kiểm tra xem order có thuộc về buyer này không
    if (order.buyerId.toString() !== req.user.id) {
      return res.status(403).json({ message: 'Unauthorized' });
    }

    // Chỉ cho phép hủy khi trạng thái là confirmed hoặc pending
    if (!['confirmed', 'pending'].includes(order.status)) {
      return res.status(400).json({ 
        message: 'Không thể hủy đơn hàng ở trạng thái hiện tại' 
      });
    }

    order.status = 'cancelled';
    order.cancelledAt = new Date();
    order.cancelledBy = 'buyer';
    
    await order.save();

    res.json({
      message: 'Đơn hàng đã được hủy thành công',
      order,
    });
  } catch (error) {
    console.error('Cancel order error:', error);
    res.status(500).json({ error: error.message });
  }
};

/**
 * =============================
 * CONFIRM RECEIVED ORDER (BUYER)
 * =============================
 */
exports.confirmReceived = async (req, res) => {
  try {
    const { orderId } = req.params;

    const order = await Order.findById(orderId);

    if (!order) {
      return res.status(404).json({ message: 'Order not found' });
    }

    // Kiểm tra xem order có thuộc về buyer này không
    if (order.buyerId.toString() !== req.user.id) {
      return res.status(403).json({ message: 'Unauthorized' });
    }

    // Chỉ cho phép xác nhận khi trạng thái là shipping
    if (order.status !== 'shipping') {
      return res.status(400).json({ 
        message: 'Chỉ có thể xác nhận đơn hàng đang được giao' 
      });
    }

    order.status = 'completed';
    order.completedAt = new Date();
    
    await order.save();

    res.json({
      message: 'Đã xác nhận nhận hàng thành công',
      order,
    });
  } catch (error) {
    console.error('Confirm received error:', error);
    res.status(500).json({ error: error.message });
  }
};