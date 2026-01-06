import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;

class AIApiService {
  static const String baseUrl = 'http://192.168.145.106:8000';

  static Future<bool> checkHealth() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['status'] == 'healthy';
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<ClassificationResult> classifyImage(File imageFile) async {
    try {
      final uri = Uri.parse('$baseUrl/api/classify');
      final request = http.MultipartRequest('POST', uri);

      request.files.add(
        await http.MultipartFile.fromPath('file', imageFile.path),
      );

      final streamedResponse =
          await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return ClassificationResult.fromJson(data);
        } else {
          throw Exception(data['error'] ?? 'Phân tích thất bại');
        }
      } else {
        throw Exception('Lỗi server: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  static Future<void> submitFeedback({
    required String predictedLabel,
    required String correctLabel,
    required double confidence,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/feedback'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'predicted_label': predictedLabel,
          'correct_label': correctLabel,
          'confidence': confidence,
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );
      if (response.statusCode != 200) {
        throw Exception('Feedback thất bại');
      }
    } catch (e) {
      rethrow;
    }
  }
}

class ClassificationResult {
  final bool success;
  final String productLabel;           // ← Đổi từ topLabel
  final double? confidence;            // ← Nullable vì có thể không có freshness
  final String? freshness;             // ← Nullable, chỉ có với thịt/cá
  final bool? isFresh;                 // ← Nullable, chỉ có với thịt/cá
  final int inferenceTimeMs;

  ClassificationResult({
    required this.success,
    required this.productLabel,
    this.confidence,
    this.freshness,
    this.isFresh,
    required this.inferenceTimeMs,
  });

  factory ClassificationResult.fromJson(Map<String, dynamic> json) {
    return ClassificationResult(
      success: json['success'] ?? false,
      productLabel: json['product_label'] ?? 'Unknown',
      confidence: json['confidence'] != null 
          ? (json['confidence'] as num).toDouble() 
          : null,
      freshness: json['freshness'],
      isFresh: json['is_fresh'],
      inferenceTimeMs: json['inference_time_ms'] ?? 0,
    );
  }

  // Getter để compatibility với code cũ
  String get topLabel => productLabel;
  double get topConfidence => confidence ?? 0.0;
  
  // Fake predictions list để compatibility với UI cũ
  List<Prediction> get predictions => [
    Prediction(
      label: productLabel,
      confidence: confidence ?? 0.0,
      confidencePercent: confidence != null 
          ? '${(confidence! * 100).toStringAsFixed(1)}%' 
          : '0%',
    ),
  ];

  @override
  String toString() =>
      'Product: $productLabel${freshness != null ? ", Freshness: $freshness" : ""}';
}

class Prediction {
  final String label;
  final double confidence;
  final String confidencePercent;

  Prediction({
    required this.label,
    required this.confidence,
    required this.confidencePercent,
  });

  factory Prediction.fromJson(Map<String, dynamic> json) {
    return Prediction(
      label: json['label'] ?? '',
      confidence: (json['confidence'] ?? 0.0).toDouble(),
      confidencePercent: json['confidence_percent'] ?? '0%',
    );
  }
}