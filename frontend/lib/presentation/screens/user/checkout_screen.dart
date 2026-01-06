import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import 'package:app_links/app_links.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/cart_item.dart';
import '../../../providers/cart_provider.dart';
import '../../../services/auth_service.dart';
import '../../../services/order_service.dart';
import '../../../services/momo_payment_service.dart';
import '../../widgets/dialogs/delivery_info_dialog.dart';
import '../../widgets/dialogs/promo_code_dialog.dart';
import '../../widgets/dialogs/payment_method_dialog.dart';
import '../../widgets/dialogs/delivery_method_dialog.dart';
import '../../widgets/dialogs/success_dialog.dart';
import '../../widgets/user/cart/cart_item_card.dart';

export '../../widgets/dialogs/promo_code_dialog.dart' show availablePromoCodes;
export '../../widgets/dialogs/delivery_info_dialog.dart' show DeliveryInfo;

class CheckoutScreen extends StatefulWidget {
  final List<CartItem> cartItems;
  final double subtotal;

  const CheckoutScreen({
    Key? key,
    required this.cartItems,
    required this.subtotal,
  }) : super(key: key);

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  // Payment & Delivery State
  String selectedPaymentMethod = 'cod';
  String selectedDeliveryMethod = 'standard';
  String? selectedPromoId;

  // Order State
  late List<CartItem> orderProducts;
  bool isProcessing = false;

  // MoMo Payment State
  Timer? _pollingTimer;
  String? currentTempOrderId;
  final AppLinks _appLinks = AppLinks(); // ← THÊM
  StreamSubscription? _linkSubscription;

  // Delivery Information
  String deliveryName = 'Nguyễn Văn A';
  String deliveryPhone = '0702192094';
  String deliveryAddress =
      '17 Hai Bà Trưng, Phường Bến Nghé, Quận 1, Tp.Hồ Chí Minh';

  @override
  void initState() {
    super.initState();
    orderProducts = List.from(widget.cartItems);
    //WidgetsBinding.instance.addObserver();

    // Initialize AppLinks
    //_initDeepLink();
    _listenMoMoResult();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _linkSubscription?.cancel();
    super.dispose();
  }

  // ==================== COMPUTED PROPERTIES ====================

  double get baseShippingFee {
    return selectedDeliveryMethod == 'express' ? 25000 : 0;
  }

  double get finalShippingFee {
    if (selectedPromoId == null) return baseShippingFee;

    final promo = availablePromoCodes.firstWhere(
      (p) => p.id == selectedPromoId,
      orElse: () => availablePromoCodes[0],
    );

    final isFreeship = promo.code.toUpperCase().contains('FREESHIP') ||
        promo.code.toUpperCase() == 'FREESHIP';

    if (isFreeship) {
      final discountedFee = baseShippingFee - promo.discount;
      return discountedFee < 0 ? 0 : discountedFee;
    }

    return baseShippingFee;
  }

  double get productDiscount {
    if (selectedPromoId == null) return 0;

    final promo = availablePromoCodes.firstWhere(
      (p) => p.id == selectedPromoId,
      orElse: () => availablePromoCodes[0],
    );

    final isFreeship = promo.code.toUpperCase().contains('FREESHIP') ||
        promo.code.toUpperCase() == 'FREESHIP';

    return isFreeship ? 0 : promo.discount;
  }

  double get total => widget.subtotal + finalShippingFee - productDiscount;

  String get selectedPromoCode {
    if (selectedPromoId == null) return 'Chọn mã';
    final promo = availablePromoCodes.firstWhere(
      (p) => p.id == selectedPromoId,
      orElse: () => availablePromoCodes[0],
    );
    return promo.code;
  }

  String get selectedPromoTitle {
    if (selectedPromoId == null) return 'Chọn mã giảm giá';
    final promo = availablePromoCodes.firstWhere(
      (p) => p.id == selectedPromoId,
      orElse: () => availablePromoCodes[0],
    );
    return promo.title;
  }

  String get paymentMethodLabel {
    switch (selectedPaymentMethod) {
      case 'cod':
        return 'Tiền mặt';
      case 'banking':
        return 'Internet Banking';
      case 'momo':
        return 'Ví Momo';
      case 'wallet':
        return 'Ví trả sau';
      default:
        return 'Tiền mặt';
    }
  }

