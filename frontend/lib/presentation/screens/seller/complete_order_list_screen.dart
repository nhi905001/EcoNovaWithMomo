import 'package:flutter/material.dart';
import 'dart:convert';
import '../../../core/theme/app_theme.dart';
import '../../../services/seller/order_service.dart';
import '../../widgets/seller/order/compact_order_card.dart';
import '../../widgets/seller/order/order_filter_chip.dart';
import '../../widgets/seller/order/order_stats_row.dart';
import '../../widgets/seller/products/search_filter_bar.dart';
import 'order_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CompleteOrderListScreen extends StatefulWidget {
  const CompleteOrderListScreen({Key? key}) : super(key: key);

  @override
  State<CompleteOrderListScreen> createState() => _CompleteOrderListScreenState();
}

class _CompleteOrderListScreenState extends State<CompleteOrderListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final OrderService _orderService = OrderService();
  
  String _selectedFilter = 'all';
  String _sortBy = 'newest';
  List<dynamic> _allOrders = [];
  bool _isLoading = true;
  String? _token;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Lấy token và load đơn hàng
  Future<void> _loadOrders() async {
    setState(() => _isLoading = true);
    
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString('token');
      
      if (_token == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Vui lòng đăng nhập lại'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      final orders = await _orderService.getSellerOrders(_token!);
      
      if (mounted) {
        setState(() {
          _allOrders = orders;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ Error loading orders: $e');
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

  /// Xử lý quick action (xác nhận hoặc giao hàng)
  Future<void> _handleQuickAction(String orderId, String currentStatus) async {
    if (_token == null) return;

    String newStatus = currentStatus == 'pending' ? 'confirmed' : 'shipping';
    String shortOrderId = _shortenOrderId(orderId);
    
    final success = await _orderService.updateOrderStatus(_token!, orderId, newStatus);
    
    if (success) {
      await _loadOrders();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Đã ${currentStatus == 'pending' ? 'xác nhận' : 'bắt đầu giao'} đơn hàng #$shortOrderId',
            ),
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

  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Sắp xếp theo', style: AppTheme.heading2),
            const SizedBox(height: 16),
            _buildSortOption('Mới nhất', 'newest'),
            _buildSortOption('Cũ nhất', 'oldest'),
            _buildSortOption('Giá cao nhất', 'price_high'),
            _buildSortOption('Giá thấp nhất', 'price_low'),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSortOption(String label, String value) {
    return RadioListTile<String>(
      title: Text(label),
      value: value,
      groupValue: _sortBy,
      activeColor: AppTheme.primary,
      onChanged: (val) {
        setState(() => _sortBy = val!);
        Navigator.pop(context);
      },
      controlAffinity: ListTileControlAffinity.trailing,
    );
  }

  void _showDateFilter() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Lọc theo thời gian', style: AppTheme.heading2),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.today),
              title: const Text('Hôm nay'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.date_range),
              title: const Text('7 ngày qua'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month),
              title: const Text('30 ngày qua'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Tùy chọn'),
              onTap: () async {
                Navigator.pop(context);
                await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  /// Rút gọn order ID (lấy 8 ký tự cuối)
  String _shortenOrderId(String orderId) {
    if (orderId.length <= 8) return orderId;
    return orderId.substring(orderId.length - 8);
  }

  /// Format số tiền theo định dạng Việt Nam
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

  /// Parse double an toàn
  double _parseDouble(dynamic value) {
    if (value == null) return 0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  /// Chuyển đổi dữ liệu từ server sang format hiển thị
  Map<String, dynamic> _convertOrderData(dynamic order) {
    // Tính tổng tiền và số lượng sản phẩm
    int totalItems = 0;
    double totalAmount = 0;
    
    if (order['products'] != null && order['products'] is List) {
      for (var item in order['products']) {
        int quantity = item['quantity'] is int 
            ? item['quantity'] 
            : int.tryParse(item['quantity']?.toString() ?? '0') ?? 0;
        totalItems += quantity;
        
        // ✅ Lấy giá từ item['price']
        double price = _parseDouble(item['price']);
        totalAmount += price * quantity;
      }
    }
    
    // Ưu tiên dùng total từ server
    if (order['total'] != null) {
      totalAmount = _parseDouble(order['total']);
    }

    // Thông tin buyer (có thể null nếu chưa populate)
    String buyerName = 'Khách hàng';
    String buyerAvatar = 'https://via.placeholder.com/150';
    
    if (order['buyerId'] != null) {
      buyerName = order['buyerId']['name'] ?? 
                  order['deliveryInfo']?['name'] ?? 
                  'Khách hàng';
      buyerAvatar = order['buyerId']['avatar'] ?? 'https://via.placeholder.com/150';
    } else if (order['deliveryInfo'] != null) {
      buyerName = order['deliveryInfo']['name'] ?? 'Khách hàng';
    }

    // Xử lý status
    String statusText = '';
    Color statusColor = AppTheme.textSecondary;
    
    switch (order['status']) {
      case 'pending':
        statusText = 'Chờ xác nhận';
        statusColor = AppTheme.warningColor;
        break;
      case 'confirmed':
        statusText = 'Đã xác nhận';
        statusColor = AppTheme.primary;
        break;
      case 'shipping':
        statusText = 'Đang giao';
        statusColor = Colors.blue;
        break;
      case 'completed':
        statusText = 'Hoàn thành';
        statusColor = AppTheme.successColor;
        break;
      case 'cancelled':
        statusText = 'Đã hủy';
        statusColor = AppTheme.errorColor;
        break;
      default:
        statusText = 'Không xác định';
    }

    return {
      'id': order['_id'],
      'shortId': _shortenOrderId(order['_id']),
      'customer': buyerName,
      'avatar': buyerAvatar,
      'items': totalItems,
      'total': _formatCurrency(totalAmount),
      'totalAmount': totalAmount,
      'time': _formatOrderTime(order['createdAt']),
      'status': order['status'],
      'statusText': statusText,
      'statusColor': statusColor,
    };
  }

  /// Format thời gian hiển thị
  String _formatOrderTime(String? createdAt) {
    if (createdAt == null) return 'Không rõ';
    
    try {
      final orderDate = DateTime.parse(createdAt);
      final now = DateTime.now();
      final difference = now.difference(orderDate);

      if (difference.inMinutes < 60) {
        return '${difference.inMinutes} phút trước';
      } else if (difference.inHours < 24) {
        return '${difference.inHours} giờ trước';
      } else if (difference.inDays == 1) {
        return 'Hôm qua';
      } else if (difference.inDays < 7) {
        return '${difference.inDays} ngày trước';
      } else {
        return '${orderDate.day}/${orderDate.month}/${orderDate.year}';
      }
    } catch (e) {
      return 'Không rõ';
    }
  }

  /// Lọc đơn hàng theo filter
  List<Map<String, dynamic>> _getFilteredOrders() {
    List<Map<String, dynamic>> converted = _allOrders
        .map((order) => _convertOrderData(order))
        .toList();
    
    // Lọc theo status
    if (_selectedFilter != 'all') {
      converted = converted
          .where((order) => order['status'] == _selectedFilter)
          .toList();
    }

    // Lọc theo search
    if (_searchController.text.isNotEmpty) {
      final searchQuery = _searchController.text.toLowerCase();
      converted = converted.where((order) {
        return order['shortId'].toString().toLowerCase().contains(searchQuery) ||
               order['customer'].toString().toLowerCase().contains(searchQuery);
      }).toList();
    }

    // Sắp xếp
    switch (_sortBy) {
      case 'oldest':
        converted = converted.reversed.toList();
        break;
      case 'price_high':
        converted.sort((a, b) => (b['totalAmount'] as double).compareTo(a['totalAmount'] as double));
        break;
      case 'price_low':
        converted.sort((a, b) => (a['totalAmount'] as double).compareTo(b['totalAmount'] as double));
        break;
      case 'newest':
      default:
        // Đã sắp xếp từ server
        break;
    }

    return converted;
  }

  /// Tính toán thống kê
  Map<String, int> _calculateStats() {
    return {
      'total': _allOrders.length,
      'pending': _allOrders.where((o) => o['status'] == 'pending').length,
      'shipping': _allOrders.where((o) => o['status'] == 'shipping').length,
      'completedToday': _allOrders.where((o) {
        if (o['status'] != 'completed') return false;
        try {
          final orderDate = DateTime.parse(o['createdAt']);
          final now = DateTime.now();
          return orderDate.year == now.year &&
                 orderDate.month == now.month &&
                 orderDate.day == now.day;
        } catch (e) {
          return false;
        }
      }).length,
    };
  }

  @override
  Widget build(BuildContext context) {
    final filteredOrders = _getFilteredOrders();
    final stats = _calculateStats();

    return Scaffold(
      backgroundColor: AppTheme.cardBackground,
      appBar: AppBar(
        title: const Text('Quản lý đơn hàng', style: AppTheme.heading2),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadOrders,
            tooltip: 'Làm mới',
          ),
          IconButton(
            icon: const Icon(Icons.calendar_today_outlined),
            onPressed: _showDateFilter,
            tooltip: 'Lọc theo ngày',
          ),
          IconButton(
            icon: const Icon(Icons.sort),
            onPressed: _showSortOptions,
            tooltip: 'Sắp xếp',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                OrderStatsRow(
                  totalOrders: stats['total']!,
                  pendingOrders: stats['pending']!,
                  shippingOrders: stats['shipping']!,
                  completedToday: stats['completedToday']!,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SearchFilterBar(
                    searchController: _searchController,
                    onFilterTap: _showDateFilter,
                  ),
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      OrderFilterChip(
                        label: 'Tất cả',
                        count: stats['total'],
                        isSelected: _selectedFilter == 'all',
                        onTap: () => setState(() => _selectedFilter = 'all'),
                      ),
                      const SizedBox(width: 8),
                      OrderFilterChip(
                        label: 'Chờ xác nhận',
                        count: stats['pending'],
                        isSelected: _selectedFilter == 'pending',
                        onTap: () => setState(() => _selectedFilter = 'pending'),
                        color: AppTheme.warningColor,
                      ),
                      const SizedBox(width: 8),
                      OrderFilterChip(
                        label: 'Đã xác nhận',
                        count: _allOrders.where((o) => o['status'] == 'confirmed').length,
                        isSelected: _selectedFilter == 'confirmed',
                        onTap: () => setState(() => _selectedFilter = 'confirmed'),
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 8),
                      OrderFilterChip(
                        label: 'Đang giao',
                        count: stats['shipping'],
                        isSelected: _selectedFilter == 'shipping',
                        onTap: () => setState(() => _selectedFilter = 'shipping'),
                        color: Colors.blue,
                      ),
                      const SizedBox(width: 8),
                      OrderFilterChip(
                        label: 'Hoàn thành',
                        count: _allOrders.where((o) => o['status'] == 'completed').length,
                        isSelected: _selectedFilter == 'completed',
                        onTap: () => setState(() => _selectedFilter = 'completed'),
                        color: AppTheme.successColor,
                      ),
                      const SizedBox(width: 8),
                      OrderFilterChip(
                        label: 'Đã hủy',
                        count: _allOrders.where((o) => o['status'] == 'cancelled').length,
                        isSelected: _selectedFilter == 'cancelled',
                        onTap: () => setState(() => _selectedFilter = 'cancelled'),
                        color: AppTheme.errorColor,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: filteredOrders.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.inbox_outlined,
                                size: 80,
                                color: AppTheme.textLight,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Không có đơn hàng',
                                style: AppTheme.heading3.copyWith(color: AppTheme.textSecondary),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Chưa có đơn hàng nào trong mục này',
                                style: AppTheme.bodySmall.copyWith(color: AppTheme.textLight),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadOrders,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: filteredOrders.length,
                            itemBuilder: (context, index) {
                              final order = filteredOrders[index];
                              return CompactOrderCard(
                                orderId: order['shortId'],
                                customerName: order['customer'],
                                customerAvatar: order['avatar'],
                                itemCount: order['items'],
                                totalAmount: order['total'],
                                orderTime: order['time'],
                                status: order['statusText'],
                                statusColor: order['statusColor'],
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => OrderDetailScreen(
                                        orderId: order['id'],
                                        token: _token!,
                                      ),
                                    ),
                                  );
                                },
                                quickActionLabel: order['status'] == 'pending'
                                    ? 'Xác nhận'
                                    : order['status'] == 'confirmed'
                                        ? 'Giao hàng'
                                        : null,
                                onQuickAction: order['status'] == 'pending' ||
                                        order['status'] == 'confirmed'
                                    ? () => _handleQuickAction(order['id'], order['status'])
                                    : null,
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
  }
}