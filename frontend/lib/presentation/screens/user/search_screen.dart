// lib/presentation/screens/user/search/search_page.dart
import 'dart:async'; // Quan trọng: Dùng cho Debounce
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../services/product_service.dart';
import '../../../data/models/product_user.dart';
import '../../widgets/user/component/ai_button.dart';
import '../../widgets/user/component/related_products.dart';
import '../../widgets/user/search/search_header.dart';
import '../../widgets/user/search/search_result_info.dart';
import '../../widgets/user/search/search_filter_chips_horizontal.dart';
import '../../widgets/user/search/search_sort_tabs.dart';
import '../../widgets/user/search/search_product_grid.dart';
import '../../widgets/user/search/add_product_button.dart';
import '../../widgets/user/search/quick_search_tags.dart';

class SearchPage extends StatefulWidget {
  final String searchQuery;

  const SearchPage({Key? key, this.searchQuery = ''}) : super(key: key);

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce; // Timer để xử lý không gọi API liên tục khi đang gõ

  List<Product> _products = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  bool _hasMore = true;

  // Filters
  String _sortBy = '-createdAt';
  String? _selectedCategory;
  double? _minPrice;
  double? _maxPrice;
  bool? _isOrganic;
  Set<String> _selectedBadges = {};

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.searchQuery;
    _loadProducts(isRefresh: true); // Load lần đầu
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel(); // Hủy timer khi đóng trang
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // Xử lý cuộn trang để tải thêm (Infinite Scroll)
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      if (!_isLoadingMore && _hasMore && !_isLoading) {
        _loadMoreProducts();
      }
    }
  }

  Future<void> _loadProducts({bool isRefresh = false}) async {
    if (!mounted) return;

    if (isRefresh) {
      setState(() {
        _isLoading = true;
        _currentPage = 1;
        _hasMore = true;
      });
    }

    try {
      final result = await ProductService.getProducts(
        page: _currentPage,
        limit: 20,
        // Sử dụng giá trị từ controller
        search: _searchController.text.trim().isNotEmpty ? _searchController.text.trim() : null,
        category: _selectedCategory,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        isOrganic: _isOrganic,
        badges: _selectedBadges.isNotEmpty ? _selectedBadges.join(',') : null,
        sort: _sortBy,
      );

      final List<dynamic> productsJson = result['products'] ?? [];
      final List<Product> newProducts = productsJson
          .map((json) => Product.fromJson(json as Map<String, dynamic>))
          .toList();

      if (mounted) {
        setState(() {
          if (isRefresh) {
            _products = newProducts;
          } else {
            _products.addAll(newProducts);
          }
          // Nếu số lượng lấy về ít hơn limit thì nghĩa là hết dữ liệu
          _hasMore = newProducts.length >= 20;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('❌ Load products error: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể tải sản phẩm: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _loadMoreProducts() async {
    setState(() => _isLoadingMore = true);
    _currentPage++;
    await _loadProducts(isRefresh: false);
    if (mounted) setState(() => _isLoadingMore = false);
  }

  // CẢI TIẾN: Hàm xử lý tìm kiếm có Debounce
  void _handleSearch(String query) {
    // Hủy timer cũ nếu người dùng vẫn đang gõ
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    // Đợi người dùng ngừng gõ 500ms mới bắt đầu search
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _searchController.text = query; // Cập nhật từ khóa vào controller
        });
        _loadProducts(isRefresh: true);
      }
    });
  }

  void _handleSortChanged(String sortBy) {
    setState(() => _sortBy = sortBy);
    _loadProducts(isRefresh: true);
  }

  void _clearFilters() {
    setState(() {
      _minPrice = null;
      _maxPrice = null;
      _isOrganic = null;
      _selectedBadges.clear();
      _selectedCategory = null;
    });
    _loadProducts(isRefresh: true);
  }

  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _FilterBottomSheet(
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        isOrganic: _isOrganic,
        selectedBadges: _selectedBadges,
        onApply: (minPrice, maxPrice, isOrganic, badges) {
          setState(() {
            _minPrice = minPrice;
            _maxPrice = maxPrice;
            _isOrganic = isOrganic;
            _selectedBadges = badges;
          });
          _loadProducts(isRefresh: true);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Tạo danh sách chip lọc đang hoạt động
    Map<String, VoidCallback> activeFilters = {};
    if (_isOrganic == true) {
      activeFilters['Organic'] = () {
        setState(() => _isOrganic = null);
        _loadProducts(isRefresh: true);
      };
    }
    for (String badge in _selectedBadges) {
      activeFilters[badge] = () {
        setState(() => _selectedBadges.remove(badge));
        _loadProducts(isRefresh: true);
      };
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header chứa thanh search
            SearchHeader(
              initialQuery: _searchController.text,
              onSearch: _handleSearch,
              onFilter: _showFilterDialog,
            ),
            
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _loadProducts(isRefresh: true),
                child: _isLoading 
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Thông tin kết quả (Tìm thấy X sản phẩm cho "...")
                          SearchResultInfo(
                            query: _searchController.text,
                            count: _products.length,
                          ),
                          
                          const SizedBox(height: 12),
                          
                          // Các chip lọc đang chọn
                          if (activeFilters.isNotEmpty)
                            SearchFilterChipsHorizontal(
                              activeFilters: activeFilters,
                              onClear: _clearFilters,
                            ),
                          
                          const SizedBox(height: 16),
                          
                          // Tabs sắp xếp (Mới nhất, Giá tăng dần...)
                          SearchSortTabs(
                            currentSort: _sortBy,
                            onSortChanged: _handleSortChanged,
                          ),
                          
                          const SizedBox(height: 16),
                          
                          // Lưới hiển thị sản phẩm
                          SearchProductGrid(
                            products: _products,
                            isLoadingMore: _isLoadingMore,
                          ),
                          
                          const SizedBox(height: 16),
                          const AddProductButton(),
                          const SizedBox(height: 24),
                          
                          // Sản phẩm liên quan (Sẽ tự update khi search thay đổi)
                          RelatedProducts(searchQuery: _searchController.text),
                          
                          const SizedBox(height: 24),
                          const QuickSearchTags(),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: const AI_Button(),
    );
  }
}