  // ==================== MOMO DEEP LINK LISTENER ====================

  void _listenMoMoResult() {
    _linkSubscription = _appLinks.uriLinkStream.listen((Uri? uri) async {
      if (uri == null) return;

      print('🔗 Deep link received: $uri');
      print('   Scheme: ${uri.scheme}');
      print('   Host: ${uri.host}');
      print('   Query: ${uri.queryParameters}');

      // Check deep link from MoMo: econova://momo-result
      if (uri.scheme == 'econova' && uri.host == 'momo-result') {
        final resultCode = uri.queryParameters['resultCode'];
        final orderId = uri.queryParameters['orderId'];
        final message = uri.queryParameters['message'];

        print('📱 MoMo callback received');
        print('   Result Code: $resultCode');
        print('   Order ID: $orderId');
        print('   Message: $message');

        // Stop polling
        _pollingTimer?.cancel();

        if (resultCode == '0') {
          // Payment successful
          print('✅ Payment successful!');

          if (mounted) {
            setState(() => isProcessing = false);
            context.read<CartProvider>().clearCart();
            _showSuccessDialog();
          }
        } else {
          // Payment failed
          print('❌ Payment failed');

          if (mounted) {
            setState(() => isProcessing = false);
            _showErrorSnackBar(
              'Thanh toán thất bại: ${message ?? "Lỗi không xác định"}',
            );
          }
        }
      }
    }, onError: (err) {
      print('❌ Deep link error: $err');
    });
  }

  // ==================== PAYMENT HANDLERS ====================

  Future<void> _handleCheckout() async {
    if (isProcessing) return;

    if (selectedPaymentMethod == 'momo') {
      await _handleMoMoPayment();
    } else {
      await _handleCODPayment();
    }
  }

  Future<void> _handleCODPayment() async {
    try {
      setState(() => isProcessing = true);

      final token = await AuthService.getToken();
      if (token == null) {
        throw Exception('Bạn chưa đăng nhập');
      }

      final products = _buildProductList();

      await OrderService.createOrder(
        token: token,
        deliveryInfo: {
          'name': deliveryName,
          'phone': deliveryPhone,
          'address': deliveryAddress,
        },
        deliveryMethod: selectedDeliveryMethod,
        paymentMethod: selectedPaymentMethod,
        promoCode: selectedPromoId,
        products: products,
        subtotal: widget.subtotal.toInt(),
        shippingFee: finalShippingFee.toInt(),
        discount: productDiscount.toInt(),
        total: total.toInt(),
      );

      if (mounted) {
        context.read<CartProvider>().clearCart();
        setState(() => isProcessing = false);
        _showSuccessDialog();
      }
    } catch (e) {
      print('❌ COD Payment Error: $e');
      if (mounted) {
        setState(() => isProcessing = false);
        _showErrorSnackBar(e.toString());
      }
    }
  }

  Future<void> _handleMoMoPayment() async {
    try {
      setState(() => isProcessing = true);

      final token = await AuthService.getToken();
      if (token == null) {
        throw Exception('Bạn chưa đăng nhập');
      }

      // Get buyerId from token
      final userData = await AuthService.getUserData();
      final buyerId = userData?['id'];

      if (buyerId == null) {
        throw Exception('Không thể lấy thông tin người dùng');
      }

      final products = _buildProductList();

      // Create order data for MoMo
      final orderData = {
        'buyerId': buyerId,
        'deliveryInfo': {
          'name': deliveryName,
          'phone': deliveryPhone,
          'address': deliveryAddress,
        },
        'deliveryMethod': selectedDeliveryMethod,
        'paymentMethod': 'momo',
        'promoCode': selectedPromoId,
        'products': products,
        'subtotal': widget.subtotal.toInt(),
        'shippingFee': finalShippingFee.toInt(),
        'discount': productDiscount.toInt(),
        'total': total.toInt(),
      };

      print('💰 Creating MoMo payment...');

      // Call API to create MoMo payment
      final response = await MomoPaymentService.createMomoPayment(
        token: token,
        orderData: orderData,
      );

      if (response['success'] == true) {
        // Prefer deeplink if available, otherwise use payUrl
        final payUrl = response['deeplink'] ?? response['payUrl'];
        final tempOrderId = response['tempOrderId'];

        print('✅ MoMo payment created successfully');
        print('   Pay URL/Deeplink: $payUrl');
        print('   Temp Order ID: $tempOrderId');

        setState(() {
          currentTempOrderId = tempOrderId;
        });

        // Open MoMo app
        final Uri momoUrl = Uri.parse(payUrl);
        if (await canLaunchUrl(momoUrl)) {
          print('🚀 Launching MoMo app...');
          await launchUrl(momoUrl, mode: LaunchMode.externalApplication);

          // Start polling to check payment status (backup)
          _startPaymentPolling(token, tempOrderId);
        } else {
          throw Exception('Không thể mở ứng dụng MoMo');
        }
      } else {
        throw Exception(response['message'] ?? 'Tạo thanh toán thất bại');
      }
    } catch (e) {
      print('❌ MoMo payment error: $e');
      if (mounted) {
        setState(() => isProcessing = false);
        _showErrorSnackBar('Lỗi: ${e.toString()}');
      }
    }
  }

