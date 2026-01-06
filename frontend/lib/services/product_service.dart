import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../config/config.dart';

class ProductService {
  static const String _host = Config.host;
  static const int _port = Config.port;

  static Uri _buildUri(String path, [Map<String, dynamic>? queryParams]) {
    return Uri(
      scheme: 'http',
      host: _host,
      port: _port,
      path: path,
      queryParameters: queryParams,
    );
  }

  static Map<String, String> _getHeaders({String? token}) {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // ============ PUBLIC PRODUCT APIs ============

  static Future<Map<String, dynamic>> getProductDetail(String productId) async {
    try {
      final uri = _buildUri('/api/products/$productId');
      final response =
          await http.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['data'];
      } else {
        throw Exception(
            json.decode(response.body)['message'] ?? 'Failed to load product');
      }
    } catch (e) {
      print('Get product detail error: $e');
      throw Exception('Không thể tải thông tin sản phẩm');
    }
  }

  // static Future<Map<String, dynamic>> getProducts({
  //   int page = 1,
  //   int limit = 20,
  //   String? category,
  //   String? search,
  //   double? minPrice,
  //   double? maxPrice,
  //   bool? isOrganic,
  //   String? badges,
  //   String sort = '-createdAt',
  // }) async {
  //   try {
  //     final queryParams = <String, dynamic>{
  //       'page': page.toString(),
  //       'limit': limit.toString(),
  //       'sort': sort,
  //     };

  //     if (category != null) queryParams['category'] = category;
  //     if (search != null) queryParams['search'] = search;
  //     if (minPrice != null) queryParams['minPrice'] = minPrice.toString();
  //     if (maxPrice != null) queryParams['maxPrice'] = maxPrice.toString();
  //     if (isOrganic != null) queryParams['isOrganic'] = isOrganic.toString();
  //     if (badges != null) queryParams['badges'] = badges;

  //     final uri = _buildUri('/api/products', queryParams);
  //     final response = await http.get(uri, headers: {'Content-Type': 'application/json'});

