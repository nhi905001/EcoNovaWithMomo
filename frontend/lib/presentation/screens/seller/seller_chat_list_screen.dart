import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../../services/api_service.dart';
import '../../../../services/chat_service.dart'; // ⭐ THÊM
import '../../widgets/seller/chat/seller_chat_detail.dart';
import '../../widgets/seller/chat/seller_chat_list_item.dart';

class SellerChatListScreen extends StatefulWidget {
  const SellerChatListScreen({super.key});

  @override
  State<SellerChatListScreen> createState() => _SellerChatListScreenState();
}

class _SellerChatListScreenState extends State<SellerChatListScreen>
    with SingleTickerProviderStateMixin {

  late TabController _tabController;

  final ApiService _api = ApiService();
  final ChatService _chatService = ChatService(); // ⭐ SOCKET SERVICE

  List<dynamic> allChats = [];
  List<dynamic> unreadChats = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 2, vsync: this);

    _connectSellerSocket();   // ⭐ CONNECT SOCKET
    _loadSellerChats();       // LOAD LIST
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ================= SOCKET =================

  Future<void> _connectSellerSocket() async {
    try {
      final token = _api.getToken();
      final user = _api.getUserInfo();

      if (token.isEmpty || user == null) return;

      final sellerId = user['_id'] ?? user['id'];

      if (!_chatService.isConnected) {
        await _chatService.connectSeller(
          token: token,
          sellerId: sellerId,
        );
      }

      // 🔥 LẮNG NGHE TIN NHẮN TỪ BUYER
      _chatService.onMessageReceived = (data) {
        debugPrint("📩 SELLER RECEIVE MESSAGE: $data");
        _loadSellerChats(); // reload list
      };

    } catch (e) {
      debugPrint("❌ seller socket error: $e");
    }
  }

  // ================= API =================

  // 🔥 GET /api/chat/conversations/seller
  Future<void> _loadSellerChats() async {
    try {
      final res = await _api.get("/api/chat/conversations/seller");
      final list = res["data"] ?? [];

      if (!mounted) return;

      setState(() {
        allChats = list;
        unreadChats =
            list.where((c) => (c["unreadBySeller"] ?? 0) > 0).toList();
        loading = false;
      });

    } catch (e) {
      debugPrint("❌ error load seller chats: $e");
      if (mounted) setState(() => loading = false);
    }
  }

  // ================= UI =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text("Tin nhắn khách hàng", style: AppTheme.heading3),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textLight,
          indicatorColor: AppTheme.primary,
          tabs: const [
            Tab(text: "Tất cả"),
            Tab(text: "Chưa đọc"),
          ],
        ),
      ),

      body: TabBarView(
        controller: _tabController,
        children: [
          _buildChatList(allChats),
          _buildChatList(unreadChats),
        ],
      ),
    );
  }

  // ================= LIST UI =================

  Widget _buildChatList(List chats) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (chats.isEmpty) {
      return const Center(
        child: Text(
          "Không có tin nhắn",
          style: TextStyle(color: Colors.black54),
        ),
      );
    }

    return ListView.builder(
      itemCount: chats.length,
      itemBuilder: (_, i) {
        final c = chats[i];
        final buyer = c["buyerId"];

        return SellerChatListItem(
          customerName: buyer?["name"] ?? "Khách hàng",
          customerImage:
              buyer?["avatarUrl"] ?? "assets/images/default_user.png",
          lastMessage: c["lastMessage"]?["content"] ?? "",
          time: c["updatedAt"] ?? "",
          orderStatus: "normal",
          unreadCount: c["unreadBySeller"] ?? 0,

          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SellerChatDetailScreen(
                  conversationId: c["_id"],
                  customerName: buyer?["name"],
                  customerImage: buyer?["avatarUrl"],
                ),
              ),
            );

            // reload sau khi quay lại
            _loadSellerChats();
          },
        );
      },
    );
  }
}
