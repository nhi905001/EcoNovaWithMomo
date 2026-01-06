const Order = require('../../models/order.model');

/**
 * =============================
 * GET ORDERS OF SELLER
 * =============================
 */
exports.getSellerOrders = async (req, res) => {
  try {
    console.log('REQ.USER:', req.user);
    
    // ✅ Lấy sellerId từ req.user.id (được set bởi authenticateToken middleware)
    const sellerId = req.user.id;

    const orders = await Order.find({ sellerId })
      .populate('buyerId', 'name phone address avatar')
      .populate({
        path: 'products.productId',
        select: 'name images price weight'
      })
      .sort({ createdAt: -1 });

    console.log("Seller orders found:", orders.length);

    res.json({
      success: true,
      orders
    });
  } catch (error) {
    console.error('Get seller orders error:', error);
    res.status(500).json({ error: error.message });
  }
};

/**
 * =============================
 * GET ORDER DETAIL
 * =============================
 */
exports.getOrderDetail = async (req, res) => {
  try {
    const { orderId } = req.params;
    const userId = req.user.id;

    const order = await Order.findById(orderId)
      .populate('buyerId', 'name phone address avatar')
      .populate({
        path: 'products.productId',
        select: 'name images price weight'
      });

    if (!order) {
      return res.status(404).json({ message: 'Order not found' });
    }

    // ✅ Kiểm tra quyền truy cập (chỉ buyer hoặc seller mới xem được)
    const buyerIdStr = order.buyerId._id.toString();
    const sellerIdStr = order.sellerId.toString();
    
    if (buyerIdStr !== userId && sellerIdStr !== userId) {
      return res.status(403).json({ message: 'Access denied' });
    }

    console.log("Order detail:", order._id);

    res.json({
      success: true,
      order
    });
  } catch (error) {
    console.error('Get order detail error:', error);
    res.status(500).json({ error: error.message });
  }
};

/**
 * =============================
 * UPDATE ORDER STATUS
 * =============================
 */
exports.updateOrderStatus = async (req, res) => {
  try {
    const { orderId } = req.params;
    const { status } = req.body;
    const sellerId = req.user.id;

    const validStatuses = ['pending', 'confirmed', 'shipping', 'completed', 'cancelled'];

    if (!validStatuses.includes(status)) {
      return res.status(400).json({ message: 'Invalid status' });
    }

    const order = await Order.findById(orderId);

    if (!order) {
      return res.status(404).json({ message: 'Order not found' });
    }

    // ✅ Chỉ seller mới được update status
    if (order.sellerId.toString() !== sellerId) {
      return res.status(403).json({ message: 'Access denied' });
    }

    order.status = status;
    await order.save();

    console.log(`Order ${orderId} status updated to ${status}`);

    res.json({
      success: true,
      message: 'Status updated successfully',
      order
    });
  } catch (error) {
    console.error('Update order status error:', error);
    res.status(500).json({ error: error.message });
  }
};