  void _startPaymentPolling(String token, String tempOrderId) {
    int attemptCount = 0;
    const maxAttempts = 60; // Max polling 5 minutes (60 * 5s)

    print('⏱️ Starting payment polling...');

    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      attemptCount++;

      try {
        print(
            '🔍 Checking payment status... Attempt: $attemptCount/$maxAttempts');

        final statusResponse = await MomoPaymentService.checkPaymentStatus(
          token: token,
          tempOrderId: tempOrderId,
        );

        if (statusResponse['success'] == true) {
          final status = statusResponse['status'];
          final paymentStatus = statusResponse['paymentStatus'];

          print('📊 Current status: $status, Payment: $paymentStatus');

          if (status == 'confirmed' && paymentStatus == 'paid') {
            // Payment successful
            print('✅ Payment confirmed via polling!');
            timer.cancel();

            if (mounted) {
              setState(() => isProcessing = false);
              context.read<CartProvider>().clearCart();
              _showSuccessDialog();
            }
          } else if (attemptCount >= maxAttempts) {
            // Timeout - stop polling
            print('⏱️ Polling timeout reached');
            timer.cancel();

            if (mounted) {
              setState(() => isProcessing = false);
              _showWarningSnackBar(
                'Hết thời gian chờ. Vui lòng kiểm tra lại đơn hàng.',
              );
            }
          }
        }
      } catch (e) {
        print('❌ Polling error: $e');

        if (attemptCount >= maxAttempts) {
          timer.cancel();
          if (mounted) {
            setState(() => isProcessing = false);
          }
        }
      }
    });
  }

  // ==================== DIALOG HANDLERS ====================

  void _showDeliveryInfoDialog() async {
    final result = await showDialog<DeliveryInfo>(
      context: context,
      builder: (context) => DeliveryInfoDialog(
        name: deliveryName,
        phone: deliveryPhone,
        address: deliveryAddress,
      ),
    );

    if (result != null) {
      setState(() {
        deliveryName = result.name;
        deliveryPhone = result.phone;
        deliveryAddress = result.address;
      });
    }
  }

  void _showDeliveryMethodDialog() async {
    final result = await showDialog<String>(
      context: context,
      builder: (context) =>
          DeliveryMethodDialog(currentMethod: selectedDeliveryMethod),
    );
    if (result != null) {
      setState(() => selectedDeliveryMethod = result);
    }
  }

  void _showPromoCodeDialog() async {
    final result = await showDialog<String>(
      context: context,
      builder: (context) => PromoCodeDialog(currentPromoId: selectedPromoId),
    );
    setState(() {
      selectedPromoId = result;
    });
  }

  void _showPaymentMethodDialog() async {
    final result = await showDialog<String>(
      context: context,
      builder: (context) =>
          PaymentMethodDialog(currentMethod: selectedPaymentMethod),
    );
    if (result != null) {
      setState(() => selectedPaymentMethod = result);
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const SuccessDialog(),
    );
  }

  // ==================== SNACKBAR HELPERS ====================

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showWarningSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  // ==================== HELPER METHODS ====================

  List<Map<String, dynamic>> _buildProductList() {
    return orderProducts.map((item) {
      return {
        'productId': item.productId,
        'price': item.price,
        'quantity': item.quantity,
      };
    }).toList();
  }

  // ==================== BUILD UI ====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildSectionHeader('Thông tin giao hàng',
                        onTap: _showDeliveryInfoDialog),
                    _buildDeliveryInfoCard(),
                    const SizedBox(height: 20),
                    _buildSectionHeader('Phương thức giao hàng',
                        onTap: _showDeliveryMethodDialog),
                    _buildDeliveryMethodCard(),
                    const SizedBox(height: 20),
                    const Text('Sản phẩm đã chọn', style: AppTheme.heading3),
                    const SizedBox(height: 12),
                    ...orderProducts.map(
                      (item) => CartItemCard(
                        item: item,
                        onDelete: () {
                          context
                              .read<CartProvider>()
                              .removeItem(item.productId);
                        },
                        onQuantityChange: (change) {
                          context
                              .read<CartProvider>()
                              .updateQuantity(item.productId, change);
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildSectionHeader('Phương thức thanh toán',
                        onTap: _showPaymentMethodDialog),
                    _buildPaymentMethodCard(),
                    const SizedBox(height: 20),
                    _buildSectionHeader('Mã giảm giá',
                        onTap: _showPromoCodeDialog),
                    _buildPromoCodeCard(),
                    const SizedBox(height: 20),
                    const Text('Chi tiết đơn hàng', style: AppTheme.heading3),
                    const SizedBox(height: 12),
                    _buildOrderSummary(),
                  ],
                ),
              ),
              _buildBottomSummary(),
            ],
          ),

          // Loading overlay when processing
          if (isProcessing) _buildLoadingOverlay(),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: isProcessing ? null : () => Navigator.pop(context),
      ),
      title: const Text('Thanh toán', style: AppTheme.heading3),
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.more_vert),
          onPressed: () {},
        ),
      ],
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.5),
      child: Center(
        child: Card(
          margin: const EdgeInsets.all(20),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(
                  selectedPaymentMethod == 'momo'
                      ? 'Đang chờ thanh toán MoMo...'
                      : 'Đang xử lý...',
                  style: AppTheme.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (selectedPaymentMethod == 'momo') ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Vui lòng hoàn tất thanh toán trong app MoMo',
                    style: AppTheme.caption,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: () {
                      _pollingTimer?.cancel();
                      setState(() => isProcessing = false);
                    },
                    icon: const Icon(Icons.close, color: Colors.red),
                    label: const Text(
                      'Hủy và quay lại',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, {VoidCallback? onTap}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: AppTheme.heading3),
        if (onTap != null)
          TextButton(
            onPressed: onTap,
            child: const Text('Thay đổi', style: TextStyle(fontSize: 12)),
          ),
      ],
    );
  }

  Widget _buildDeliveryInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.successColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle,
                color: AppTheme.successColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(deliveryName,
                    style: AppTheme.bodyMedium
                        .copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(deliveryAddress, style: AppTheme.bodySmall, maxLines: 2),
                const SizedBox(height: 4),
                Text(deliveryPhone, style: AppTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryMethodCard() {
    final isExpress = selectedDeliveryMethod == 'express';
    final bgColor = isExpress ? Colors.red.shade50 : Colors.amber.shade50;
    final borderColor = isExpress ? Colors.red.shade200 : Colors.amber.shade200;
    final iconBgColor = isExpress ? Colors.red.shade100 : Colors.amber.shade100;
    final iconColor = isExpress ? Colors.red : Colors.amber;
    final icon = isExpress ? Icons.electric_bolt : Icons.local_shipping;
    final title = isExpress ? 'Giao hàng hỏa tốc' : 'Giao hàng tiêu chuẩn';
    final subtitle = isExpress
        ? 'Dự kiến: 10 - 15 phút • 25.000₫'
        : 'Dự kiến: 20 - 30 phút • Miễn phí giao hàng';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTheme.bodyMedium),
                const SizedBox(height: 4),
                Text(subtitle, style: AppTheme.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodCard() {
    IconData paymentIcon;
    String paymentDescription;

    switch (selectedPaymentMethod) {
      case 'cod':
        paymentIcon = Icons.money;
        paymentDescription = 'COD';
        break;
      case 'banking':
        paymentIcon = Icons.account_balance;
        paymentDescription = 'Chuyển khoản ngân hàng';
        break;
      case 'momo':
        paymentIcon = Icons.wallet;
        paymentDescription = 'Ví điện tử Momo';
        break;
      case 'wallet':
        paymentIcon = Icons.credit_card;
        paymentDescription = 'Thanh toán bằng thẻ';
        break;
      default:
        paymentIcon = Icons.money;
        paymentDescription = 'Thanh toán khi nhận hàng';
    }

    return GestureDetector(
      onTap: _showPaymentMethodDialog,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.successColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.successColor.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.successColor.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(paymentIcon, color: AppTheme.successColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(paymentMethodLabel,
                      style: AppTheme.bodyMedium
                          .copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(paymentDescription, style: AppTheme.caption),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPromoCodeCard() {
    final hasPromo = selectedPromoId != null;
    final cardColor = hasPromo ? Colors.purple.shade50 : Colors.blue.shade50;
    final borderColor =
        hasPromo ? Colors.purple.shade200 : Colors.blue.shade200;
    final iconBgColor =
        hasPromo ? Colors.purple.shade100 : Colors.blue.shade100;
    final iconColor = hasPromo ? Colors.purple : Colors.blue;

    return GestureDetector(
      onTap: _showPromoCodeDialog,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasPromo ? Icons.discount : Icons.local_offer,
                color: iconColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasPromo ? selectedPromoCode : 'Chọn mã giảm giá',
                    style: AppTheme.bodyMedium
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasPromo ? selectedPromoTitle : 'Nhấn để chọn mã ưu đãi',
                    style: AppTheme.caption,
                  ),
                ],
              ),
            ),
            if (hasPromo)
              const Icon(Icons.check_circle,
                  color: AppTheme.successColor, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderSummary() {
    bool isUsingFreeship = false;
    double freeshipDiscount = 0;

    if (selectedPromoId != null) {
      final promo = availablePromoCodes.firstWhere(
        (p) => p.id == selectedPromoId,
        orElse: () => availablePromoCodes[0],
      );

      final isFreeship = promo.code.toUpperCase().contains('FREESHIP') ||
          promo.code.toUpperCase() == 'FREESHIP';

      if (isFreeship) {
        isUsingFreeship = true;
        freeshipDiscount = baseShippingFee - finalShippingFee;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        children: [
          _buildSummaryRow(
              'Tạm tính', '${widget.subtotal.toStringAsFixed(0)}₫'),
          const SizedBox(height: 8),
          _buildSummaryRow(
            'Phí giao hàng',
            baseShippingFee == 0
                ? 'Miễn phí'
                : '${baseShippingFee.toStringAsFixed(0)}₫',
            valueColor: AppTheme.textSecondary,
          ),
          if (isUsingFreeship && freeshipDiscount > 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow(
              'Giảm phí ship',
              '-${freeshipDiscount.toStringAsFixed(0)}₫',
              valueColor: AppTheme.successColor,
            ),
          ],
          const SizedBox(height: 8),
          _buildSummaryRow(
            'Mã giảm giá',
            productDiscount > 0
                ? '-${productDiscount.toStringAsFixed(0)}₫'
                : 'Chưa áp dụng',
            valueColor: productDiscount > 0
                ? AppTheme.successColor
                : AppTheme.textSecondary,
          ),
          const Divider(height: 24),
          _buildSummaryRow('Phương thức thanh toán', paymentMethodLabel,
              valueStyle:
                  AppTheme.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value,
      {Color? valueColor, TextStyle? valueStyle}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTheme.bodyMedium),
        Text(
          value,
          style: valueStyle ?? AppTheme.bodyMedium.copyWith(color: valueColor),
        ),
      ],
    );
  }

  Widget _buildBottomSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Tổng cộng', style: AppTheme.heading3),
              Text(
                '${total.toStringAsFixed(0)}₫',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: isProcessing ? null : _handleCheckout,
              child: Text(
                isProcessing ? 'Đang xử lý...' : 'Thanh toán',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
