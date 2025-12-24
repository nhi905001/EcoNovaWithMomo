import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../../core/theme/app_theme.dart';
import '../../../services/profile_service.dart';

class SellerProfileScreen extends StatefulWidget {
  const SellerProfileScreen({super.key});

  @override
  State<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends State<SellerProfileScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // --- Controllers ---
  final TextEditingController _shopNameController = TextEditingController();
  final TextEditingController _shopDescriptionController = TextEditingController();
  final TextEditingController _shopAddressController = TextEditingController();
  final TextEditingController _shopPhoneController = TextEditingController();
  final TextEditingController _shopEmailController = TextEditingController();

  final TextEditingController _taxCodeController = TextEditingController();
  final TextEditingController _businessLicenseController = TextEditingController();

  final TextEditingController _bankNameController = TextEditingController(); // Added missing
  final TextEditingController _bankAccountController = TextEditingController();
  final TextEditingController _bankOwnerController = TextEditingController();

  // --- State Variables ---
  String? _shopImageUrl;
  String? _qrCodeUrl;
  bool _isLoading = false;
  bool _isLoadingData = true;
  bool _isLoadingBanks = false;
  String? _token;

  bool _shopInfoExists = false;
  bool _ownerInfoExists = false;
  bool _bankInfoExists = false;

  String _username = '';
  String _userEmail = '';
  String _userPhone = '';

  // Stats
  String _joinDate = '';
  int _totalProducts = 0;
  int _totalOrders = 0;
  double _rating = 0.0;
  int _reviewCount = 0;

