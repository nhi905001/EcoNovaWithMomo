// lib/presentation/widgets/user/search/search_header.dart
import 'dart:io';
import 'package:eco_nova_app/services/ai_classifier_service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_theme.dart';

class SearchHeader extends StatefulWidget {
  final String initialQuery;
  final Function(String) onSearch;
  final Function(String)? onImageSearchResult;
  final VoidCallback onFilter;

  const SearchHeader({
    Key? key,
    this.initialQuery = '',
    required this.onSearch,
    this.onImageSearchResult,
    required this.onFilter,
  }) : super(key: key);

  @override
  State<SearchHeader> createState() => _SearchHeaderState();
}

class _SearchHeaderState extends State<SearchHeader> {
  late TextEditingController _controller;
  bool _isServerHealthy = false;
  bool _isCheckingHealth = true;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
    _checkServerHealth();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _checkServerHealth() async {
    setState(() => _isCheckingHealth = true);
    
    try {
      final isHealthy = await AIApiService.checkHealth();
      
      if (mounted) {
        setState(() {
          _isServerHealthy = isHealthy;
          _isCheckingHealth = false;
        });
        
        if (isHealthy) {
          print('✅ AI Server online');
        } else {
          print('⚠️ AI Server offline');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isServerHealthy = false;
          _isCheckingHealth = false;
        });
      }
      print('⚠️ Cannot reach AI server: $e');
    }
  }

  Future<void> _handleImageSearch() async {
    if (!_isServerHealthy) {
      _showSnackBar(
        '⚠️ AI Server đang offline.\n\nKiểm tra:\n1. Server đã chạy?\n2. Cùng WiFi?\n3. IP đúng trong ai_api_service.dart?',
        Colors.orange,
      );
      return;
    }

    // Show image source selection
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _ImageSourceSelector(),
    );

    if (source == null) return;

    // Pick image
    final ImagePicker picker = ImagePicker();
    
    try {
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (image == null) return;

      // Show loading
      _showLoadingDialog();

      // Call backend API
      final result = await AIApiService.classifyImage(File(image.path));
      
      // Close loading
      if (mounted) Navigator.pop(context);

      // Show result
      _showAIResultDialog(result);
      
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _showSnackBar('❌ Lỗi: $e', Colors.red);
    }
  }

  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text('🤖 AI đang phân tích...', style: AppTheme.bodyMedium),
              const SizedBox(height: 8),
              Text(
                'Đang gửi ảnh lên server...',
                style: AppTheme.bodySmall.copyWith(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAIResultDialog(ClassificationResult result) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green[600]),
            const SizedBox(width: 8),
            const Text('✨ Kết quả AI'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Performance info
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.speed, size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      '⚡ ${result.inferenceTimeMs}ms',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              
              // Top result
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primary.withOpacity(0.1),
                      AppTheme.primary.withOpacity(0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.primary.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🎯 Nhận diện:',
                      style: AppTheme.bodySmall.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            result.topLabel,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${(result.topConfidence * 100).toStringAsFixed(1)}%',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Other results
              if (result.predictions.length > 1) ...[
                const SizedBox(height: 16),
                Text(
                  'Các khả năng khác:',
                  style: AppTheme.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 8),
                ...result.predictions.skip(1).map((pred) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(pred.label, style: AppTheme.bodyMedium),
                      Text(
                        pred.confidencePercent,
                        style: AppTheme.bodySmall.copyWith(
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )),
              ],
              
              // Feedback button
              const SizedBox(height: 12),
              Center(
                child: TextButton.icon(
                  onPressed: () => _showFeedbackDialog(result),
                  icon: const Icon(Icons.feedback_outlined, size: 16),
                  label: const Text(
                    'Kết quả không đúng?',
                    style: TextStyle(fontSize: 12),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey[600],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _controller.text = result.topLabel;
              widget.onSearch(result.topLabel);
              if (widget.onImageSearchResult != null) {
                widget.onImageSearchResult!(result.topLabel);
              }
            },
            icon: const Icon(Icons.search, size: 18),
            label: const Text('Tìm kiếm'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  void _showFeedbackDialog(ClassificationResult result) {
    Navigator.pop(context); // Close result dialog
    
    final TextEditingController feedbackController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('📝 Gửi phản hồi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'AI nhận diện: "${result.topLabel}"',
              style: AppTheme.bodyMedium.copyWith(
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: feedbackController,
              decoration: const InputDecoration(
                labelText: 'Đúng ra là gì?',
                border: OutlineInputBorder(),
                hintText: 'VD: Cà chua cherry',
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              final correctLabel = feedbackController.text.trim();
              if (correctLabel.isNotEmpty) {
                await AIApiService.submitFeedback(
                  predictedLabel: result.topLabel,
                  correctLabel: correctLabel,
                  confidence: result.topConfidence,
                );
                
                if (mounted) {
                  Navigator.pop(context);
                  _showSnackBar(
                    '✅ Cảm ơn! AI sẽ học tốt hơn từ phản hồi của bạn.',
                    Colors.green,
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Gửi'),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Back button
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          
          // Search field
          Expanded(
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: AppTheme.cardBackground,
                borderRadius: BorderRadius.circular(21),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 12),
                  const Icon(Icons.search, size: 20, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: 'Tìm kiếm sản phẩm...',
                        hintStyle: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 14,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onSubmitted: widget.onSearch,
                    ),
                  ),
                  
                  // Clear button
                  if (_controller.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _controller.clear();
                        widget.onSearch('');
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  
                  // AI Image Search Button
                  Container(
                    margin: const EdgeInsets.only(left: 4, right: 4),
                    decoration: BoxDecoration(
                      color: _isServerHealthy 
                          ? AppTheme.primary.withOpacity(0.15)
                          : Colors.grey[200],
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Stack(
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.image_search,
                            color: _isServerHealthy 
                                ? AppTheme.primary 
                                : Colors.grey,
                            size: 20,
                          ),
                          onPressed: _isServerHealthy ? _handleImageSearch : _checkServerHealth,
                          tooltip: _isServerHealthy 
                              ? '🤖 Tìm kiếm bằng AI'
                              : 'AI Server offline - Tap để thử lại',
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                        ),
                        
                        // Loading indicator
                        if (_isCheckingHealth)
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.7),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Center(
                                child: SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.primary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        
                        // Status dot
                        if (!_isCheckingHealth)
                          Positioned(
                            right: 2,
                            top: 2,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: _isServerHealthy ? Colors.green : Colors.red,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 1.5),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Filter button
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: widget.onFilter,
          ),
        ],
      ),
    );
  }
}

// Image Source Selector Bottom Sheet
class _ImageSourceSelector extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: AppTheme.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('🤖 AI Image Search', style: AppTheme.heading3),
                    const SizedBox(height: 4),
                    Text(
                      'Chụp hoặc chọn ảnh để AI nhận diện',
                      style: AppTheme.bodySmall.copyWith(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // Camera option
          _SourceOption(
            icon: Icons.camera_alt,
            iconColor: Colors.blue,
            title: 'Chụp ảnh',
            subtitle: 'Sử dụng camera',
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          
          const SizedBox(height: 12),
          
          // Gallery option
          _SourceOption(
            icon: Icons.photo_library,
            iconColor: Colors.green,
            title: 'Chọn từ thư viện',
            subtitle: 'Chọn ảnh có sẵn',
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
          
          const SizedBox(height: 16),
          
          // Cancel button
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
        ],
      ),
    );
  }
}

class _SourceOption extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SourceOption({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTheme.bodySmall.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }
}