import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../config/config.dart';

class AuthService {
  // 👉 Đổi IP theo backend của bạn
  static String baseUrl = Config.baseUrl;
  static final Uuid _uuid = Uuid();

  
  /* ==========================
     SHARED PREFERENCES GETTERS
     ========================== */

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('role');
  }

  static Future<String?> getUsername() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('username');
  }

  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  
  static Future<Map<String, dynamic>?> getUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      
      if (token == null) return null;
      
      // Decode JWT token để lấy userId
      final parts = token.split('.');
      if (parts.length != 3) return null;
      
      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final Map<String, dynamic> data = jsonDecode(decoded);
      
      return data;
    } catch (e) {
      print('Error getting user data: $e');
      return null;
    }
  }

  /* ==========================
     REGISTER
     ========================== */

  static Future<Map<String, dynamic>> register(
    String username,
    String email,
    String phone,
    String password,
    String license,
    String role,
  ) async {
    final deviceId = _uuid.v4();

    final response = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'username': username,
        'email': email,
        'phone': phone,
        'password': password,
        'license': license,
        'role': role,
        'deviceId': deviceId,
      }),
    );

    if (response.statusCode == 201) {
      final data = json.decode(response.body);

      // Lưu tạm thông tin user (trước OTP)
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('username', username);
      await prefs.setString('email', email);
      await prefs.setString('phone', phone);

      return data;
    }

    throw Exception(
      json.decode(response.body)['message'] ?? 'Registration failed',
    );
  }

  /* ==========================
     VERIFY OTP
     ========================== */

  static Future<Map<String, dynamic>> verifyOtp(
    String userId,
    String otp,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/verify-otp'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'userId': userId,
        'otp': otp,
      }),
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final prefs = await SharedPreferences.getInstance();

      // Lưu token & role
      await prefs.setString('token', data['token']);
      await prefs.setString('role', data['role']);

      // Lưu thông tin user nếu backend trả về
      if (data['user'] != null) {
        await prefs.setString(
            'username', data['user']['username'] ?? '');
        await prefs.setString(
            'email', data['user']['email'] ?? '');
        await prefs.setString(
            'phone', data['user']['phone'] ?? '');
      }

      return data;
    }

    throw Exception(
      json.decode(response.body)['message'] ?? 'OTP verification failed',
    );
  }

  /* ==========================
     LOGIN
     ========================== */

  static Future<Map<String, dynamic>> login(
    String emailOrPhone,
    String password,
  ) async {
    final deviceId = _uuid.v4();

    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'email': emailOrPhone,
        'password': password,
        'deviceId': deviceId,
      }),
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final prefs = await SharedPreferences.getInstance();

      // Lưu token & role
      await prefs.setString('token', data['token']);
      await prefs.setString('role', data['user']['role']);

      // Lưu thông tin user
      await prefs.setString(
          'username', data['user']['username'] ?? '');
      await prefs.setString(
          'email', data['user']['email'] ?? '');
      await prefs.setString(
          'phone', data['user']['phone'] ?? '');

      return data;
    }

    throw Exception(
      json.decode(response.body)['message'] ?? 'Login failed',
    );
  }

  /* ==========================
     LOGOUT
     ========================== */

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