  //     if (response.statusCode == 200) {
  //       return json.decode(response.body)['data'];
  //     } else {
  //       throw Exception('Failed to load products');
  //     }
  //   } catch (e) {
  //     print('Get products error: $e');
  //     throw Exception('Không thể tải danh sách sản phẩm');
  //   }
  // }
  static Future<Map<String, dynamic>> getProducts({
    int page = 1,
    int limit = 20,
    String? category,
    String? search,
    double? minPrice,
    double? maxPrice,
    bool? isOrganic,
    String? badges,
    String sort = '-createdAt',
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page.toString(),
        'limit': limit.toString(),
        'sort': sort,
      };

      if (category != null) queryParams['category'] = category;
      if (search != null) queryParams['search'] = search;
      if (minPrice != null) queryParams['minPrice'] = minPrice.toString();
      if (maxPrice != null) queryParams['maxPrice'] = maxPrice.toString();
      if (isOrganic != null) queryParams['isOrganic'] = isOrganic.toString();
      if (badges != null) queryParams['badges'] = badges;

      final uri = _buildUri('/api/products', queryParams);
      final response = await http.get(uri, headers: _getHeaders());

      if (response.statusCode == 200) {
        return json.decode(response.body)['data'];
      }
      throw Exception('Không thể tải danh sách sản phẩm');
    } catch (e) {
      throw Exception('Lỗi kết nối: $e');
    }
  }

  // Chi tiết sản phẩm
  // static Future<Map<String, dynamic>> getProductDetail(String productId) async {
  //   try {
  //     final uri = _buildUri('/api/products/$productId');
  //     final response = await http.get(uri, headers: _getHeaders());

  //     if (response.statusCode == 200) {
  //       return json.decode(response.body)['data'];
  //     }
  //     throw Exception(json.decode(response.body)['message'] ?? 'Lỗi tải chi tiết');
  //   } catch (e) {
  //     throw Exception('Không thể tải thông tin sản phẩm');
  //   }
  // }

  // Sản phẩm liên quan
  static Future<List<dynamic>> getRelatedProducts(String productId,
      {int limit = 6}) async {
    try {
      final uri = _buildUri(
          '/api/products/related/$productId', {'limit': limit.toString()});
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['data']?['relatedProducts'] ?? [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // Gợi ý tìm kiếm
  static Future<List<dynamic>> getSearchSuggestions(String query) async {
    try {
      final uri =
          _buildUri('/api/buyer/products/suggestions', {'query': query});
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['data']?['suggestions'] ?? [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // Sản phẩm theo danh mục
  static Future<Map<String, dynamic>> getProductsByCategory(String categoryId,
      {int page = 1, int limit = 20}) async {
    try {
      final uri = _buildUri('/api/buyer/products/category/$categoryId', {
        'page': page.toString(),
        'limit': limit.toString(),
      });
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        return json.decode(response.body)['data'];
      }
      throw Exception('Lỗi tải sản phẩm theo danh mục');
    } catch (e) {
      throw Exception('Không thể tải sản phẩm');
    }
  }

  // Sản phẩm nổi bật
  static Future<List<dynamic>> getFeaturedProducts() async {
    try {
      final uri = _buildUri('/api/products/featured');
      final response = await http.get(uri, headers: _getHeaders());

      if (response.statusCode == 200) {
        return json.decode(response.body)['data']['products'];
      }
      return [];
    } catch (e) {
      return [];
    }
  }
  // static Future<List<dynamic>> getProductsByCategory(String categoryId, {int page = 1, int limit = 20}) async {
  //   try {
  //     final uri = _buildUri('/api/products/category/$categoryId', {
  //       'page': page.toString(),
  //       'limit': limit.toString(),
  //     });
  //     final response = await http.get(uri);

  //     if (response.statusCode == 200) {
  //       final data = json.decode(response.body)['data'];
  //       return data['products'];
  //     } else {
  //       throw Exception('Failed to load products by category');
  //     }
  //   } catch (e) {
  //     print('Get products by category error: $e');
  //     throw Exception('Không thể tải sản phẩm');
  //   }
  // }

  // static Future<List<dynamic>> getFeaturedProducts() async {
  //   try {
  //     final uri = _buildUri('/api/products/featured');
  //     final headers = {'Content-Type': 'application/json'};
  //     final response = await http.get(uri, headers: headers);

  //     if (response.statusCode == 200) {
  //       final data = json.decode(response.body)['data'];
  //       return data['products'];
  //     } else {
  //       throw Exception('Failed to load featured products');
  //     }
  //   } catch (e) {
  //     print('Get featured products error: $e');
  //     throw Exception('Không thể tải sản phẩm nổi bật');
  //   }
  // }

  // static Future<List<dynamic>> getRelatedProducts(String productId) async {
  //   try {
  //     final uri = _buildUri('/api/products/related/$productId');
  //     final response = await http.get(uri);

  //     if (response.statusCode == 200) {
  //       final data = json.decode(response.body)['data'];
  //       return data['relatedProducts'];
  //     } else {
  //       throw Exception('Failed to load related products');
  //     }
  //   } catch (e) {
  //     print('Get related products error: $e');
  //     throw Exception('Không thể tải sản phẩm liên quan');
  //   }
  // }

  // ============ SELLER PRODUCT APIs ============

  // Lấy danh sách sản phẩm của seller
  static Future<Map<String, dynamic>> getSellerProducts({
    required String token,
    int page = 1,
    int limit = 20,
    String? search,
    String? category,
    String? status,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page.toString(),
        'limit': limit.toString(),
      };

      if (search != null && search.isNotEmpty) queryParams['search'] = search;
      if (category != null) queryParams['category'] = category;
      if (status != null) queryParams['status'] = status;

      final uri = _buildUri('/api/seller/products', queryParams);
      final response = await http.get(uri, headers: _getHeaders(token: token));

      if (response.statusCode == 200) {
        return json.decode(response.body)['data'];
      } else {
        final error = json.decode(response.body);
        throw Exception(error['message'] ?? 'Failed to load seller products');
      }
    } catch (e) {
      print('Get seller products error: $e');
      throw Exception('Không thể tải danh sách sản phẩm');
    }
  }

  // Tạo sản phẩm mới (với upload ảnh tùy chọn)
  static Future<Map<String, dynamic>> createProduct({
    required Map<String, dynamic> productData,
    List<File>? imageFiles,
    required String token,
  }) async {
    try {
      final uri = _buildUri('/api/seller/products');
      var request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $token';

      // 1. Xử lý các trường văn bản cơ bản
      productData.forEach((key, value) {
        if (key != 'nutritionInfo' && key != 'badges') {
          if (value != null) request.fields[key] = value.toString();
        }
      });

      // 2. Xử lý Badges (Chuyển mảng thành chuỗi cách nhau bởi dấu phẩy)
      if (productData['badges'] != null && productData['badges'] is List) {
        request.fields['badges'] = (productData['badges'] as List).join(',');
      }

      // 3. Xử lý NutritionInfo (Gửi các trường phẳng ra ngoài để Backend dễ nhận)
      if (productData['nutritionInfo'] != null) {
        final nutrition = productData['nutritionInfo'] as Map<String, dynamic>;
        nutrition.forEach((key, value) {
          request.fields[key] = value.toString();
        });
      }

      // 4. Thêm ảnh
      if (imageFiles != null && imageFiles.isNotEmpty) {
        for (var file in imageFiles) {
          final multipartFile = await http.MultipartFile.fromPath(
            'images', // Phải khớp với productUpload.array('images')
            file.path,
            contentType: MediaType('image', 'jpeg'),
          );
          request.files.add(multipartFile);
        }
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        final errorBody = json.decode(response.body);
        throw Exception(errorBody['message'] ?? 'Lỗi khi tạo sản phẩm');
      }
    } catch (e) {
      print('Create product error: $e');
      rethrow;
    }
  }

  // Cập nhật sản phẩm - KHÔNG dùng multipart, chỉ gửi JSON
  static Future<Map<String, dynamic>> updateProduct({
    required String productId,
    required Map<String, dynamic> productData,
    required String token,
  }) async {
    try {
      final uri = _buildUri('/api/seller/products/$productId');

      print('Updating product $productId with data: $productData');

      final response = await http.put(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(productData),
      );

      print('Update product response status: ${response.statusCode}');
      print('Update product response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {'success': true, 'data': data['data']};
      } else {
        final errorBody = json.decode(response.body);
        throw Exception(errorBody['message'] ?? 'Failed to update product');
      }
    } catch (e) {
      print('Update product error: $e');
      throw Exception('Không thể cập nhật sản phẩm: ${e.toString()}');
    }
  }

  // Upload ảnh riêng cho sản phẩm (dùng khi cần thêm ảnh mới)
  static Future<String> uploadProductImage({
    required File imageFile,
    required String token,
  }) async {
    try {
      final uri = _buildUri('/api/seller/products/upload-product');
      var request = http.MultipartRequest('POST', uri);

      request.headers['Authorization'] = 'Bearer $token';

      final multipartFile = await http.MultipartFile.fromPath(
        'icon',
        imageFile.path,
        contentType: MediaType('image', 'jpeg'),
      );
      request.files.add(multipartFile);

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['url'];
      } else {
        throw Exception('Failed to upload image');
      }
    } catch (e) {
      print('Upload image error: $e');
      throw Exception('Không thể upload ảnh');
    }
  }

  // Xóa sản phẩm
  static Future<Map<String, dynamic>> deleteProduct({
    required String productId,
    required String token,
  }) async {
    try {
      final uri = _buildUri('/api/seller/products/$productId');

      print('Deleting product: $productId');

      final response = await http.delete(
        uri,
        headers: _getHeaders(token: token),
      );

      print('Delete product response status: ${response.statusCode}');
      print('Delete product response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 204) {
        return {'success': true, 'message': 'Product deleted successfully'};
      } else {
        final errorBody = json.decode(response.body);
        throw Exception(errorBody['message'] ?? 'Failed to delete product');
      }
    } catch (e) {
      print('Delete product error: $e');
      throw Exception('Không thể xóa sản phẩm: ${e.toString()}');
    }
  }
}
