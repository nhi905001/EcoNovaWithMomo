import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../services/product_service.dart';
import '../../../services/auth_service.dart';
import '../../widgets/seller/home/section_header.dart';
import '../../widgets/seller/products/product_card.dart';
import '../../widgets/seller/products/search_filter_bar.dart';
import 'products/add_product_screen.dart';
import 'products/edit_product_screen.dart';
import 'dart:async';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({Key? key}) : super(key: key);

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String? _selectedCategory;
  
  List<Map<String, dynamic>> _products = [];
  bool _isLoading = false;
  bool _hasError = false;
  String _errorMessage = '';
  
  int _currentPage = 1;
  int _totalPages = 1;
  int _totalProducts = 0;
  
  Timer? _debounce;

  final List<Map<String, String>> _categories = [
    {'id': 'fruit', 'name': 'Trái cây'},
    {'id': 'vegetable', 'name': 'Rau xanh'},
    {'id': 'grain', 'name': 'Ngũ cốc'},
    {'id': 'herb', 'name': 'Rau gia vị'},
    {'id': 'mushroom', 'name': 'Nấm'},
  ];

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        _currentPage = 1;
        _loadProducts();
      }
    });
  }

  Future<void> _loadProducts({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _hasError = false;
      });
    }

    try {
      final token = await AuthService.getToken();
      if (token == null) {
        throw Exception('Phiên đăng nhập hết hạn. Vui lòng đăng nhập lại.');
      }
      
      final result = await ProductService.getSellerProducts(
        token: token,
        page: _currentPage,
        limit: 20,
        search: _searchController.text.isNotEmpty ? _searchController.text : null,
        category: _selectedCategory,
      );

      if (mounted) {
        // Parse products safely
        final productsData = result['products'];
        List<Map<String, dynamic>> parsedProducts = [];
        
        if (productsData is List) {
          for (var item in productsData) {
            if (item is Map<String, dynamic>) {
              parsedProducts.add(item);
            }
          }
        }

        setState(() {
          _products = parsedProducts;
          _totalPages = result['totalPages'] ?? 1;
          _totalProducts = result['totalProducts'] ?? 0;
          _isLoading = false;
          _hasError = false;
        });
      }
    } catch (e) {
      print('Load products error: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMessage = e.toString().replaceAll('Exception: ', '');
        });
      }
    }
  }

  void _showFilterDialog() {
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
            const Text('Lọc theo danh mục', style: AppTheme.heading2),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildFilterChip('Tất cả', null),
                ..._categories.map((cat) => _buildFilterChip(cat['name']!, cat['id'])),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String? value) {
    final isSelected = _selectedCategory == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedCategory = selected ? value : null;
          _currentPage = 1;
        });
        Navigator.pop(context);
        _loadProducts();
      },
      backgroundColor: AppTheme.cardBackground,
      selectedColor: AppTheme.primary.withOpacity(0.1),
      labelStyle: AppTheme.bodyMedium.copyWith(
        color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
      side: BorderSide(
        color: isSelected ? AppTheme.primary : AppTheme.borderColor,
      ),
    );
  }

  void _editProduct(String productId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditProductScreen(productId: productId),
      ),
    ).then((result) {
      if (result == true) {
        _loadProducts(showLoading: false);
      }
    });
  }

 void _deleteProduct(String productId, String productName) {
  showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(  // Dùng dialogContext riêng để an toàn
      title: const Text('Xóa sản phẩm'),
      content: Text('Bạn có chắc chắn muốn xóa "$productName"?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Hủy'),
        ),
        TextButton(
          onPressed: () async {
            Navigator.pop(dialogContext); // Đóng dialog xác nhận

            // Mở loading dialog
            BuildContext? loadingContext;
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (ctx) {
                loadingContext = ctx;
                return const Center(
                  child: Card(
                    elevation: 8,
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Đang xóa sản phẩm...'),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );

            try {
              final token = await AuthService.getToken();
              if (token == null) {
                throw Exception('Phiên đăng nhập hết hạn');
              }

              await ProductService.deleteProduct(
                productId: productId,
                token: token,
              );

              // === CHỈ THỰC HIỆN NẾU WIDGET VẪN CÒN SỐNG ===
              if (!mounted) return;

              // Đóng loading
              if (loadingContext != null) {
                Navigator.pop(loadingContext!);
              }

              // Thông báo thành công
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Đã xóa sản phẩm thành công!'),
                  backgroundColor: AppTheme.successColor,
                ),
              );

              // Reload danh sách
              _loadProducts(showLoading: false);
            } catch (e) {
              // === KIỂM TRA MOUNTED TRƯỚC KHI DÙNG CONTEXT ===
              if (!mounted) return;

              // Đóng loading dù lỗi
              if (loadingContext != null) {
                Navigator.pop(loadingContext!);
              }

              // Thông báo lỗi
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(e.toString().replaceAll('Exception: ', '')),
                  backgroundColor: AppTheme.errorColor,
                ),
              );
            }
          },
          child: const Text('Xóa', style: TextStyle(color: Colors.red)),
        ),
      ],
    ),
  );
}

  String _getStockStatus(int stock) {
    if (stock == 0) return 'Hết hàng';
    if (stock <= 10) return 'Sắp hết';
    return 'Còn hàng';
  }

  Color _getStockStatusColor(int stock) {
    if (stock == 0) return AppTheme.errorColor;
    if (stock <= 10) return AppTheme.warningColor;
    return AppTheme.successColor;
  }

  String _formatPrice(dynamic price) {
    if (price == null) return '0đ';
    
    double priceNum;
    if (price is int) {
      priceNum = price.toDouble();
    } else if (price is double) {
      priceNum = price;
    } else if (price is String) {
      priceNum = double.tryParse(price) ?? 0;
    } else {
      priceNum = 0;
    }
    
    // Format with thousands separator
    final formatted = priceNum.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), 
      (Match m) => '${m[1]}.'
    );
    
    return '${formatted}đ';
  }

  String _getImageUrl(dynamic images) {
    const placeholder = 'https://via.placeholder.com/150';
    
    if (images == null) return placeholder;
    
    if (images is List && images.isNotEmpty) {
      final firstImage = images[0];
      
      if (firstImage is Map<String, dynamic>) {
        return firstImage['url']?.toString() ?? placeholder;
      } else if (firstImage is String) {
        return firstImage;
      }
    }
    
    return placeholder;
  }

  int _getStock(dynamic stock) {
    if (stock == null) return 0;
    if (stock is int) return stock;
    if (stock is double) return stock.toInt();
    if (stock is String) return int.tryParse(stock) ?? 0;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cardBackground,
      appBar: AppBar(
        title: const Text('Sản phẩm', style: AppTheme.heading2),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AddProductScreen(),
                ),
              ).then((result) {
                if (result == true) {
                  _loadProducts(showLoading: false);
                }
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SearchFilterBar(
              searchController: _searchController,
              onFilterTap: _showFilterDialog,
              selectedCategory: _selectedCategory,
            ),
          ),
          Expanded(
            child: _buildProductList(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddProductScreen(),
            ),
          ).then((result) {
            if (result == true) {
              _loadProducts(showLoading: false);
            }
          });
        },
        icon: const Icon(Icons.add),
        label: const Text('Thêm sản phẩm'),
      ),
    );
  }

  Widget _buildProductList() {
    if (_isLoading && _products.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: AppTheme.errorColor),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _errorMessage,
                style: AppTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadProducts,
              child: const Text('Thử lại'),
            ),
          ],
        ),
      );
    }

    if (_products.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Chưa có sản phẩm nào',
              style: AppTheme.bodyLarge.copyWith(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 8),
            Text(
              'Nhấn nút + để thêm sản phẩm mới',
              style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadProducts(showLoading: false),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _products.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              children: [
                SectionHeader(
                  title: 'Tất cả sản phẩm',
                  actionText: '$_totalProducts sản phẩm',
                  onActionTap: null,
                ),
                const SizedBox(height: 16),
              ],
            );
          }
          
          final product = _products[index - 1];
          
          // Safely extract data
          final productId = product['_id']?.toString() ?? product['id']?.toString() ?? '';
          final name = product['name']?.toString() ?? 'N/A';
          final weight = product['weight'];
          final unit = product['unit']?.toString() ?? '';
          final price = product['salePrice'] ?? product['originalPrice'] ?? product['price'] ?? 0;
          final stock = _getStock(product['stock']);
          final imageUrl = _getImageUrl(product['images']);
          
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: ProductCard(
              imageUrl: imageUrl,
              name: name,
              weight: '$weight$unit',
              price: _formatPrice(price),
              stock: stock,
              status: _getStockStatus(stock),
              statusColor: _getStockStatusColor(stock),
              onEdit: () => _editProduct(productId),
              onDelete: () => _deleteProduct(productId, name),
            ),
          );
        },
      ),
    );
  }
}