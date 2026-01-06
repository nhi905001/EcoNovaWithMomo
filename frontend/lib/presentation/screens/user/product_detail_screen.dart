// lib/presentation/screens/user/product_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/product_user.dart';
import '../../../../services/product_service.dart';
import '../../../../services/api_service.dart';

import '../../widgets/user/component/product_detail_header.dart';
import '../../widgets/user/productdetail/product_image_carousel.dart';
import '../../widgets/user/component/product_info_card.dart';
import '../../widgets/user/productdetail/product_rating_section.dart';
import '../../widgets/user/productdetail/product_description.dart';
import '../../widgets/user/productdetail/seller_info_card.dart';
import '../../widgets/user/component/review_list.dart';
import '../../widgets/user/component/related_products.dart';
import '../../widgets/user/component/product_bottom_bar.dart';
import '../../widgets/user/chat/chatdetail.dart';
import '../../../providers/cart_provider.dart';
import '../../../data/models/cart_item.dart';

class ProductDetailPage extends StatefulWidget {
  final String productId;
  final String? heroTag;

  const ProductDetailPage({
    Key? key,
    required this.productId,
    this.heroTag,
  }) : super(key: key);

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  Product? _product;
  bool _isLoading = true;
  int quantity = 1;
  bool isFavorite = false;

  @override
  void initState() {
    super.initState();
    _loadProductDetail();
  }

  // Logic thêm vào giỏ hàng của bạn
  void _addToCart() {
    if (_product == null) return;
    
    final cart = context.read<CartProvider>();
    final product = _product!;

    cart.addToCart(
      CartItem(
        productId: product.id,
        name: product.name,
        image: product.images.isNotEmpty ? product.images.first : '',
        price: product.price.toDouble(),
        quantity: quantity,
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã thêm vào giỏ hàng'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  Future<void> _loadProductDetail() async {
    try {
      final result = await ProductService.getProductDetail(widget.productId);
      setState(() {
        _product = Product.fromJson(result);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ Load product detail error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lỗi tải chi tiết sản phẩm'),
            backgroundColor: Colors.red,
          ),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  void _incrementQuantity() => setState(() => quantity++);
  void _decrementQuantity() {
    if (quantity > 1) setState(() => quantity--);
  }

  void _toggleFavorite() {
    setState(() => isFavorite = !isFavorite);
  }

  // ================= CHAT WITH SELLER (FIX CHUẨN) =================
  Future<void> _openChatWithSeller() async {
    try {
      final seller = _product!.seller;

      final String sellerId = seller.id;
      if (sellerId == null) {
        throw Exception('Seller ID is null');
      }

      debugPrint('🟢 OPEN CHAT WITH SELLER ID: $sellerId');

      final res =
      await ApiService().getOrCreateConversation(sellerId);

      debugPrint('🟢 CREATE/GET CONVERSATION RES: $res');

      final String conversationId = res['conversation']['_id'];

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatDetailScreen(
            shopName: seller.shopName ?? seller.username,
            shopImage: seller.avatar ?? '',
            conversationId: conversationId,
          ),
        ),
      );
    } catch (e) {
      debugPrint('❌ Open chat error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể mở chat với cửa hàng')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _product == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final product = _product!;
    final heroTag = widget.heroTag ?? product.id;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProductDetailHeader(
                  isFavorite: isFavorite,
                  onFavoriteToggle: _toggleFavorite,
                ),

                ProductImageCarousel(
                  heroTag: heroTag,
                  images: product.images,
                ),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ProductInfoCard(
                        title: product.name,
                        price: product.formattedPrice,
                        discount: product.discountText,
                        badges: product.displayBadges,
                      ),

                      const SizedBox(height: 16),
                      ProductRatingSection(
                        rating: product.rating.toStringAsFixed(1),
                        reviewCount: '${product.reviewCount}',
                        soldCount: '${product.soldCount}',
                      ),

                      const SizedBox(height: 16),
                      ProductDescription(
                        detailedDescription: product.detailedDescription,
                        origin: product.origin,
                        storageInstructions: product.storageInstructions,
                        shelfLife: product.shelfLife,
                        nutritionInfo: product.nutritionInfo,
                      ),

                      const SizedBox(height: 16),
                      SellerInfoCard(
                        seller: product.seller,
                        shopName:
                        product.seller.shopName ?? product.seller.username,
                      ),

                      const SizedBox(height: 16),
                      const ReviewList(),

                      const SizedBox(height: 16),
                      RelatedProducts(currentProductId: product.id),

                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ============== BOTTOM BAR ==============
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: ProductBottomBar(
              quantity: quantity,
              priceText: product.formattedPrice,
              onIncrement: _incrementQuantity,
              onDecrement: _decrementQuantity,
              onChat: _openChatWithSeller,
              onAddToCart: _addToCart,
            ),
          ),
        ],
      ),
    );
  }
}
