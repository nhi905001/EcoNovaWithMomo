import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/order_model.dart';
import '../../../services/order_service.dart';
import '../../widgets/user/cart/badge_icon_button.dart';
import '../../widgets/user/myorders/order_card.dart';
import 'cart_screen.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen>
    with SingleTickerProviderStateMixin {

  late TabController _tabController;
  bool _isLoading = false;
  // Key để refresh FutureBuilder
  Key _futureKey = UniqueKey();
    
  final List<String> _tabs = [
    'Tất cả',
    'Chờ xác nhận',
    'Giao hàng',
    'Hoàn thành'
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<Order> _filterOrders(List<Order> orders, int index) {
    switch (index) {
      case 1:
        return orders.where((o) => o.status == 'pending').toList();
      case 2:
        return orders.where((o) => o.status == 'confirmed' || o.status == 'shipping').toList();
      case 3:
        return orders.where((o) => o.status == 'completed').toList();
      default:
        return orders;
    }
  }

  // Hủy đơn hàng
  Future<void> _cancelOrder(String orderId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận hủy đơn'),
        content: const Text('Bạn có chắc muốn hủy đơn hàng này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Không'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hủy đơn', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    try {
      await OrderService.cancelOrder(orderId);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Đã hủy đơn hàng thành công'),
            backgroundColor: Colors.green,
          ),
        );
        // Refresh danh sách đơn hàng
        setState(() {
          _futureKey = UniqueKey();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Xác nhận đã nhận hàng
  Future<void> _confirmReceived(String orderId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận đã nhận hàng'),
        content: const Text('Bạn đã nhận được đơn hàng này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Chưa'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Đã nhận', style: TextStyle(color: AppTheme.primary)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    try {
      await OrderService.confirmReceived(orderId);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Đã xác nhận nhận hàng thành công!'),
            backgroundColor: Colors.green,
          ),
        );
        // Refresh danh sách đơn hàng
        setState(() {
          _futureKey = UniqueKey();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Đơn hàng của tôi', style: AppTheme.heading3),
        actions: [
          BadgeIconButton(
            icon: Icons.shopping_cart_outlined,
            badgeCount: 1,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CartScreen()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textLight,
          indicatorColor: AppTheme.primary,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      
      body: Stack(
        children: [
          FutureBuilder<List<Order>>(
            key: _futureKey, // Dùng key để force rebuild
            future: OrderService.getOrders(),
            builder: (context, snapshot) {

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(
                        'Lỗi tải đơn hàng',
                        style: AppTheme.heading3,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${snapshot.error}',
                        style: AppTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }

              final orders = snapshot.data ?? [];

              if (orders.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_bag_outlined, size: 64, color: AppTheme.textLight),
                      const SizedBox(height: 16),
                      Text(
                        'Bạn chưa có đơn hàng nào',
                        style: AppTheme.bodyLarge.copyWith(color: AppTheme.textLight),
                      ),
                    ],
                  ),
                );
              }

              return TabBarView(
                controller: _tabController,
                children: List.generate(_tabs.length, (tabIndex) {
                  final filteredOrders = _filterOrders(orders, tabIndex);

                  if (filteredOrders.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inbox_outlined, size: 64, color: AppTheme.textLight),
                          const SizedBox(height: 16),
                          Text(
                            'Không có đơn hàng',
                            style: AppTheme.bodyLarge.copyWith(color: AppTheme.textLight),
                          ),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      setState(() {
                        _futureKey = UniqueKey();
                      });
                    },
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredOrders.length,
                      itemBuilder: (context, index) {
                        final order = filteredOrders[index];

                        return OrderCard(
                          orderTitle: order.sellerName ?? 'Không rõ shop',
                          orderCode: order.id ?? 'No ID', 
                          orderDate: order.createdAt != null 
                              ? '${order.createdAt.day}/${order.createdAt.month}/${order.createdAt.year}'
                              : '--/--/----',
                          status: order.status ?? 'pending',
                          totalAmount: order.total ?? 0.0,
                          products: order.items.map((item) {
                            return {
                              'name': item.name ?? 'Sản phẩm không tên',
                              'imageUrl': (item.images != null && item.images.isNotEmpty) 
                                  ? item.images[0] 
                                  : '',
                              'price': item.price ?? 0.0,
                              'quantity': item.quantity ?? 0,
                            };
                          }).toList(),
                          onPrimaryAction: () {
                            // TODO: Logic mua lại hoặc liên hệ shop
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Chức năng đang phát triển')),
                            );
                          },
                          onSecondaryAction: () {
                            // TODO: Logic đánh giá hoặc liên hệ shop
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Chức năng đang phát triển')),
                            );
                          },
                          onCancelOrder: () => _cancelOrder(order.id!),
                          onConfirmReceived: () => _confirmReceived(order.id!),
                        );
                      },
                    ),
                  );
                }),
              );
            },
          ),
          
          // Loading overlay
          if (_isLoading)
            Container(
              color: Colors.black26,
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
}