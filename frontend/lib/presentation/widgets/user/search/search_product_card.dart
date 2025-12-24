import 'package:eco_nova_app/presentation/widgets/user/component/build_product_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../screens/user/product_detail_screen.dart';
import '../../../../data/models/product_user.dart'; // Import Product model

class SearchProductGrid extends StatelessWidget {
  const SearchProductGrid({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Mock data using Product model (replace with real data from search service later)
    final products = List.generate(4, (index) {
      return Product(
        id: 'mock_${index}',
        name: 'Cà chua bi organic',
        description: 'Mô tả ngắn',
        detailedDescription: 'Chi tiết sản phẩm cà chua bi organic tươi ngon.',
        category: Category(id: '1', name: 'Rau củ'),
        seller: Seller(id: '1', username: 'Organic Farm', email: 'organic@farm.com'),
        price: 45000 + (index * 10000), // Vary price
        originalPrice: index % 2 == 0 ? 65000.0 : null,
        discount: index % 2 == 0 ? 18 : 0,
        stock: 100,
        weight: 1.0,
        unit: 'kg',
        isOrganic: true,
        isFeatured: true,
        badges: ['VietGAP'],
        images: ['https://via.placeholder.com/300x300.png?text=Cà+Chua+Bi'], // Use real Cloudinary URLs in production
        rating: 4.9,
        reviewCount: 128,
        soldCount: 50,
        status: 'active',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    });

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.65,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: products.length,
        itemBuilder: (context, index) {
          final product = products[index];
          return SearchProductCard(product: product);
        },
      ),
    );
  }
}

class SearchProductCard extends StatelessWidget {
  final Product product;

  const SearchProductCard({
    Key? key,
    required this.product,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final heroTag = product.id; // Use product.id for unique hero tag
    final imageUrl = product.images.isNotEmpty ? product.images.first : '';
    final distance = '1.8 km'; // Mock distance; integrate real location service if needed

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailPage(
              productId: product.id,
              heroTag: heroTag,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 255, 255, 255),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Hero(
                  tag: heroTag,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                    child: buildProductImage(
                      imageUrl: imageUrl,
                      height: 115,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                if (product.displayBadges.isNotEmpty)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        product.displayBadges.first,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                const Positioned(
                  top: 8,
                  right: 8,
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.favorite_border, size: 18, color: Colors.grey),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: AppTheme.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Row(
                    children: [
                      const Icon(Icons.star, size: 14, color: Colors.amber),
                      const SizedBox(width: 4),
                      Text(
                        product.rating.toStringAsFixed(1),
                        style: AppTheme.bodySmall,
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.location_on, size: 14, color: Colors.grey),
                      const SizedBox(width: 2),
                      Text(distance, style: AppTheme.bodySmall),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '${product.formattedPrice}/${product.unit}',
                        style: AppTheme.price.copyWith(fontSize: 12),
                      ),
                      if (product.discountText != null) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            product.discountText!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  // if (product.originalPrice != null)
                  //   Text(
                  //     '${product.originalPrice!.toStringAsFixed(0)}đ/${product.unit}',
                  //     style: AppTheme.bodySmall.copyWith(
                  //       decoration: TextDecoration.lineThrough,
                  //       color: AppTheme.textLight,
                  //       fontSize: 10,
                  //     ),
                  //   ),
                  const SizedBox(height: 5),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        // TODO: Handle "Mua Ngay" action (e.g., add to cart)
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      child: const Text(
                        'Mua Ngay',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}