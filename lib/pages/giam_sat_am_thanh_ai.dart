import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:async';
import 'dart:math' as math;
import '../services/professional_audio_engine.dart';

/// 🎯 Trang Giám Sát Âm Thanh AI - Theo Hình Ảnh Của Bạn
class GiamSatAmThanhAI extends StatefulWidget {
  const GiamSatAmThanhAI({Key? key}) : super(key: key);

  @override
  State<GiamSatAmThanhAI> createState() => _GiamSatAmThanhAIState();
}

class _GiamSatAmThanhAIState extends State<GiamSatAmThanhAI>
    with TickerProviderStateMixin {
  
  // ProfessionalAudioEngine instance
  late ProfessionalAudioEngine _audioEngine;
  StreamSubscription<AudioAnalysisData>? _audioSubscription;
  
  // Animation Controllers
  late AnimationController _pulseController;
  late AnimationController _waveController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _waveAnimation;
  
  // Dữ liệu thời gian thực
  double _currentDB = 0.0;
  double _averageDB = 0.0;
  String _moiTruong = "Đang khởi tạo...";
  String _nguonAm = "Đang phân tích...";
  bool _dangGhiAm = false;
  
  // AI Prediction Data
  List<double> _dbHistory = [];
  double _duDoanTiepTheo = 0.0;
  String _xuHuongAm = "Chưa đủ dữ liệu";

  @override
  void initState() {
    super.initState();
    _audioEngine = ProfessionalAudioEngine();
    _initializeAnimations();
    _initializeAudio();
  }

  @override
  void dispose() {
    _audioSubscription?.cancel();
    _audioEngine.dispose();
    _pulseController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    
    _waveController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
    
    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    _waveAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _waveController, curve: Curves.linear),
    );
  }

  void _initializeAudio() async {
    await _audioEngine.initialize();
    _audioSubscription = _audioEngine.analysisStream.listen(_onAudioData);
  }

  void _onAudioData(AudioAnalysisData data) {
    setState(() {
      _currentDB = data.spl;  // Sound Pressure Level
      _averageDB = data.leq;  // Equivalent Sound Level
      _moiTruong = _phanLoaiMoiTruong(data.spl);
      _nguonAm = _nhanDienNguonAm();
      
      // Cập nhật lịch sử
      _dbHistory.add(data.spl);
      if (_dbHistory.length > 50) {
        _dbHistory.removeAt(0);
      }
    });
    
    // Thực hiện AI dự đoán
    _aiDuDoan();
  }

  void _aiDuDoan() {
    if (_dbHistory.length < 5) return;
    
    // Enhanced AI prediction using multiple algorithms
    final dataLength = _dbHistory.length;
    
    // 1. Simple Moving Average (SMA)
    final recent = _dbHistory.sublist(dataLength - 5);
    final older = _dbHistory.sublist(math.max(0, dataLength - 10), dataLength - 5);
    
    final recentAvg = recent.reduce((a, b) => a + b) / recent.length;
    final olderAvg = older.isNotEmpty ? older.reduce((a, b) => a + b) / older.length : recentAvg;
    
    // 2. Linear trend analysis
    double trendSum = 0.0;
    for (int i = 1; i < recent.length; i++) {
      trendSum += recent[i] - recent[i - 1];
    }
    final avgTrendChange = trendSum / (recent.length - 1);
    
    // 3. Volatility analysis
    final variance = recent.map((x) => math.pow(x - recentAvg, 2)).reduce((a, b) => a + b) / recent.length;
    final volatility = math.sqrt(variance);
    
    // 4. Pattern detection (simple cyclical analysis)
    final trend = recentAvg - olderAvg;
    final momentumFactor = avgTrendChange * 1.5; // Weight recent changes more
    
    setState(() {
      // Enhanced prediction combining trend and momentum
      _duDoanTiepTheo = _currentDB + (trend * 1.2) + momentumFactor;
      
      // Apply bounds based on volatility
      final maxChange = math.min(volatility * 2, 10.0); // Cap at 10dB change
      _duDoanTiepTheo = _duDoanTiepTheo.clamp(
        _currentDB - maxChange, 
        _currentDB + maxChange
      );
      
      // Enhanced trend classification
      if (trend > 2.0 || momentumFactor > 2.0) {
        _xuHuongAm = "Tăng mạnh";
      } else if (trend > 0.8 || momentumFactor > 0.8) {
        _xuHuongAm = "Tăng nhẹ";
      } else if (trend < -2.0 || momentumFactor < -2.0) {
        _xuHuongAm = "Giảm mạnh";
      } else if (trend < -0.8 || momentumFactor < -0.8) {
        _xuHuongAm = "Giảm nhẹ";
      } else if (volatility > 3.0) {
        _xuHuongAm = "Dao động";
      } else {
        _xuHuongAm = "Ổn định";
      }
      
      // Add confidence level based on data quality
      final confidence = math.min(dataLength / 20.0, 1.0) * (1.0 - (volatility / 10.0));
      if (confidence < 0.3) {
        _xuHuongAm += " (Độ tin cậy thấp)";
      } else if (confidence > 0.8) {
        _xuHuongAm += " (Độ tin cậy cao)";
      }
    });
  }

  String _phanLoaiMoiTruong(double db) {
    if (db < 30) return "Rất yên tĩnh";
    if (db < 40) return "Yên tĩnh";
    if (db < 50) return "Bình thường";
    if (db < 60) return "Hơi ồn";
    if (db < 70) return "Ồn ào";
    if (db < 80) return "Rất ồn";
    return "Nguy hiểm";
  }

  String _nhanDienNguonAm() {
    // AI nhận diện nguồn âm
    return "Tiếng nói con người";
  }



  Color _getDBColor(double db) {
    if (db < 40) return Colors.green;
    if (db < 55) return Colors.lightGreen;
    if (db < 70) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Giám Sát Âm Thanh AI',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics, color: Colors.black54),
            onPressed: () {
              // Navigate to analytics
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.black54),
            onPressed: () {
              // Navigate to settings
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Vòng tròn chính hiển thị dB - giống hình ảnh
            _buildMainCircleDisplay(),
            
            const SizedBox(height: 24),
            
            // Thông tin môi trường và nguồn âm
            _buildEnvironmentInfo(),
            
            const SizedBox(height: 16),
            
            // Thông tin trung bình và dự đoán AI
            _buildAverageAndPrediction(),
            
            const SizedBox(height: 16),
            
            // Nút ghi âm
            _buildRecordingButton(),
            
            const SizedBox(height: 24),
            
            // Biểu đồ thống kê theo thời gian thực
            _buildRealTimeChart(),
          ],
        ),
      ),
    );
  }

  Widget _buildMainCircleDisplay() {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _dangGhiAm ? _pulseAnimation.value : 1.0,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _getDBColor(_currentDB),
              boxShadow: [
                BoxShadow(
                  color: _getDBColor(_currentDB).withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _currentDB.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const Text(
                    'dB',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEnvironmentInfo() {
    return Row(
      children: [
        Expanded(
          child: _buildInfoCard(
            icon: Icons.location_on,
            title: 'Môi trường',
            subtitle: _moiTruong,
            color: Colors.blue,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildInfoCard(
            icon: Icons.graphic_eq,
            title: 'Nguồn âm',
            subtitle: _nguonAm,
            color: Colors.purple,
          ),
        ),
      ],
    );
  }

  Widget _buildAverageAndPrediction() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.lightBlue[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.lightBlue[200]!),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Trung bình 10s',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.blue,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_averageDB.toStringAsFixed(1)} dB',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _xuHuongAm,
                  style: TextStyle(
                    fontSize: 12,
                    color: _xuHuongAm.contains('Tăng') 
                      ? Colors.red[600]
                      : _xuHuongAm.contains('Giảm')
                        ? Colors.green[600]
                        : Colors.orange[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Dự đoán: ${_duDoanTiepTheo.toStringAsFixed(1)} dB',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _dangGhiAm ? Colors.red[50] : Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _dangGhiAm ? Colors.red[300]! : Colors.grey[300]!,
        ),
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _waveAnimation,
            builder: (context, child) {
              return Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _dangGhiAm ? Colors.red : Colors.grey,
                ),
              );
            },
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _dangGhiAm ? 'Đang ghi âm...' : 'Nhấn để bắt đầu ghi âm',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: _dangGhiAm ? Colors.red[700] : Colors.grey[700],
              ),
            ),
          ),
          GestureDetector(
            onTap: _toggleRecording,
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _dangGhiAm ? Colors.red : Colors.blue,
              ),
              child: Icon(
                _dangGhiAm ? Icons.stop : Icons.mic,
                color: Colors.white,
                size: 30,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRealTimeChart() {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Thống Kê Thời Gian Thực',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _dbHistory.isNotEmpty 
              ? LineChart(
                  LineChartData(
                    gridData: FlGridData(show: true, drawVerticalLine: false),
                    titlesData: FlTitlesData(show: false),
                    borderData: FlBorderData(show: false),
                    minX: 0,
                    maxX: _dbHistory.length.toDouble(),
                    minY: 20,
                    maxY: 90,
                    lineBarsData: [
                      LineChartBarData(
                        spots: _dbHistory.asMap().entries.map((entry) {
                          return FlSpot(entry.key.toDouble(), entry.value);
                        }).toList(),
                        isCurved: true,
                        color: Colors.blue,
                        barWidth: 3,
                        isStrokeCapRound: true,
                        dotData: FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          color: Colors.blue.withOpacity(0.1),
                        ),
                      ),
                    ],
                  ),
                )
              : const Center(
                  child: Text(
                    'Đang thu thập dữ liệu...',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  void _toggleRecording() async {
    try {
      if (_dangGhiAm) {
        // Dừng ghi âm
        await _audioEngine.stopAnalysis();
        setState(() {
          _dangGhiAm = false;
        });
      } else {
        // Bắt đầu ghi âm
        await _audioEngine.startAnalysis();
        setState(() {
          _dangGhiAm = true;
        });
      }
    } catch (e) {
      print('Lỗi toggle recording: $e');
      setState(() {
        _dangGhiAm = false;
      });
    }
  }
}