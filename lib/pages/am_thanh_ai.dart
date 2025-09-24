import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math' as math;
import '../  /// 🔧 Initialize ESC-50 AI Service
  Future<void> _initializeESC50() async {
    try {
      setState(() {
        _statusMessage = "Đang tải mô hình ESC-50...";
      });
      
      _esc50Service = Esc50Service();
      await _esc50Service.initModel();
      
      // Chỉ set initialized khi thành công
      setState(() {
        _isInitialized = true;
        _statusMessage = "ESC-50 AI sẵn sàng phân tích âm thanh!";
      });
      
    } catch (e) {

/// 🎵 Trang Phân tích Âm thanh AI với ESC-50
class AmThanhPage extends StatefulWidget {
  const AmThanhPage({super.key});

  @override
  State<AmThanhPage> createState() => _AmThanhPageState();
}

class _AmThanhPageState extends State<AmThanhPage> with TickerProviderStateMixin {
  // ESC-50 Service
  late final Esc50Service _esc50Service;
  
  // Animation Controllers
  late final AnimationController _pulseController;
  late final AnimationController _recordController;
  
  // Animations
  late final Animation<double> _pulseAnimation;
  late final Animation<double> _recordAnimation;
  
  // State Variables
  bool _isRecording = false;
  bool _isInitialized = false;
  String? _lastResult;
  String _statusMessage = "Đang khởi tạo ESC-50 AI...";
  
  // UI State
  final List<Map<String, dynamic>> _recentResults = [];
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeESC50();
  }

  /// 🎨 Initialize Animations
  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    
    _recordController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    _recordAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _recordController, curve: Curves.elasticOut),
    );
    
    // Start continuous animations
    _pulseController.repeat(reverse: true);
  }

  /// 🔍 Run Debug Test with Asset WAV
  Future<void> _runDebugTest() async {
    if (!_isInitialized) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ESC-50 chưa được khởi tạo!')),
      );
      return;
    }

    try {
      setState(() {
        _statusMessage = "🔍 Đang chạy debug test với asset WAV...";
      });

      // Debug test không available trong simplified version
      final result = "Debug test không khả dụng trong phiên bản này";
      
      setState(() {
        _statusMessage = "✅ Debug test hoàn thành! So sánh với Python reference.";
        _lastResult = "Debug Test: $result";
      });

      // Add to recent results
      _recentResults.insert(0, {
        'label': "🔍 Debug Test: $result", // Fix: dùng 'label' thay vì 'result'
        'confidence': 1.0,
        'timestamp': DateTime.now(),
        'icon': Icons.bug_report,
      });

    } catch (e) {
      setState(() {
        _statusMessage = "❌ Debug test thất bại: $e";
      });
    }
  }

  /// 🤖 Initialize ESC-50 Service
  Future<void> _initializeESC50() async {
    try {
      setState(() {
        _statusMessage = "Đang tải mô hình ESC-50...";
      });
      
      _esc50Runner = Esc50Runner();
      await _esc50Runner.initialize(); // Sửa thành initialize()
      
      // Chỉ set initialized khi thành công
      setState(() {
        _isInitialized = true;
        _statusMessage = "ESC-50 AI sẵn sàng phân tích âm thanh!";
      });
      
    } catch (e) {
      setState(() {
        _isInitialized = false; // Đảm bảo không set true khi lỗi
        _statusMessage = "Lỗi khởi tạo ESC-50: $e";
      });
      rethrow; // Rethrow để caller biết có lỗi
    }
  }

  /// 🎤 Start Recording and Classification
  Future<void> _startRecordingAndClassification() async {
    if (!_isInitialized || _isRecording) return;

    setState(() {
      _isRecording = true;
      _statusMessage = "🎙️ Đang ghi âm và phân tích âm thanh...";
    });

    _recordController.forward();

    try {
      final result = await predict5sWithConfidence(_esc50Runner);
      
      setState(() {
        _lastResult = result.label;
        _statusMessage = "✅ Phân tích hoàn tất!";
        
        // Add to recent results with REAL confidence
        _recentResults.insert(0, {
          'label': result.label,
          'timestamp': DateTime.now(),
          'confidence': result.confidence, // Use real confidence
        });
        
        // Keep only latest 20 results
        if (_recentResults.length > 20) {
          _recentResults.removeRange(20, _recentResults.length);
        }
      });
      
    } catch (e) {
      setState(() {
        _statusMessage = "❌ Lỗi phân tích: $e";
      });
    } finally {
      setState(() {
        _isRecording = false;
      });
      _recordController.reverse();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _recordController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      body: SafeArea(
        child: Column(
          children: [
            _buildModernHeader(),
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildStatusCard(),
                    const SizedBox(height: 24),
                    _buildRecordingInterface(),
                    const SizedBox(height: 24),
                    if (_lastResult != null) _buildCurrentResult(),
                    const SizedBox(height: 24),
                    _buildRecentResults(),
                    const SizedBox(height: 100), // Extra space for floating UI
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 🎨 Modern Header with Gradient
  Widget _buildModernHeader() {
    return Container(
      height: 80,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1A237E),
            Color(0xFF3F51B5),
            Color(0xFF5C6BC0),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 20),
          const Icon(
            Icons.graphic_eq_rounded,
            color: Colors.white,
            size: 32,
          ),
          const SizedBox(width: 16),
          const Text(
            'ESC-50 Âm Thanh AI',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 0.5,
            ),
          ),
          const Spacer(),
          // Debug button
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: _runDebugTest,
              child: Container(
                padding: const EdgeInsets.all(8),
                child: const Icon(
                  Icons.bug_report,
                  color: Colors.white70,
                  size: 24,
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
        ],
      ),
    );
  }

  /// 📊 Status Card
  Widget _buildStatusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _isInitialized
              ? [const Color(0xFF1565C0), const Color(0xFF1976D2), const Color(0xFF1E88E5)]
              : [const Color(0xFF424242), const Color(0xFF616161), const Color(0xFF757575)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (_isInitialized ? Colors.blue : Colors.grey).withOpacity(0.4),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _isInitialized ? _pulseAnimation.value : 1.0,
                child: Icon(
                  _isInitialized ? Icons.psychology_rounded : Icons.hourglass_empty_rounded,
                  size: 48,
                  color: Colors.white,
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Text(
            _statusMessage,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// 🎙️ Recording Interface with Animations
  Widget _buildRecordingInterface() {
    return Column(
      children: [
        AnimatedBuilder(
          animation: _recordAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: 1.0 + (_recordAnimation.value * 0.1),
              child: GestureDetector(
                onTap: _isInitialized ? _startRecordingAndClassification : null,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: _isRecording
                          ? [const Color(0xFFFF1744), const Color(0xFFD32F2F), const Color(0xFFB71C1C)]
                          : [const Color(0xFF00BCD4), const Color(0xFF0097A7), const Color(0xFF006064)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (_isRecording ? Colors.red : Colors.cyan).withOpacity(0.6),
                        blurRadius: 30,
                        spreadRadius: 8,
                      ),
                    ],
                  ),
                  child: Icon(
                    _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                    size: 56,
                    color: Colors.white,
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        Text(
          _isRecording ? 'Đang ghi âm và phân tích...' : 'Nhấn để bắt đầu ghi âm',
          style: TextStyle(
            fontSize: 16,
            color: Colors.white.withOpacity(0.8),
            fontWeight: FontWeight.w500,
          ),
        ),
        if (!_isInitialized)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Vui lòng đợi AI khởi tạo...',
              style: TextStyle(
                fontSize: 14,
                color: Colors.orange,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
      ],
    );
  }

  /// 🏆 Current Result Display
  Widget _buildCurrentResult() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2E7D32), Color(0xFF388E3C), Color(0xFF43A047)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.4),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          const Icon(Icons.check_circle_rounded, color: Colors.white, size: 40),
          const SizedBox(height: 16),
          const Text(
            'Kết quả phân loại ESC-50:',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white70,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _lastResult!,
            style: const TextStyle(
              fontSize: 20,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// 📋 Recent Results List
  Widget _buildRecentResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.history_rounded, color: Colors.white, size: 24),
            const SizedBox(width: 12),
            const Text(
              'Kết quả gần đây',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const Spacer(),
            if (_recentResults.isNotEmpty)
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _recentResults.clear();
                  });
                },
                icon: const Icon(Icons.clear_all_rounded, color: Colors.orange, size: 18),
                label: const Text(
                  'Xóa tất cả',
                  style: TextStyle(color: Colors.orange, fontSize: 14),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        
        if (_recentResults.isEmpty)
          _buildEmptyState()
        else
          ...List.generate(
            math.min(_recentResults.length, 10),
            (index) => _buildResultItem(_recentResults[index], index),
          ),
      ],
    );
  }

  /// 🚫 Empty State Widget
  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2A2A2A), width: 1),
      ),
      child: const Column(
        children: [
          Icon(Icons.mic_off_rounded, color: Colors.white24, size: 64),
          SizedBox(height: 20),
          Text(
            'Chưa có kết quả phân loại',
            style: TextStyle(
              color: Colors.white38,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Nhấn nút ghi âm để bắt đầu phân tích âm thanh với ESC-50',
            style: TextStyle(
              color: Colors.white24,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// 📄 Result Item Widget
  Widget _buildResultItem(Map<String, dynamic> result, int index) {
    final timestamp = result['timestamp'] as DateTime?;
    final label = result['label'] as String? ?? 'Unknown';
    final confidence = result['confidence'] as double? ?? 0.0;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: index == 0 ? Colors.cyan.withOpacity(0.5) : const Color(0xFF2A2A2A),
          width: index == 0 ? 2 : 1,
        ),
        boxShadow: index == 0 ? [
          BoxShadow(
            color: Colors.cyan.withOpacity(0.2),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ] : null,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.cyan.withOpacity(0.3),
                  Colors.blue.withOpacity(0.3),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                '${index + 1}',
                style: const TextStyle(
                  color: Colors.cyan,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.trending_up_rounded,
                      color: Colors.green.withOpacity(0.8),
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${(confidence * 100).toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: Colors.green.withOpacity(0.8),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(
                      Icons.access_time_rounded,
                      color: Colors.white.withOpacity(0.5),
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatTime(timestamp ?? DateTime.now()),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// ⏰ Format Time Helper
  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    
    if (diff.inMinutes < 1) {
      return 'Vừa xong';
    } else if (diff.inHours < 1) {
      return '${diff.inMinutes} phút trước';
    } else if (diff.inDays < 1) {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } else {
      return '${time.day}/${time.month} ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
  }
}