  List<Map<String, dynamic>> _documents = [];
  List<Map<String, dynamic>> _bankList = [];
  Map<String, dynamic>? _selectedBank;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() => setState(() {})); // Update UI on tab change
    _initData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _shopNameController.dispose();
    _shopDescriptionController.dispose();
    _shopAddressController.dispose();
    _shopPhoneController.dispose();
    _shopEmailController.dispose();
    _taxCodeController.dispose();
    _businessLicenseController.dispose();
    _bankNameController.dispose();
    _bankAccountController.dispose();
    _bankOwnerController.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    await _fetchBankList();
    await _loadProfile();
  }

  // --- API / Logic Methods ---

  Future<void> _fetchBankList() async {
    try {
      setState(() => _isLoadingBanks = true);
      final response = await http.get(Uri.parse('https://api.vietqr.io/v2/banks'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['code'] == '00') {
          setState(() => _bankList = List<Map<String, dynamic>>.from(data['data']));
        }
      }
    } catch (e) {
      debugPrint('Bank list error: $e');
    } finally {
      if (mounted) setState(() => _isLoadingBanks = false);
    }
  }

  Future<void> _loadProfile() async {
    try {
      setState(() => _isLoadingData = true);
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString('token');
      _username = prefs.getString('username') ?? '';
      _userEmail = prefs.getString('email') ?? '';
      _userPhone = prefs.getString('phone') ?? '';

      if (_token == null) return;

      final response = await ProfileService.getSellerProfile(token: _token!);

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];

        // Shop Info
        final shop = data['shopInfo'];
        if (shop != null) {
          _shopInfoExists = true;
          _shopNameController.text = shop['name'] ?? '';
          _shopDescriptionController.text = shop['description'] ?? '';
          _shopAddressController.text = shop['address'] ?? '';
          _shopPhoneController.text = shop['phone'] ?? _userPhone;
          _shopEmailController.text = shop['email'] ?? _userEmail;
          _shopImageUrl = shop['imageUrl'];
        }

        // Owner Info
        final owner = data['ownerInfo'];
        if (owner != null) {
          _ownerInfoExists = true;
          _taxCodeController.text = owner['taxCode'] ?? '';
          _businessLicenseController.text = owner['businessLicense'] ?? '';
          _documents = List<Map<String, dynamic>>.from(owner['documents'] ?? []);
        }

        // Bank Info
        final bank = data['bankInfo'];
        if (bank != null) {
          _bankInfoExists = true;
          _bankNameController.text = bank['bankName'] ?? '';
          _bankAccountController.text = bank['accountNumber'] ?? '';
          _bankOwnerController.text = bank['accountOwner'] ?? _username;
          _qrCodeUrl = bank['qrCodeUrl'];

          if (_bankList.isNotEmpty) {
            try {
              _selectedBank = _bankList.firstWhere((b) => b['shortName'] == bank['bankName']);
            } catch (_) {}
          }
        }

        // Stats
        final stats = data['statistics'] ?? {};
        _joinDate = stats['joinDate'] ?? '';
        _totalProducts = stats['totalProducts'] ?? 0;
        _totalOrders = stats['totalOrders'] ?? 0;
        _rating = (stats['rating'] ?? 0.0).toDouble();
        _reviewCount = stats['totalReviews'] ?? 0;
      }
    } catch (e) {
      debugPrint('Load profile error: $e');
    } finally {
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  void _updateQRPreview() {
    if (_selectedBank != null && _bankAccountController.text.isNotEmpty) {
      setState(() {
        _qrCodeUrl = "https://img.vietqr.io/image/${_selectedBank!['bin']}-${_bankAccountController.text}-compact.png";
      });
    }
  }

  // --- Save Handlers ---

  Future<void> _handleSaveShopInfo() async {
    setState(() => _isLoading = true);
    try {
      final data = {
        'name': _shopNameController.text.trim(),
        'description': _shopDescriptionController.text.trim(),
        'address': _shopAddressController.text.trim(),
        'phone': _shopPhoneController.text.trim(),
        'email': _shopEmailController.text.trim(),
      };
      if (_shopInfoExists) {
        await ProfileService.updateShopInfo(shopInfo: data, token: _token!);
      } else {
        await ProfileService.createShopInfo(shopInfo: data, token: _token!);
      }
      _showSnackbar('Cập nhật cửa hàng thành công!', Colors.green);
      _loadProfile();
    } catch (e) {
      _showSnackbar('Lỗi: $e', Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSaveOwnerInfo() async {
    setState(() => _isLoading = true);
    try {
      final data = {
        'taxCode': _taxCodeController.text.trim(),
        'businessLicense': _businessLicenseController.text.trim(),
      };
      if (_ownerInfoExists) {
        await ProfileService.updateOwnerInfo(ownerInfo: data, token: _token!);
      } else {
        await ProfileService.createOwnerInfo(ownerInfo: data, token: _token!);
      }
      _showSnackbar('Cập nhật doanh nghiệp thành công!', Colors.green);
      _loadProfile();
    } catch (e) {
      _showSnackbar('Lỗi: $e', Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSaveBankInfo() async {
    setState(() => _isLoading = true);
    try {
      final data = {
        'bankName': _selectedBank?['shortName'] ?? _bankNameController.text,
        'accountNumber': _bankAccountController.text.trim(),
        'accountOwner': _bankOwnerController.text.trim(),
      };
      if (_bankInfoExists) {
        await ProfileService.updateBankInfo(bankInfo: data, token: _token!);
      } else {
        await ProfileService.createBankInfo(bankInfo: data, token: _token!);
      }
      await ProfileService.generateQRCode(token: _token!);
      _showSnackbar('Cập nhật ngân hàng thành công!', Colors.green);
      _loadProfile();
    } catch (e) {
      _showSnackbar('Lỗi: $e', Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Placeholder for Image Upload
  Future<void> _uploadShopImage() async {
    // Implement your image picker and upload service here
    _showSnackbar("Tính năng đang phát triển", Colors.blue);
  }

  Future<void> _uploadDocument(String type) async {
    try {
      final result = await FilePicker.platform.pickFiles();
      if (result == null) return;
      setState(() => _isLoading = true);
      final res = await ProfileService.uploadDocument(
        documentPath: result.files.single.path!,
        documentType: type,
        token: _token!,
      );
      if (res['success']) {
        setState(() => _documents.add(res['data']));
        _showSnackbar('Tải lên thành công', Colors.green);
      }
    } catch (e) {
      _showSnackbar('Lỗi upload: $e', Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSnackbar(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  // --- UI Building ---

  @override
  Widget build(BuildContext context) {
    if (_isLoadingData) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông tin Người bán'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primary,
          indicatorColor: AppTheme.primary,
          tabs: const [Tab(text: 'Cửa hàng'), Tab(text: 'Pháp lý'), Tab(text: 'Thanh toán')],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildShopTab(), _buildOwnerTab(), _buildBankTab()],
      ),
      bottomNavigationBar: _buildBottomAction(),
    );
  }

  Widget _buildBottomAction() {
    String label = "Lưu thông tin";
    VoidCallback action = () {};

    switch (_tabController.index) {
      case 0:
        label = _shopInfoExists ? "Cập nhật Cửa hàng" : "Lưu Cửa hàng";
        action = _handleSaveShopInfo;
        break;
      case 1:
        label = _ownerInfoExists ? "Cập nhật Pháp lý" : "Lưu Pháp lý";
        action = _handleSaveOwnerInfo;
        break;
      case 2:
        label = "Cập nhật & Tạo QR";
        action = _handleSaveBankInfo;
        break;
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ElevatedButton(
          onPressed: _isLoading ? null : action,
          style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary, minimumSize: const Size.fromHeight(50)),
          child: _isLoading 
            ? const CircularProgressIndicator(color: Colors.white) 
            : Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  Widget _buildShopTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildAvatarPicker(),
          const SizedBox(height: 20),
          _buildField(_shopNameController, 'Tên cửa hàng', Icons.store),
          _buildField(_shopDescriptionController, 'Mô tả shop', Icons.description, maxLines: 3),
          _buildField(_shopAddressController, 'Địa chỉ lấy hàng', Icons.location_on),
          _buildField(_shopPhoneController, 'Hotline shop', Icons.phone, type: TextInputType.phone),
          const SizedBox(height: 20),
          _buildStatsCard(),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildOwnerTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildField(TextEditingController(text: _username), 'Chủ sở hữu', Icons.person, enabled: false),
          _buildField(_taxCodeController, 'Mã số thuế', Icons.badge),
          _buildField(_businessLicenseController, 'Giấy phép kinh doanh', Icons.card_membership),
          const Divider(height: 40),
          const Text("Tài liệu xác minh", style: TextStyle(fontWeight: FontWeight.bold)),
          ..._documents.map((doc) => ListTile(
                leading: const Icon(Icons.file_present, color: Colors.red),
                title: Text(doc['name'] ?? 'Tài liệu'),
                trailing: IconButton(icon: const Icon(Icons.delete), onPressed: () {}),
              )),
          TextButton.icon(
            onPressed: () => _uploadDocument('business_license'),
            icon: const Icon(Icons.add_a_photo),
            label: const Text("Tải lên tài liệu mới"),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildBankTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildBankDropdown(),
          const SizedBox(height: 15),
          _buildField(_bankAccountController, 'Số tài khoản', Icons.numbers,
              type: TextInputType.number, onChanged: (_) => _updateQRPreview()),
          _buildField(_bankOwnerController, 'Tên chủ tài khoản (viết hoa)', Icons.account_box),
          const SizedBox(height: 20),
          const Text("Mã QR nhận tiền của bạn", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _buildQRPreview(),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  // --- UI Helpers ---

  Widget _buildAvatarPicker() {
    return Center(
      child: Stack(
        children: [
          CircleAvatar(
            radius: 55,
            backgroundImage: _shopImageUrl != null ? NetworkImage(_shopImageUrl!) : null,
            child: _shopImageUrl == null ? const Icon(Icons.add_business, size: 40) : null,
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: CircleAvatar(
              backgroundColor: AppTheme.primary,
              radius: 18,
              child: IconButton(
                icon: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                onPressed: _uploadShopImage,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon,
      {bool enabled = true, int maxLines = 1, TextInputType type = TextInputType.text, Function(String)? onChanged}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextField(
        controller: ctrl,
        enabled: enabled,
        maxLines: maxLines,
        keyboardType: type,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
          filled: !enabled,
          fillColor: enabled ? null : Colors.grey.shade100,
        ),
      ),
    );
  }

  Widget _buildBankDropdown() {
    return DropdownButtonFormField<Map<String, dynamic>>(
      value: _selectedBank,
      decoration: const InputDecoration(labelText: 'Ngân hàng', border: OutlineInputBorder(), prefixIcon: Icon(Icons.account_balance)),
      items: _bankList.map((bank) => DropdownMenuItem(value: bank, child: Text(bank['shortName'] ?? ''))).toList(),
      onChanged: (val) {
        setState(() {
          _selectedBank = val;
          _updateQRPreview();
        });
      },
    );
  }

  Widget _buildQRPreview() {
    return Container(
      height: 200, width: 200,
      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(10)),
      child: _qrCodeUrl != null 
        ? Image.network(_qrCodeUrl!, errorBuilder: (c, e, s) => const Icon(Icons.qr_code))
        : const Icon(Icons.qr_code_2, size: 100, color: Colors.grey),
    );
  }

  Widget _buildStatsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _statRow("Sản phẩm", _totalProducts.toString()),
            _statRow("Đánh giá", "$_rating ⭐ ($_reviewCount)"),
            _statRow("Đơn hàng", _totalOrders.toString()),
          ],
        ),
      ),
    );
  }

  Widget _statRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label), Text(value, style: const TextStyle(fontWeight: FontWeight.bold))]),
    );
  }
}