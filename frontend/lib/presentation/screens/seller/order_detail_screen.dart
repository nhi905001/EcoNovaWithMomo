import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../widgets/seller/order/customer_info_card.dart';
import '../../widgets/seller/order/order_product_item.dart';
import '../../widgets/seller/order/order_summary_card.dart';
import '../../widgets/seller/order/order_timeline_item.dart';
import '../../../services/seller/order_service.dart';
import '../../../services/auth_service.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;
  final String token;

  const OrderDetailScreen({
    Key? key,
    required this.orderId,
    required this.token,
  }) : super(key: key);

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  String _orderStatus = 'pending';
  late OrderService _orderService;
  Map<String, dynamic>? _orderData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _orderService = OrderService();
    _loadOrderData();
  }

  // ✅ Load data đúng cách
  Future<void> _loadOrderData() async {
    setState(() => _isLoading = true);
    
    try {
      final order = await _orderService.getOrderDetail(
        widget.token,
        widget.orderId,
      );
      
      if (order != null && mounted) {
        setState(() {
          _orderData = order;
          _orderStatus = order['status'] ?? 'pending';
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print('Error loading order: $e');
      setState(() => _isLoading = false);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi tải đơn hàng: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Color _getStatusColor() {
    switch (_orderStatus) {
      case 'pending':
        return AppTheme.warningColor;
      case 'confirmed':
        return AppTheme.primary;
      case 'shipping':
        return Colors.blue;
      case 'completed':
        return AppTheme.successColor;
      case 'cancelled':
        return AppTheme.errorColor;
      default:
        return AppTheme.textLight;
    }
  }

  String _getStatusText() {
    switch (_orderStatus) {
      case 'pending':
        return 'Chờ xác nhận';
      case 'confirmed':
        return 'Đã xác nhận';
      case 'shipping':
        return 'Đang giao hàng';
      case 'completed':
        return 'Hoàn thành';
      case 'cancelled':
        return 'Đã hủy';
      default:
        return 'Không xác định';
    }
  }

  // ✅ Cập nhật trạng thái và reload data
  Future<void> _updateOrderStatus(String action) async {
    String newStatus = '';
    
    if (action == 'xác nhận') {
      newStatus = 'confirmed';
    } else if (action == 'giao hàng') {
      newStatus = 'shipping';
    } else if (action == 'hoàn thành') {
      newStatus = 'completed';
    } else if (action == 'hủy') {
      newStatus = 'cancelled';
    }

    final success = await _orderService.updateOrderStatus(
      widget.token,
      widget.orderId,
      newStatus,
    );

    if (success) {
      // Reload lại data
      await _loadOrderData();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã $action đơn hàng thành công'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cập nhật thất bại'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _showConfirmDialog(String action) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Xác nhận $action', style: AppTheme.heading3),
        content: Text(
          'Bạn có chắc chắn muốn $action đơn hàng #${widget.orderId}?',
          style: AppTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _updateOrderStatus(action); // ✅ Gọi hàm update mới
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: action == 'hủy' ? AppTheme.errorColor : AppTheme.primary,
            ),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cardBackground,
      appBar: AppBar(
        title: Text('Đơn hàng #${widget.orderId}', style: AppTheme.heading3),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadOrderData,
            tooltip: 'Làm mới',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'print') {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Đang in đơn hàng...')),
                );
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'print',
                child: Row(
                  children: [
                    Icon(Icons.print, size: 20),
                    SizedBox(width: 12),
                    Text('In đơn hàng'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _orderData == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 80,
                        color: AppTheme.errorColor,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Không lấy được dữ liệu đơn hàng',
                        style: AppTheme.heading3,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Order ID: ${widget.orderId}',
                        style: AppTheme.bodySmall.copyWith(color: AppTheme.textLight),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: _loadOrderData,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Thử lại'),
                      ),
                    ],
                  ),
                )
              : _buildOrderContent(_orderData!),
      bottomSheet: _isLoading || _orderData == null
          ? null
          : (_orderStatus == 'cancelled' || _orderStatus == 'completed')
              ? null
              : Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: AppTheme.background,
                    border: Border(
                      top: BorderSide(color: AppTheme.borderColor),
                    ),
                  ),
                  child: SafeArea(
                    child: _buildActionButtons(),
                  ),
                ),
    );
  }

  Widget _buildOrderContent(Map<String, dynamic> order) {
    print('Building order content with status: ${order['status']}');
    
    final buyerInfo = order['buyerId'] ?? {};
    final products = order['products'] ?? [];
    
    return SingleChildScrollView(
      child: Column(
        children: [
          // Status badge
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: AppTheme.background,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _getStatusColor().withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _getStatusColor()),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_getStatusIcon(), color: _getStatusColor(), size: 20),
                  const SizedBox(width: 8),
                  Text(
                    _getStatusText(),
                    style: AppTheme.heading3.copyWith(
                      color: _getStatusColor(),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Customer Info
          CustomerInfoCard(
            name: order['deliveryInfo']?['name'] ?? buyerInfo['name'] ?? 'Khách hàng',
            phone: order['deliveryInfo']?['phone'] ?? buyerInfo['phone'] ?? 'Chưa có SĐT',
            address: order['deliveryInfo']?['address'] ?? buyerInfo['address'] ?? 'Chưa có địa chỉ',
            onCall: () {},
            onMessage: () {},
          ),

          const SizedBox(height: 8),

          // Products
          Container(
            color: AppTheme.background,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Sản phẩm', style: AppTheme.heading3),
                const SizedBox(height: 12),
                ...products.map<Widget>((item) {
                  final product = item['productId'] ?? {};
                  
                  // ✅ Lấy giá từ ITEM, không phải product
                  double price = _parseDouble(item['price']);
                  int quantity = _parseInt(item['quantity']);
                  final total = price * quantity;
                  
                  print('Product: ${product['name']}, Price: $price, Quantity: $quantity, Total: $total');
                  
                  // Lấy hình ảnh
                  String imageUrl = 'https://via.placeholder.com/100';
                  if (product['images'] != null && product['images'] is List) {
                    final images = product['images'] as List;
                    if (images.isNotEmpty) {
                      imageUrl = images[0].toString();
                    }
                  }
                  
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: OrderProductItem(
                      imageUrl: imageUrl,
                      name: product['name']?.toString() ?? 'Sản phẩm',
                      weight: product['weight']?.toString() ?? '',
                      quantity: quantity,
                      price: _formatCurrency(price),
                      totalPrice: _formatCurrency(total),
                    ),
                  );
                }).toList(),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Order Summary
          Container(
            color: AppTheme.background,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tổng đơn hàng', style: AppTheme.heading3),
                const SizedBox(height: 12),
                _buildSummaryRow('Tạm tính', _formatCurrency(_getOrderTotal(order))),
                _buildSummaryRow('Phí vận chuyển', '0đ'),
                const Divider(height: 24),
                _buildSummaryRow(
                  'Tổng cộng',
                  _formatCurrency(_getOrderTotal(order)),
                  isTotal: true,
                ),
              ],
            ),
          ),

          const SizedBox(height: 100),
        ],
      ),
    );
  }

  // Helper functions
  double _parseDouble(dynamic value) {
    if (value == null) return 0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  double _getOrderTotal(Map<String, dynamic> order) {
    // Ưu tiên dùng total từ API
    if (order['total'] != null) {
      return _parseDouble(order['total']);
    }
    
    // Nếu không có thì tính từ products
    double total = 0;
    final products = order['products'] ?? [];
    
    for (var item in products) {
      // ✅ Lấy giá từ item['price']
      double price = _parseDouble(item['price']);
      int quantity = _parseInt(item['quantity']);
      total += price * quantity;
    }
    
    return total;
  }

  Widget _buildSummaryRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: isTotal ? AppTheme.heading3 : AppTheme.bodyMedium,
          ),
          Text(
            value,
            style: isTotal
                ? AppTheme.heading2.copyWith(color: AppTheme.primary)
                : AppTheme.bodyMedium.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  String _formatCurrency(double amount) {
    int roundedAmount = amount.round();
    String amountStr = roundedAmount.toString();
    String formatted = '';
    int counter = 0;
    
    for (int i = amountStr.length - 1; i >= 0; i--) {
      if (counter > 0 && counter % 3 == 0) {
        formatted = '.$formatted';
      }
      formatted = amountStr[i] + formatted;
      counter++;
    }
    
    return '${formatted}đ';
  }

  IconData _getStatusIcon() {
    switch (_orderStatus) {
      case 'pending':
        return Icons.schedule;
      case 'confirmed':
        return Icons.check_circle;
      case 'shipping':
        return Icons.local_shipping;
      case 'completed':
        return Icons.done_all;
      case 'cancelled':
        return Icons.cancel;
      default:
        return Icons.help_outline;
    }
  }

  Widget _buildActionButtons() {
    if (_orderStatus == 'pending') {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => _showConfirmDialog('hủy'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.errorColor,
                side: const BorderSide(color: AppTheme.errorColor),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Từ chối'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: () => _showConfirmDialog('xác nhận'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Xác nhận'),
            ),
          ),
        ],
      );
    } else if (_orderStatus == 'confirmed') {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () => _showConfirmDialog('giao hàng'),
          icon: const Icon(Icons.local_shipping_outlined),
          label: const Text('Bắt đầu giao hàng'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      );
    } else if (_orderStatus == 'shipping') {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () => _showConfirmDialog('hoàn thành'),
          icon: const Icon(Icons.check_circle_outline),
          label: const Text('Xác nhận đã giao'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            backgroundColor: AppTheme.successColor,
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}