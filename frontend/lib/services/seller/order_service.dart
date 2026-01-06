import 'package:dio/dio.dart';
import '../../config/config.dart';

class OrderService {
  final Dio _dio = Dio();

  /// Lấy danh sách đơn hàng của seller
  Future<List<dynamic>> getSellerOrders(String token) async {
    try {
      print('===== FETCHING SELLER ORDERS =====');
      print('Token: ${token.substring(0, 20)}...');
      
      final response = await _dio.get(
        '${Config.baseUrl}/seller/orders',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
      );
      
      print('Status: ${response.statusCode}');
      print('Orders count: ${response.data['orders']?.length ?? 0}');
      print('==================================');
      
      return response.data['orders'] ?? [];
    } catch (e) {
      print('❌ Error getSellerOrders: $e');
      if (e is DioException) {
        print('Response data: ${e.response?.data}');
        print('Status code: ${e.response?.statusCode}');
      }
      return [];
    }
  }

  /// Lấy chi tiết đơn hàng
  Future<Map<String, dynamic>?> getOrderDetail(String token, String orderId) async {
    try {
      print('===== FETCHING ORDER DETAIL =====');
      print('Order ID: $orderId');
      
      final response = await _dio.get(
        '${Config.baseUrl}/seller/orders/$orderId',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
      );
      
      print('Status: ${response.statusCode}');
      print('Order found: ${response.data['order']?['_id']}');
      print('=================================');
      
      return response.data['order'];
    } catch (e) {
      print('❌ Error getOrderDetail: $e');
      if (e is DioException) {
        print('Response data: ${e.response?.data}');
        print('Status code: ${e.response?.statusCode}');
      }
      return null;
    }
  }

  /// Cập nhật trạng thái đơn hàng
  Future<bool> updateOrderStatus(String token, String orderId, String status) async {
    try {
      print('===== UPDATING ORDER STATUS =====');
      print('Order ID: $orderId');
      print('New status: $status');
      
      final response = await _dio.patch(
        '${Config.baseUrl}/seller/orders/$orderId/status',
        data: {'status': status},
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
      );
      
      print('Status code: ${response.statusCode}');
      print('Success: ${response.data['success']}');
      print('==================================');
      
      return response.data['success'] ?? false;
    } catch (e) {
      print('❌ Error updateOrderStatus: $e');
      if (e is DioException) {
        print('Response data: ${e.response?.data}');
        print('Status code: ${e.response?.statusCode}');
      }
      return false;
    }
  }
}