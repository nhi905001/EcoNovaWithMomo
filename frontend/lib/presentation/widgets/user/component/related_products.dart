import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../services/product_service.dart';
import '../../../../data/models/product_user.dart';
import '../../../screens/user/product_detail_screen.dart';

class RelatedProducts extends StatefulWidget {
  final String? currentProductId; // ID của sản phẩm hiện tại để tìm sản phẩm liên quan
  final String? searchQuery; // Từ khóa tìm kiếm (nếu đang ở trang kết quả tìm kiếm)

  const RelatedProducts({
    Key? key,
    this.currentProductId,
    this.searchQuery,
  }) : super(key: key);

  @override
  State<RelatedProducts> createState() => _RelatedProductsState();
}

class _RelatedProductsState extends State<RelatedProducts> {
  List<Product> _relatedProducts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRelatedProducts();
  }

  @override
  void didUpdateWidget(RelatedProducts oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Nếu chuyển sang sản phẩm khác hoặc search từ khóa mới, cập nhật lại danh sách
    if (oldWidget.currentProductId != widget.currentProductId ||
        oldWidget.searchQuery != widget.searchQuery) {
      _loadRelatedProducts();
    }
  }

  Future<void> _loadRelatedProducts() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      List<dynamic> rawData = [];

      if (widget.currentProductId != null) {
        // TRƯỜNG HỢP 1: Lấy sản phẩm liên quan theo ID
        rawData = await ProductService.getRelatedProducts(
          widget.currentProductId!,
          limit: 6,
        );
      } else if (widget.searchQuery != null && widget.searchQuery!.isNotEmpty) {
        // TRƯỜNG HỢP 2: Lấy sản phẩm tương tự dựa trên từ khóa tìm kiếm
        final result = await ProductService.getProducts(
          search: widget.searchQuery,
          limit: 6,
        );
        rawData = result['products'] ?? [];
      } else {
        // TRƯỜNG HỢP 3: Mặc định lấy sản phẩm nổi bật
        rawData = await ProductService.getFeaturedProducts();
      }

      if (mounted) {
        setState(() {
          // Map dữ liệu thô từ API sang List các đối tượng Product model
          _relatedProducts = rawData
              .map((json) => Product.fromJson(json as Map<String, dynamic>))
              .toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('❌ RelatedProducts Error: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox(
        height: 200,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_relatedProducts.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tiêu đề & Nút Xem tất cả
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.searchQuery != null ? 'Sản phẩm tương tự' : 'Sản phẩm liên quan',
                style: AppTheme.heading3,
              ),
              if (_relatedProducts.length >= 3)
                TextButton(
                  onPressed: () {
                    // Logic điều hướng xem tất cả nếu cần
                  },
                  child: const Text('Xem tất cả'),
                ),
            ],
          ),
        ),
        
        const SizedBox(height: 8),

        // Danh sách cuộn ngang
        SizedBox(
          height: 250, // Chiều cao cố định cho card sản phẩm
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 16, right: 4),
            itemCount: _relatedProducts.length,
            itemBuilder: (context, index) {
              return _ProductCard(product: _relatedProducts[index]);
            },
          ),
        ),
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;

  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // Điều hướng sang trang chi tiết sản phẩm mới
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailPage(productId: product.id),
          ),
        );
      },
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(right: 12, bottom: 8, top: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppTheme.borderColor),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Hình ảnh sản phẩm
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              child: Stack(
                children: [
                  Image.network(
                    product.images.isNotEmpty
                        ? product.images[0]
                        : 'https://via.placeholder.com/160x120',
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 120,
                      color: Colors.grey[200],
                      child: const Icon(Icons.image_not_supported, color: Colors.grey),
                    ),
                  ),
                  
                  // Nhãn Organic
                  if (product.isOrganic)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Organic',
                          style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),

                  // Nhãn Giảm giá
                  if (product.discount > 0)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '-${product.discount}%',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // 2. Thông tin chi tiết
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Tên sản phẩm
                    Text(
                      product.name,
                      style: AppTheme.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    // Giá và Đánh giá
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '${product.price.toStringAsFixed(0)} đ',
                              style: AppTheme.price.copyWith(fontSize: 14, color: AppTheme.primary),
                            ),
                            const SizedBox(width: 4),
                            if (product.originalPrice != null && product.originalPrice! > product.price)
                              Expanded(
                                child: Text(
                                  '${product.originalPrice!.toStringAsFixed(0)} đ',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[400],
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.star, size: 14, color: Colors.orange),
                            const SizedBox(width: 2),
                            Text(
                              product.rating.toStringAsFixed(1),
                              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}