import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/config.dart';

class MomoPaymentService {
  static String baseUrl = Config.baseUrl;

  /// Tạo thanh toán MoMo (KHÔNG tạo order)
  static Future<Map<String, dynamic>> createMomoPayment({
    required String token,
    required Map<String, dynamic> orderData,
  }) async {
    try {
      print('📤 Creating MoMo payment request...');
      print('Order data: ${jsonEncode(orderData)}');

      final response = await http.post(
        Uri.parse('$baseUrl/payment/momo'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'orderData': orderData,
        }),
      );

      print('📥 MoMo Response Status: ${response.statusCode}');
      print('📥 MoMo Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'payUrl': data['payUrl'],
          'tempOrderId': data['tempOrderId'],
          'deeplink': data['deeplink'], // Deeplink để mở MoMo app
          'qrCodeUrl': data['qrCodeUrl'],
        };
      } else {
        final error = jsonDecode(response.body);
        throw Exception(error['message'] ?? 'Tạo thanh toán thất bại');
      }
    } catch (e) {
      print('❌ MoMo Payment Error: $e');
      throw Exception('Lỗi kết nối: $e');
    }
  }

  /// Kiểm tra trạng thái thanh toán
  static Future<Map<String, dynamic>> checkPaymentStatus({
    required String token,
    required String tempOrderId,
  }) async {
    try {
      print('🔍 Checking payment status for: $tempOrderId');

      final response = await http.get(
        Uri.parse('$baseUrl/payment/momo/status/$tempOrderId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('📊 Check Status Response: ${response.statusCode}');
      print('📊 Check Status Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'status': data['status'],
          'paymentStatus': data['paymentStatus'],
          'order': data['order'],
        };
      } else {
        throw Exception('Không thể kiểm tra trạng thái');
      }
    } catch (e) {
      print('❌ Check Status Error: $e');
      throw Exception('Lỗi kiểm tra trạng thái: $e');
    }
  }
}
