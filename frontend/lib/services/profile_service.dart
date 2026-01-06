import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import '../config/config.dart';

class ProfileService {
  static String baseUrl = Config.baseUrl;
  static const String _profileBase = '/seller/profile';

  static Future<Map<String, dynamic>> getSellerProfile({
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl$_profileBase');

    final response = await http.get(
      uri,
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    final decoded = json.decode(response.body);

    if (response.statusCode == 200) {
      return {
        'success': decoded['success'] ?? true,
        'data': decoded['data'], // ✅ CHỈ LẤY data BÊN TRONG
      };
    }

    if (response.statusCode == 404) {
      return {
        'success': false,
        'message': 'Hồ sơ seller chưa được tạo',
      };
    }

    throw Exception(
      decoded['message'] ?? 'Lỗi khi tải hồ sơ seller',
    );
  }

  // ===============================
  // SHOP INFO - CREATE
  // ===============================
  static Future<Map<String, dynamic>> createShopInfo({
    required Map<String, dynamic> shopInfo,
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl$_profileBase/shop');

    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
      body: json.encode(shopInfo),
    );

    final decoded = json.decode(response.body);

    if (response.statusCode == 201 || response.statusCode == 200) {
      return {
        'success': true,
        'data': decoded['data'] ?? decoded,
      };
    }

    throw Exception(decoded['message'] ?? 'Lỗi tạo shop');
  }

  // ===============================
  // SHOP INFO - UPDATE
  // ===============================
  static Future<Map<String, dynamic>> updateShopInfo({
    required Map<String, dynamic> shopInfo,
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl$_profileBase/shop');

    final response = await http.put(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
      body: json.encode(shopInfo),
    );

    final decoded = json.decode(response.body);

    if (response.statusCode == 200) {
      return {
        'success': true,
        'data': decoded['data'] ?? decoded,
      };
    }

    throw Exception(decoded['message'] ?? 'Lỗi cập nhật shop');
  }

  // ===============================
  // OWNER INFO - CREATE
  // ===============================
  static Future<Map<String, dynamic>> createOwnerInfo({
    required Map<String, dynamic> ownerInfo,
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl$_profileBase/owner');

    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
      body: json.encode(ownerInfo),
    );

    final decoded = json.decode(response.body);

    if (response.statusCode == 201 || response.statusCode == 200) {
      return {
        'success': true,
        'data': decoded['data'] ?? decoded,
      };
    }

    throw Exception(decoded['message'] ?? 'Lỗi tạo owner');
  }

  // ===============================
  // OWNER INFO - UPDATE
  // ===============================
  static Future<Map<String, dynamic>> updateOwnerInfo({
    required Map<String, dynamic> ownerInfo,
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl$_profileBase/owner');

    final response = await http.put(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
      body: json.encode(ownerInfo),
    );

    final decoded = json.decode(response.body);

    if (response.statusCode == 200) {
      return {
        'success': true,
        'data': decoded['data'] ?? decoded,
      };
    }

    throw Exception(decoded['message'] ?? 'Lỗi cập nhật owner');
  }

  // ===============================
  // BANK INFO - CREATE
  // ===============================
  static Future<Map<String, dynamic>> createBankInfo({
    required Map<String, dynamic> bankInfo,
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl$_profileBase/bank');

    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
      body: json.encode(bankInfo),
    );

    final decoded = json.decode(response.body);

    if (response.statusCode == 201 || response.statusCode == 200) {
      return {
        'success': true,
        'data': decoded['data'] ?? decoded,
      };
    }

    throw Exception(decoded['message'] ?? 'Lỗi tạo bank');
  }

  // ===============================
  // BANK INFO - UPDATE
  // ===============================
  static Future<Map<String, dynamic>> updateBankInfo({
    required Map<String, dynamic> bankInfo,
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl$_profileBase/bank');

    final response = await http.put(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
      body: json.encode(bankInfo),
    );

    final decoded = json.decode(response.body);

    if (response.statusCode == 200) {
      return {
        'success': true,
        'data': decoded['data'] ?? decoded,
      };
    }

    throw Exception(decoded['message'] ?? 'Lỗi cập nhật bank');
  }

  // ===============================
  // GENERATE QR
  // ===============================
  static Future<Map<String, dynamic>> generateQRCode({
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl$_profileBase/qr-code');

    final response = await http.post(
      uri,
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    final decoded = json.decode(response.body);

    if (response.statusCode == 200) {
      return {
        'success': true,
        'data': decoded['data'],
      };
    }

    throw Exception(decoded['message'] ?? 'Lỗi tạo QR');
  }
    // ===============================
  // UPLOAD AVATAR
  // ===============================
  static Future<Map<String, dynamic>> uploadAvatar({
    required String imagePath,
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl$_profileBase/avatar');

    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $token';

    request.files.add(
      await http.MultipartFile.fromPath('avatar', imagePath),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    final decoded = json.decode(response.body);

    if (response.statusCode == 200) {
      return {
        'success': true,
        'data': decoded['data'] ?? decoded,
      };
    }

    throw Exception(decoded['message'] ?? 'Lỗi upload avatar');
  }

  // ===============================
  // UPLOAD DOCUMENT
  // ===============================
  static Future<Map<String, dynamic>> uploadDocument({
    required String documentPath,
    required String documentType,
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl$_profileBase/documents');

    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.fields['documentType'] = documentType;

    request.files.add(
      await http.MultipartFile.fromPath('document', documentPath),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    final decoded = json.decode(response.body);

    if (response.statusCode == 200) {
      return {
        'success': true,
        'data': decoded['data'] ?? decoded,
      };
    }

    throw Exception(decoded['message'] ?? 'Lỗi upload tài liệu');
  }

  // ===============================
  // DELETE DOCUMENT
  // ===============================
  static Future<Map<String, dynamic>> deleteDocument({
    required String documentId,
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl$_profileBase/documents/$documentId');

    final response = await http.delete(
      uri,
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    final decoded = json.decode(response.body);

    if (response.statusCode == 200) {
      return {
        'success': true,
        'data': decoded['data'] ?? decoded,
      };
    }

    throw Exception(decoded['message'] ?? 'Lỗi xoá tài liệu');
  }

}
