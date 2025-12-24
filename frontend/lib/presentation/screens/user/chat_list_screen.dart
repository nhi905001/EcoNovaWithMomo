import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../services/api_service.dart';
import '../../widgets/user/cart/badge_icon_button.dart';
import '../../widgets/user/chat/chat_list_item.dart';
import '../../widgets/user/chat/chatdetail.dart';
import '../../widgets/user/component/ai_button.dart';
import 'cart_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final ApiService _api = ApiService();

  List<dynamic> conversations = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  Future<void> _loadConversations() async {
    try {
      final res = await _api.getConversations();
      setState(() {
        conversations = res;
        loading = false;
      });
    } catch (e) {
      debugPrint("❌ Error load conversations: $e");
      setState(() => loading = false);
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
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Tin nhắn của tôi',
          style: AppTheme.heading3,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: AppTheme.primary),
            onPressed: () {},
          ),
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
          const SizedBox(width: 10),
        ],
      ),

      body: loading
          ? const Center(child: CircularProgressIndicator())
          : conversations.isEmpty
          ? const Center(child: Text("Chưa có cuộc trò chuyện nào"))
          : ListView.builder(
        itemCount: conversations.length,
        itemBuilder: (_, index) {
          final c = conversations[index];

          final String type = c["type"] ?? "user_seller";
          final lastMessage = c["lastMessage"] ?? {};

          final String lastText =
              lastMessage["content"] ?? "Bắt đầu trò chuyện";
          final String time =
              lastMessage["timestamp"] ?? c["updatedAt"] ?? "";

          // 🔥 PHÂN BIỆT CHATBOT / SHOP
          final String shopName =
          type == "chatbot" ? "EcoNova Bot" : "Cửa hàng";
          final String shopAvatar =
              "assets/images/default_shop.png";

          return ChatListItem(
            shopName: shopName,
            shopImage: shopAvatar,
            lastMessage: lastText,
            time: time,
            badge: type == "chatbot" ? "AI" : "Shop",
            hasUnread: false,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatDetailScreen(
                    shopName: shopName,
                    shopImage: shopAvatar,
                    conversationId: c["_id"],
                  ),
                ),
              );
            },
          );
        },
      ),

      floatingActionButton: const AI_Button(),
    );
  }
}
