import 'package:eco_nova_app/services/auth_service.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../services/product_service.dart';
import '../../../../services/category_service.dart';
import '../../../widgets/seller/components/form_components.dart';

class EditProductScreen extends StatefulWidget {
  final String productId;

  const EditProductScreen({
    super.key,
    required this.productId,
  });

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _skuController = TextEditingController();

  String? _selectedCategory;
  String? _selectedUnit;
  bool _isOrganic = false;
  String _status = 'active'; // Thay bool thành String để khớp backend
  bool _isLoading = false;
  bool _isLoadingData = true;

  List<String> _imageUrls = [];
  List<Map<String, dynamic>> _categories = [];

  final List<String> _units = ['kg', 'gram', 'túi', 'bó', 'trái'];

  @override
  void initState() {
    super.initState();
    _initData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _weightController.dispose();
    _skuController.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    try {
      final token = await AuthService.getToken();
      await Future.wait([
        _loadCategories(token),
        _loadProductData(),
      ]);
    } catch (_) {}
  }

  Future<void> _loadCategories(String? token) async {
    final data = await CategoryService.getAllCategories(token: token);
    if (mounted) {
      setState(() => _categories = data);
    }
  }

  Future<void> _loadProductData() async {
    setState(() => _isLoadingData = true);

    try {
      final product = await ProductService.getProductDetail(widget.productId);

      if (!mounted) return;

      setState(() {
        _nameController.text = product['name']?.toString() ?? '';
        _descriptionController.text = product['description']?.toString() ?? '';
        _priceController.text =
            (product['salePrice'] ?? product['originalPrice'] ?? 0).toString();
        _weightController.text = (product['weight'] ?? 1).toString();
        _stockController.text = (product['stock'] ?? 0).toString();
        _skuController.text = product['sku']?.toString() ?? '';

        // Load category
        final categoryId = product['category'] is Map
            ? product['category']['_id']?.toString()
            : product['category']?.toString();
        _selectedCategory = categoryId;

        // Load unit
        final unit = product['unit']?.toString();
        _selectedUnit = _units.contains(unit) ? unit : 'kg';

        // Load các trường khác
        _isOrganic = product['isOrganic'] == true;

        // === QUAN TRỌNG: Load status ===
        // Ưu tiên trường status (String), nếu không có thì fallback
        final status = product['status']?.toString().toLowerCase();
        if (status == 'active' || status == 'inactive') {
          _status = status!;
        } else {
          final isActive = product['isActive'] == true;
          _status = isActive ? 'active' : 'inactive';
        }
        // Load images
        _imageUrls = [];
        if (product['images'] is List) {
          for (var img in product['images']) {
            if (img is Map && img['url'] != null) {
              _imageUrls.add(img['url']);
            } else if (img is String) {
              _imageUrls.add(img);
            }
          }
        }

        _isLoadingData = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingData = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.errorColor,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  void _handleAddImage() {
    setState(() {
      _imageUrls.add('https://via.placeholder.com/150');
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tính năng upload ảnh đang được phát triển'),
      ),
    );
  }

  void _handleRemoveImage(int index) {
    setState(() => _imageUrls.removeAt(index));
  }

  Future<void> _handleUpdate() async {
    if (!_formKey.currentState!.validate()) return;

    if (_imageUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng thêm ít nhất 1 ảnh sản phẩm'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final token = await AuthService.getToken();
      if (token == null) throw Exception('Phiên đăng nhập hết hạn');

      final productData = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'salePrice': double.tryParse(_priceController.text) ?? 0,
        'weight': double.tryParse(_weightController.text) ?? 1,
        'unit': _selectedUnit,
        'stock': int.tryParse(_stockController.text) ?? 0,
        'category': _selectedCategory,
        'isOrganic': _isOrganic,
        'status': _status, // Gửi đúng trường status (active/inactive)
      };

      await ProductService.updateProduct(
        productId: widget.productId,
        productData: productData,
        token: token,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cập nhật sản phẩm thành công!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _handleDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa sản phẩm'),
        content: const Text('Bạn có chắc chắn muốn xóa sản phẩm này?\nHành động này không thể hoàn tác.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isLoading = true);
      try {
        final token = await AuthService.getToken();
        if (token == null) throw Exception('Phiên đăng nhập hết hạn');

        await ProductService.deleteProduct(productId: widget.productId, token: token);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đã xóa sản phẩm'),
              backgroundColor: AppTheme.successColor,
            ),
          );
          Navigator.pop(context, true);
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.toString().replaceAll('Exception: ', '')),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingData) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(title: const Text('Chỉnh sửa sản phẩm', style: AppTheme.heading3)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final bool isActive = _status == 'active';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Chỉnh sửa sản phẩm', style: AppTheme.heading3),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppTheme.errorColor),
            onPressed: _isLoading ? null : _handleDelete,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// ===== TRẠNG THÁI BÁN =====
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppTheme.successColor.withOpacity(0.1)
                            : AppTheme.errorColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isActive ? AppTheme.successColor : AppTheme.errorColor,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isActive ? Icons.check_circle : Icons.cancel,
                            color: isActive ? AppTheme.successColor : AppTheme.errorColor,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isActive ? 'Đang hoạt động' : 'Ngừng bán',
                                  style: AppTheme.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: isActive ? AppTheme.successColor : AppTheme.errorColor,
                                  ),
                                ),
                                Text(
                                  isActive
                                      ? 'Sản phẩm đang hiển thị trên shop'
                                      : 'Sản phẩm bị ẩn, khách không thể mua',
                                  style: AppTheme.caption,
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: isActive,
                            onChanged: _isLoading
                                ? null
                                : (v) => setState(() => _status = v ? 'active' : 'inactive'),
                            activeColor: AppTheme.successColor,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    /// ===== IMAGES =====
                    MultiImagePicker(
                      imageUrls: _imageUrls,
                      onAddImage: _handleAddImage,
                      onRemoveImage: _handleRemoveImage,
                    ),

                    const SectionDivider(title: 'THÔNG TIN CƠ BẢN'),

                    CustomTextField(
                      label: 'Tên sản phẩm',
                      controller: _nameController,
                      validator: (v) => v?.isEmpty ?? true ? 'Vui lòng nhập tên sản phẩm' : null,
                    ),

                    const SizedBox(height: 16),

                    CustomDropdownField<String>(
                      label: 'Danh mục',
                      value: _selectedCategory,
                      hint: 'Chọn danh mục',
                      items: _categories.map((c) {
                        return DropdownMenuItem<String>(value: c['_id'], child: Text(c['name']));
                      }).toList(),
                      onChanged: (v) => setState(() => _selectedCategory = v),
                      validator: (v) => v == null ? 'Vui lòng chọn danh mục' : null,
                    ),

                    const SizedBox(height: 16),

                    CustomTextField(
                      label: 'Mô tả sản phẩm',
                      controller: _descriptionController,
                      maxLines: 4,
                      validator: (v) => v?.isEmpty ?? true ? 'Vui lòng nhập mô tả' : null,
                    ),

                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Checkbox(
                          value: _isOrganic,
                          onChanged: _isLoading ? null : (v) => setState(() => _isOrganic = v ?? false),
                          activeColor: AppTheme.primary,
                        ),
                        Text('Sản phẩm hữu cơ', style: AppTheme.bodyMedium),
                      ],
                    ),

                    const SectionDivider(title: 'GIÁ & TỒN KHO'),

                    CustomTextField(
                      label: 'Giá bán',
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      validator: (v) => double.tryParse(v ?? '') == null ? 'Giá không hợp lệ' : null,
                    ),

                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: CustomTextField(
                            label: 'Khối lượng/Số lượng',
                            controller: _weightController,
                            keyboardType: TextInputType.number,
                            validator: (v) => v?.isEmpty ?? true ? 'Nhập khối lượng' : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 1,
                          child: CustomDropdownField<String>(
                            label: 'Đơn vị',
                            value: _selectedUnit,
                            hint: 'Chọn',
                            items: _units
                                .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                                .toList(),
                            onChanged: (v) => setState(() => _selectedUnit = v),
                            validator: (v) => v == null ? 'Chọn đơn vị' : null,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    CustomTextField(
                      label: 'Số lượng tồn kho',
                      controller: _stockController,
                      keyboardType: TextInputType.number,
                      validator: (v) => int.tryParse(v ?? '') == null ? 'Số lượng không hợp lệ' : null,
                    ),

                    const SizedBox(height: 16),

                    CustomTextField(
                      label: 'Mã SKU',
                      controller: _skuController,
                      enabled: false,
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            ActionButtonGroup(
              primaryText: 'Cập nhật',
              onPrimary: _handleUpdate,
              secondaryText: 'Hủy',
              onSecondary: () => Navigator.pop(context),
              isLoading: _isLoading,
            ),
          ],
        ),
      ),
    );
  }
}