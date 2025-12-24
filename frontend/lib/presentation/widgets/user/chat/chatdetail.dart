import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../services/chat_service.dart';
import '../../../../services/api_service.dart';

class ChatDetailScreen extends StatefulWidget {
  final String shopName;
  final String shopImage;
  final String conversationId;

  const ChatDetailScreen({
    super.key,
    required this.shopName,
    required this.shopImage,
    required this.conversationId,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final ChatService _chatService = ChatService();
  final ApiService _apiService = ApiService();

  List<Map<String, dynamic>> _messages = [];

  @override
  void initState() {
    super.initState();
    _setupChat();
  }

  // ======================================================
  // 🔥 SETUP SOCKET
  // ======================================================
  void _setupChat() async {
    final token = _apiService.getToken();
    final user = _apiService.getUserInfo();

    if (token.isEmpty || user == null) {
      debugPrint("❌ User chưa login");
      return;
    }

    final userId = user['id'] ?? user['_id'];
    final role = user['role'] ?? 'buyer';

    if (!_chatService.isConnected) {
      if (role == "buyer") {
        await _chatService.connectUser(
          token: token,
          userId: userId,
        );
      } else {
        await _chatService.connectSeller(
          token: token,
          sellerId: userId,
        );
      }
    }

    // JOIN ROOM
    _chatService.joinConversation(widget.conversationId);

    // 🔥 LẮNG NGHE MESSAGE TỪ SERVER (CHỈ ADD Ở ĐÂY)
    _chatService.onMessageReceived = (data) {
      final msg = data['message'];

      setState(() {
        _messages.add({
          'type': msg['senderRole'] == 'user' ? 'sent' : 'received',
          'message': msg['content'] ?? '',
          'time': _formatTime(DateTime.parse(msg['createdAt'])),
        });
      });

      _scrollToBottom();
    };

    // LOAD HISTORY
    _loadMessages();
  }

  // ======================================================
  // 🔥 LOAD MESSAGE HISTORY
  // ======================================================
  Future<void> _loadMessages() async {
    try {
      final messages = await _apiService.getMessages(widget.conversationId);

      setState(() {
        _messages = messages.map<Map<String, dynamic>>((msg) {
          return {
            'type': msg['senderRole'] == 'user' ? 'sent' : 'received',
            'message': msg['content'] ?? '',
            'time': _formatTime(DateTime.parse(msg['createdAt'])),
          };
        }).toList();
      });

      _scrollToBottom();
    } catch (e) {
      debugPrint("❌ Error loading messages: $e");
    }
  }

  // ======================================================
  // 🔥 SEND MESSAGE (❌ KHÔNG ADD UI Ở ĐÂY)
  // ======================================================
  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _chatService.sendUserMessage(
      conversationId: widget.conversationId,
      message: text,
    );

    _messageController.clear();
  }

  // ======================================================
  // 🔥 SCROLL
  // ======================================================
  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _formatTime(DateTime time) =>
      "${time.hour}:${time.minute.toString().padLeft(2, '0')}";

  @override
  void dispose() {
    _chatService.leaveConversation(widget.conversationId);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ======================================================
  // 🔥 UI
  // ======================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(vertical: 16),
              itemCount: _messages.length,
              itemBuilder: (_, index) =>
                  _buildMessage(_messages[index]),
            ),
          ),
          _buildInputArea(),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppTheme.primary),
        onPressed: () => Navigator.pop(context),
      ),
      title: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundImage: AssetImage(widget.shopImage),
          ),
          const SizedBox(width: 12),
          Text(
            widget.shopName,
            style: AppTheme.heading3.copyWith(fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildMessage(Map<String, dynamic> msg) {
    final bool sent = msg['type'] == 'sent';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        mainAxisAlignment:
        sent ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!sent)
            CircleAvatar(
              radius: 16,
              backgroundImage: AssetImage(widget.shopImage),
            ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment:
              sent ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color:
                    sent ? AppTheme.primary : const Color(0xFFF5F5F5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    msg['message'],
                    style: TextStyle(
                      color: sent ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  msg['time'],
                  style: AppTheme.caption.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppTheme.borderColor)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.cardBackground,
                borderRadius: BorderRadius.circular(10),
              ),
              child: TextField(
                controller: _messageController,
                maxLines: null,
                decoration: const InputDecoration(
                  hintText: "Nhập tin nhắn...",
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 22,
            backgroundColor: AppTheme.primary,
            child: IconButton(
              onPressed: _sendMessage,
              icon: const Icon(Icons.send, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
