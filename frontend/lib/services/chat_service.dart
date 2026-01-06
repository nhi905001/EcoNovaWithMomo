import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../config/config.dart';

class ChatService {
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;
  ChatService._internal();

  IO.Socket? socket;
  bool isConnected = false;

  // ==========================
  // CALLBACKS
  // ==========================
  Function(Map<String, dynamic>)? onMessageReceived;
  Function(Map<String, dynamic>)? onChatbotResponse;
  Function(String conversationId)? onChatbotReady;
  Function(Map<String, dynamic>)? onOrderCreated;
  Function(Map<String, dynamic>)? onAISuggestion;

  // ⚠️ ĐỔI IP NÀY THEO MÁY BACKEND
  static String baseUrl = Config.baseUrl;

  // ==================================================
  // 🔥 CONNECT BUYER
  // ==================================================
  Future<void> connectUser({
    required String token,
    required String userId,
  }) async {
    return _connect(
      token: token,
      userId: userId,
      role: "buyer",
    );
  }

  // ==================================================
  // 🔥 CONNECT SELLER
  // ==================================================
  Future<void> connectSeller({
    required String token,
    required String sellerId,
  }) async {
    return _connect(
      token: token,
      userId: sellerId,
      role: "seller",
    );
  }

  // ==================================================
  // 🔥 CONNECT CHATBOT USER
  // ==================================================
  Future<void> connectChatbotUser({
    required String token,
    required String userId,
  }) async {
    return _connect(
      token: token,
      userId: userId,
      role: "chatbot_user",
    );
  }

  // ==================================================
  // 🔥 CORE SOCKET CONNECT
  // ==================================================
  Future<void> _connect({
    required String token,
    required String userId,
    required String role,
  }) async {
    if (isConnected) {
      print("⚠️ Socket already connected");
      return;
    }

    print("🔌 Connecting socket as $role ($userId)");

    socket = IO.io(
      baseUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect() // ❗ RẤT QUAN TRỌNG
          .setAuth({
        "token": token,
        "userId": userId,
        "role": role,
      })
          .build(),
    );

    socket!.connect();

    socket!.onConnect((_) {
      print("✅ SOCKET CONNECTED as $role ($userId)");
      isConnected = true;
    });

    socket!.onDisconnect((_) {
      print("❌ SOCKET DISCONNECTED");
      isConnected = false;
    });

    socket!.onError((e) {
      print("❌ SOCKET ERROR: $e");
    });

    // ==========================
    // 🔥 LISTEN EVENTS
    // ==========================
    socket!.on("message:received", (data) {
      print("📩 message:received → $data");
      onMessageReceived?.call(Map<String, dynamic>.from(data));
    });

    socket!.on("chatbot:response", (data) {
      print("🤖 chatbot:response → $data");
      onChatbotResponse?.call(Map<String, dynamic>.from(data));
    });

    socket!.on("chatbot:ready", (data) {
      final convId = data["conversationId"]?.toString();
      print("🤖 chatbot:ready → $convId");
      if (convId != null && convId.isNotEmpty) {
        onChatbotReady?.call(convId);
      }
    });

    socket!.on("order:created", (data) {
      print("📦 order:created → $data");
      onOrderCreated?.call(Map<String, dynamic>.from(data));
    });

    socket!.on("seller:ai_suggestion", (data) {
      print("🧠 seller:ai_suggestion → $data");
      onAISuggestion?.call(Map<String, dynamic>.from(data));
    });
  }

  // ==================================================
  // 🔥 JOIN / LEAVE ROOM
  // ==================================================
  void joinConversation(String conversationId) {
    print("📥 Join conversation: $conversationId");
    socket?.emit("join_conversation", {
      "conversationId": conversationId,
    });
  }

  void leaveConversation(String conversationId) {
    print("📤 Leave conversation: $conversationId");
    socket?.emit("leave_conversation", {
      "conversationId": conversationId,
    });
  }

  // ==================================================
  // 🔥 CHATBOT INIT
  // ==================================================
  void initChatbotConversation() {
    print("🤖 Init chatbot conversation");
    socket?.emit("chatbot:init");
  }

  // ==================================================
  // 🔥 USER → SELLER MESSAGE
  // ==================================================
  void sendUserMessage({
    required String conversationId,
    required String message,
  }) {
    print("📨 user:send_message → $message");
    socket?.emit("user:send_message", {
      "conversationId": conversationId,
      "message": message,
    });
  }

  // ==================================================
  // 🔥 USER → CHATBOT
  // ==================================================
  void queryUserChatbot({
    required String conversationId,
    required String message,
  }) {
    print("🤖 user:chatbot_query → $message");
    socket?.emit("user:chatbot_query", {
      "conversationId": conversationId,
      "message": message,
    });
  }

  // ==================================================
  // 🔥 SELLER → USER MESSAGE
  // ==================================================
  void sendSellerMessage({
    required String conversationId,
    required String message,
  }) {
    print("📨 seller:send_message → $message");
    socket?.emit("seller:send_message", {
      "conversationId": conversationId,
      "message": message,
    });
  }

  void sendProduct({
    required String conversationId,
    required String productId,
  }) {
    socket?.emit("seller:send_message", {
      "conversationId": conversationId,
      "type": "product",
      "productId": productId,
      "message": "Shop gửi sản phẩm này cho bạn",
    });
  }

  // ==================================================
  // 🔥 SELLER AI TOOLS
  // ==================================================
  void requestAISuggestion({
    required String conversationId,
    required String customerMessage,
  }) {
    socket?.emit("seller:request_ai_suggestion", {
      "conversationId": conversationId,
      "customerMessage": customerMessage,
    });
  }

  void generateDraftOrder(String conversationId) {
    socket?.emit("seller:generate_draft_order", {
      "conversationId": conversationId,
    });
  }

  void confirmOrder({
    required String conversationId,
    required Map<String, dynamic> draftOrder,
  }) {
    socket?.emit("seller:confirm_order", {
      "conversationId": conversationId,
      "draftOrder": draftOrder,
    });
  }

  // ==================================================
  // 🔥 DISCONNECT
  // ==================================================
  void disconnect() {
    print("🔌 Socket disconnect");
    socket?.disconnect();
    isConnected = false;
  }
}