// --- Filter Bottom Sheet giữ nguyên logic của bạn nhưng tối ưu hiển thị ---
class _FilterBottomSheet extends StatefulWidget {
  final double? minPrice;
  final double? maxPrice;
  final bool? isOrganic;
  final Set<String> selectedBadges;
  final Function(double?, double?, bool?, Set<String>) onApply;

  const _FilterBottomSheet({
    required this.minPrice,
    required this.maxPrice,
    required this.isOrganic,
    required this.selectedBadges,
    required this.onApply,
  });

  @override
  State<_FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<_FilterBottomSheet> {
  late TextEditingController _minPriceController;
  late TextEditingController _maxPriceController;
  late bool? _isOrganic;
  late Set<String> _selectedBadges;

  final List<String> _availableBadges = ['VietGAP', 'Organic', 'Fresh', 'Premium'];

  @override
  void initState() {
    super.initState();
    _minPriceController = TextEditingController(text: widget.minPrice?.toStringAsFixed(0) ?? '');
    _maxPriceController = TextEditingController(text: widget.maxPrice?.toStringAsFixed(0) ?? '');
    _isOrganic = widget.isOrganic;
    _selectedBadges = Set.from(widget.selectedBadges);
  }

  @override
  void dispose() {
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Bộ lọc nâng cao', style: AppTheme.heading3),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const Divider(),
            const SizedBox(height: 16),
            Text('Khoảng giá (đ)', style: AppTheme.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minPriceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: 'Từ', border: OutlineInputBorder()),
                  ),
                ),
                const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('-')),
                Expanded(
                  child: TextField(
                    controller: _maxPriceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: 'Đến', border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SwitchListTile(
              title: const Text('Sản phẩm Organic'),
              value: _isOrganic ?? false,
              activeColor: AppTheme.primary,
              onChanged: (val) => setState(() => _isOrganic = val),
            ),
            const SizedBox(height: 16),
            Text('Nhãn hiệu', style: AppTheme.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: _availableBadges.map((badge) {
                final isSelected = _selectedBadges.contains(badge);
                return FilterChip(
                  label: Text(badge),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() => selected ? _selectedBadges.add(badge) : _selectedBadges.remove(badge));
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () {
                  widget.onApply(
                    double.tryParse(_minPriceController.text),
                    double.tryParse(_maxPriceController.text),
                    _isOrganic,
                    _selectedBadges,
                  );
                  Navigator.pop(context);
                },
                child: const Text('Áp dụng bộ lọc', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}