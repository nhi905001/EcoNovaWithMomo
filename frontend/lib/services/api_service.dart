import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/config.dart';
class ApiService {
  // Singleton
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // final String baseUrl = 'http://192.168.145.106:5000';
  static String baseUrl = Config.baseUrl;

  // PRIVATE VARIABLES
  String? _token;
  Map<String, dynamic>? _userInfo;

  // ==========================
  // 🔥 TOKEN
  // ==========================
  void setToken(String newToken) {
    _token = newToken;
    print("🔐 TOKEN SAVED: $_token");
  }

  String getToken() {
    return _token ?? "";
  }

  // ==========================
  // 🔥 USER INFO
  // ==========================
  void setUserInfo(Map<String, dynamic> info) {
    _userInfo = info;
    print("👤 USER INFO SAVED: $_userInfo");
  }

  Map<String, dynamic>? getUserInfo() {
    return _userInfo;
  }

  // ==========================
  // 🔥 HEADERS
  // ==========================
  Map<String, String> get headers {
    final headers = {
      'Content-Type': 'application/json',
    };

    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }

    return headers;
  }

  // ==========================
  // 🔥 GET conversation list
  // ==========================
  Future<List<dynamic>> getConversations() async {
    print("📡 GET /conversations WITH TOKEN: $_token");

    final response = await http.get(
      Uri.parse('$baseUrl/api/chat/conversations'),
      headers: headers,
    );

    print("STATUS: ${response.statusCode}");
    print("BODY: ${response.body}");

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['conversations'] ?? [];
    } else {
      throw Exception('Failed to load conversations');
    }
  }

  // ==========================
  // 🔥 GET messages of a conversation
  // ==========================
  Future<List<dynamic>> getMessages(
      String conversationId, {
        int limit = 50,
      }) async {
    final url =
        '$baseUrl/api/chat/conversations/$conversationId/messages?limit=$limit';

    print("📨 FETCHING MESSAGES: $url");

    final response = await http.get(
      Uri.parse(url),
      headers: headers,
    );

    print("📨 GET MESSAGES STATUS: ${response.statusCode}");
    print("BODY: ${response.body}");

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['messages'] ?? [];
    } else {
      throw Exception('Failed to load messages');
    }
  }

  // ==========================
  // 🔥 CREATE new conversation (user ↔ seller)
  // ==========================
  Future<Map<String, dynamic>> createConversation({
    required String sellerId,
    String type = 'user_seller',
  }) async {
    final body = {
      'sellerId': sellerId,
      'type': type,
    };

    print("➡️ CREATE CONVERSATION BODY: $body");

    final response = await http.post(
      Uri.parse('$baseUrl/api/chat/conversations'),
      headers: headers,
      body: json.encode(body),
    );

    print("CREATE CONVERSATION STATUS: ${response.statusCode}");
    print("BODY: ${response.body}");

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['conversation'];
    } else {
      throw Exception('Failed to create conversation');
    }
  }

  // ==========================
  // 🔥 REST chatbot query (nếu cần dùng HTTP thay cho socket)
  // ==========================
  Future<Map<String, dynamic>> queryChatbot(String message) async {
    print("🤖 SEND CHATBOT MESSAGE: $message");

    final response = await http.post(
      Uri.parse('$baseUrl/api/chatbot/user/query'),
      headers: headers,
      body: json.encode({'message': message}),
    );

    print("CHATBOT STATUS: ${response.statusCode}");
    print("BODY: ${response.body}");

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Chatbot query failed');
    }
  }
  // ==========================
// 🔥 GENERIC GET REQUEST
// ==========================
  Future<Map<String, dynamic>> get(String path) async {
    final url = Uri.parse("$baseUrl$path");

    print("📡 GET → $url");

    final response = await http.get(url, headers: headers);

    print("STATUS: ${response.statusCode}");
    print("BODY: ${response.body}");

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception("GET request failed: ${response.statusCode}");
    }
  }
  // ==============================
  // 🔥 GET OR CREATE CONVERSATION
  // ==============================
  Future<Map<String, dynamic>> getOrCreateConversation(String sellerId) async {
    final token = getToken();

    print("📡 POST /api/chat/conversations");
    print("SELLER ID: $sellerId");

    final res = await http.post(
      Uri.parse('$baseUrl/api/chat/conversations'), // ✅ ĐÚNG URL
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'sellerId': sellerId,
      }),
    );

    print("STATUS: ${res.statusCode}");
    print("BODY: ${res.body}");

    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('Failed to create conversation');
    }

    return jsonDecode(res.body);
  }

}
