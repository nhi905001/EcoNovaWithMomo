import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../services/chat_service.dart';
import '../../../../services/api_service.dart';

class SellerChatDetailScreen extends StatefulWidget {
  final String conversationId;
  final String customerName;
  final String customerImage;

  const SellerChatDetailScreen({
    super.key,
    required this.conversationId,
    required this.customerName,
    required this.customerImage,
  });

  @override
  State<SellerChatDetailScreen> createState() => _SellerChatDetailScreenState();
}

class _SellerChatDetailScreenState extends State<SellerChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final ChatService _chatService = ChatService();
  final ApiService _apiService = ApiService();

  List<Map<String, dynamic>> _messages = [];

  // AI Data
  List<Map<String, dynamic>> _aiSuggestedProducts = [];
  Map<String, dynamic>? _draftOrder;

  @override
  void initState() {
    super.initState();
    _setupSellerChat();
  }

  @override
  void dispose() {
    _chatService.leaveConversation(widget.conversationId);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // =====================================
  // 🔥 Kết nối socket cho người bán
  // =====================================
  void _setupSellerChat() async {
    final token = _apiService.getToken();
    final user = _apiService.getUserInfo() ?? {};
    final userId = user['_id'] ?? user['id'] ?? '';

    if (userId.isEmpty) {
      print("❌ ERROR: userId is NULL — cần setUserInfo sau login seller");
      return;
    }

    // 1️⃣ CONNECT ĐÚNG HÀM CHO SELLER
    if (!_chatService.isConnected) {
      await _chatService.connectSeller(
        token: token,
        sellerId: userId.toString(),
      );
    }

    // 2️⃣ JOIN ROOM
    _chatService.joinConversation(widget.conversationId);

    // 3️⃣ LISTEN TIN NHẮN
    _chatService.onMessageReceived = (data) {
      final msg = data["message"];

      setState(() {
        _messages.add({
          "type": msg["senderRole"] == "seller" ? "sent" : "received",
          "message": msg["content"],
          "time": _formatTime(DateTime.now()),
        });
      });

      _scrollToBottom();
    };

    // 4️⃣ LISTEN AI SUGGESTION
    _chatService.onAISuggestion = (data) {
      setState(() {
        _aiSuggestedProducts =
        List<Map<String, dynamic>>.from(data["products"] ?? []);
      });
      _showAISuggestionSheet(data);
    };

    // 5️⃣ LISTEN ORDER DRAFT
    _chatService.socket?.on("seller:draft_order_generated", (data) {
      setState(() => _draftOrder = data["draftOrder"]);
      _showDraftOrderSheet(data);
    });
  }



  // =====================================
  // 🔥 Gửi tin nhắn từ người bán
  // =====================================
  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    final msg = _messageController.text.trim();

    // UI update
    setState(() {
      _messages.add({
        "type": "sent",
        "message": msg,
        "time": _formatTime(DateTime.now()),
      });
    });

    // Gửi qua socket
    _chatService.sendSellerMessage(
      conversationId: widget.conversationId,
      message: msg,
    );

    _messageController.clear();
    _scrollToBottom();
  }

  // =====================================
  // 🔥 Gửi yêu cầu AI suggestion khi khách gõ
  // =====================================
  void _requestAISuggestion(String customerMessage) {
    if (customerMessage.length < 3) return;

    _chatService.requestAISuggestion(
      conversationId: widget.conversationId,
      customerMessage: customerMessage,
    );
  }

  // 🔥 Gửi yêu cầu tạo order tự động
  void _generateAutoOrder() {
    _chatService.generateDraftOrder(widget.conversationId);
  }

  // 🔥 Xác nhận đơn hàng AI tạo
  void _confirmOrder() {
    if (_draftOrder != null) {
      _chatService.confirmOrder(
        conversationId: widget.conversationId,
        draftOrder: _draftOrder!,
      );
      Navigator.pop(context);
    }
  }

  // =====================================
  // BOTTOMSHEET: AI PRODUCT SUGGESTION
  // =====================================
  void _showAISuggestionSheet(Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Container(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "AI Gợi ý sản phẩm",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Text(data["analysis"] ?? ""),
              const SizedBox(height: 16),
              ..._aiSuggestedProducts.map(
                    (p) => ListTile(
                  title: Text(p["productName"] ?? ""),
                  subtitle: Text("${p["productPrice"] ?? ''} đ"),
                  trailing: IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: () {
                      _chatService.sendProduct(
                        conversationId: widget.conversationId,
                        productId: p["productId"],
                      );
                      Navigator.pop(context);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================
  // BOTTOMSHEET: AI ORDER DRAFT
  // =====================================
  void _showDraftOrderSheet(Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Đơn hàng tự động",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text("Số sản phẩm: ${data['summary']['itemCount']}"),
            Text("Tổng tiền: ${data['summary']['total']} VNĐ"),
            const SizedBox(height: 16),
            Text(data["aiSuggestion"] ?? ""),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Hủy"),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _confirmOrder,
                    child: const Text("Xác nhận"),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  // =====================================
  // Helpers
  // =====================================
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

  // =====================================
  // UI HIỂN THỊ MESSAGE
  // =====================================
  Widget _buildMessage(Map<String, dynamic> msg) {
    if (msg["type"] == "product") {
      return _buildProductCard(msg);
    }

    final bool sent = msg["type"] == "sent";

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        mainAxisAlignment:
        sent ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!sent)
            CircleAvatar(
              radius: 16,
              backgroundImage: AssetImage(widget.customerImage),
            ),
          if (!sent) const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment:
              sent ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: sent ? AppTheme.primary : const Color(0xFFF5F5F5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    msg["message"],
                    style: AppTheme.bodyMedium.copyWith(
                      color: sent ? Colors.white : AppTheme.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  msg["time"],
                  style: AppTheme.caption.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =====================================
  // UI CARD SẢN PHẨM
  // =====================================
  Widget _buildProductCard(Map<String, dynamic> product) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            width: 220,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppTheme.borderColor),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    product["productImage"] ?? "assets/images/default.jpg",
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product["productName"] ?? "",
                        style: AppTheme.bodySmall
                            .copyWith(fontWeight: FontWeight.w500),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        product["productPrice"] ?? "",
                        style: AppTheme.price.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  // =====================================
  // UI CHÍNH
  // =====================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppbar(),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(vertical: 16),
              itemCount: _messages.length,
              itemBuilder: (_, i) => _buildMessage(_messages[i]),
            ),
          ),
          _buildInputArea(),
        ],
      ),
    );
  }

  AppBar _buildAppbar() {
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
            backgroundImage: AssetImage(widget.customerImage),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.customerName,
              style: AppTheme.heading3.copyWith(fontSize: 14),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          )
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.phone_outlined, color: AppTheme.primary),
          onPressed: () {},
        ),
        IconButton(
          icon: const Icon(Icons.more_vert, color: AppTheme.primary),
          onPressed: () {},
        ),
      ],
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppTheme.borderColor)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Quick actions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _quickButton("Sản phẩm", Icons.inventory_2_outlined),
                _quickButton("Đơn hàng", Icons.receipt_long_outlined),
                _quickButton(
                  "AI Gợi ý",
                  Icons.auto_awesome_outlined,
                  onTap: _generateAutoOrder,
                ),
                _quickButton("Thanh toán", Icons.payment_outlined),
              ],
            ),
            const SizedBox(height: 12),
            // Input bar
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.add, color: Colors.white, size: 20),
                    onPressed: () {},
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppTheme.cardBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: TextField(
                      controller: _messageController,
                      decoration: const InputDecoration(
                        hintText: "Nhập tin nhắn...",
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      maxLines: null,
                      onChanged: _requestAISuggestion,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: IconButton(
                    icon: const Icon(
                      Icons.send,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: _sendMessage,
                  ),
                )
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickButton(String label, IconData icon, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap ?? () {},
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.secondaryLight.withOpacity(0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: AppTheme.primary),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTheme.caption.copyWith(
              fontSize: 10,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
