import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../services/chat_service.dart';
import '../../../../services/api_service.dart';
import '../../../screens/user/cart_screen.dart';
import '../cart/badge_icon_button.dart';

class AIChatScreen extends StatefulWidget {
  const AIChatScreen({super.key});

  @override
  State<AIChatScreen> createState() => _AIChatScreenState();
}

class _AIChatScreenState extends State<AIChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final ChatService _chatService = ChatService();
  final ApiService _apiService = ApiService();

  String? _conversationId; // chatbot conversationId từ server
  List<Map<String, dynamic>> _messages = [];

  @override
  void initState() {
    super.initState();
    _setupChatbot();
  }

  // ======================================================
  // 🚀 SETUP CHATBOT SOCKET
  // ======================================================
  void _setupChatbot() async {
    final token = _apiService.getToken();
    final user = _apiService.getUserInfo() ?? {};

    if (token.isEmpty || user.isEmpty) {
      print("❌ User chưa đăng nhập – không thể chat với bot");
      return;
    }

    final userId = user["_id"] ?? user["id"];

    if (!_chatService.isConnected) {
      await _chatService.connectChatbotUser(
        token: token,
        userId: userId,
      );
    }

    // Nhận conversationId từ backend
    _chatService.onChatbotReady = (convId) {
      print("🤖 AI conversation ready: $convId");
      setState(() => _conversationId = convId);
    };

    // Nhận phản hồi AI
    _chatService.onChatbotResponse = (data) {
      setState(() {
        _messages.add({
          "type": "received",
          "message": data["message"],
          "time": _formatTime(DateTime.now()),
        });
      });

      _scrollToBottom();
    };

    // Gửi yêu cầu backend tạo chatbot session
    _chatService.initChatbotConversation();

    // Lời chào mặc định
    _messages.add({
      "type": "received",
      "message":
      "Xin chào! Tôi là trợ lý AI của EcoNova. Bạn muốn hỏi gì về giá, sản phẩm, vận chuyển...?",
      "time": _formatTime(DateTime.now()),
    });
  }

  // ======================================================
  // 🚀 SEND MESSAGE (ĐÃ FIX)
  // ======================================================
  void _sendMessage() {
    final msg = _messageController.text.trim();
    if (msg.isEmpty) return;

    if (_conversationId == null) {
      print("⚠️ Chưa nhận conversationId từ server!");
      return;
    }

    setState(() {
      _messages.add({
        "type": "sent",
        "message": msg,
        "time": _formatTime(DateTime.now()),
      });
    });

    // ⭐⭐⭐ MUST SEND conversationId ⭐⭐⭐
    _chatService.queryUserChatbot(
      conversationId: _conversationId!,
      message: msg,
    );

    _messageController.clear();
    _scrollToBottom();
  }

  // ======================================================
  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _formatTime(DateTime t) =>
      "${t.hour}:${t.minute.toString().padLeft(2, '0')}";

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ======================================================
  Widget _buildMessage(Map<String, dynamic> msg) {
    final bool sent = msg["type"] == "sent";

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        mainAxisAlignment: sent ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!sent)
            const CircleAvatar(
              backgroundColor: AppTheme.primary,
              child: Icon(Icons.cloud, color: Colors.white),
            ),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: sent ? AppTheme.primary : const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                msg["message"],
                style: TextStyle(
                  color: sent ? Colors.white : Colors.black87,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ======================================================
  AppBar _buildAppbar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppTheme.primary),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Row(
        children: [
          CircleAvatar(
            backgroundColor: AppTheme.primary,
            child: Icon(Icons.cloud, color: Colors.white),
          ),
          SizedBox(width: 10),
          Text("Trợ lý AI", style: AppTheme.heading3),
        ],
      ),
      actions: [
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
    );
  }

  // ======================================================
  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppTheme.borderColor)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppTheme.cardBackground,
                borderRadius: BorderRadius.circular(10),
              ),
              child: TextField(
                controller: _messageController,
                decoration: const InputDecoration(
                  hintText: "Nhập tin nhắn...",
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: AppTheme.primary,
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white),
              onPressed: _sendMessage,
            ),
          )
        ],
      ),
    );
  }

  // ======================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppbar(),
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.only(top: 14),
              itemCount: _messages.length,
              itemBuilder: (_, i) => _buildMessage(_messages[i]),
            ),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }
}
