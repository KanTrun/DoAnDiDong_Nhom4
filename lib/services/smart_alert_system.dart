import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/services.dart';

/// 🚨 Hệ thống cảnh báo thông minh
class SmartAlertSystem {
  static final SmartAlertSystem _instance = SmartAlertSystem._internal();
  factory SmartAlertSystem() => _instance;
  SmartAlertSystem._internal();

  // Cấu hình cảnh báo
  double _alertThreshold = 70.0;
  bool _vibrationEnabled = true;
  bool _soundEnabled = true;
  bool _isActive = false;

  // Dữ liệu phân tích
  final List<double> _recentLevels = [];
  Timer? _analysisTimer;

  // Stream controllers
  final StreamController<AlertEvent> _alertController = StreamController<AlertEvent>.broadcast();
  Stream<AlertEvent> get alertStream => _alertController.stream;

  /// Khởi tạo hệ thống cảnh báo
  void initialize({
    double threshold = 70.0,
    bool vibration = true,
    bool sound = true,
  }) {
    _alertThreshold = threshold;
    _vibrationEnabled = vibration;
    _soundEnabled = sound;
    _isActive = true;

    // Bắt đầu phân tích định kỳ
    _analysisTimer?.cancel();
    _analysisTimer = Timer.periodic(const Duration(seconds: 2), _analyzePattern);
  }

  /// Cập nhật mức độ âm thanh
  void updateLevel(double dbLevel) {
    if (!_isActive) return;

    _recentLevels.add(dbLevel);
    if (_recentLevels.length > 30) {
      _recentLevels.removeAt(0);
    }

    // Kiểm tra ngưỡng cơ bản
    if (dbLevel > _alertThreshold) {
      _triggerAlert(AlertType.threshold, dbLevel);
    }
  }

  /// Phân tích pattern âm thanh
  void _analyzePattern(Timer timer) {
    if (_recentLevels.length < 10) return;

    final recent = _recentLevels.sublist(_recentLevels.length - 10);
    final average = recent.reduce((a, b) => a + b) / recent.length;
    
    // Phát hiện xu hướng tăng đột ngột
    final trend = _calculateTrend(recent);
    if (trend > 5.0) {
      _triggerAlert(AlertType.suddenIncrease, average);
    }

    // Phát hiện dao động bất thường
    final volatility = _calculateVolatility(recent);
    if (volatility > 8.0) {
      _triggerAlert(AlertType.highVolatility, average);
    }

    // Phát hiện mức độ liên tục cao
    if (average > _alertThreshold * 0.9 && recent.every((level) => level > _alertThreshold * 0.8)) {
      _triggerAlert(AlertType.sustainedHigh, average);
    }
  }

  /// Tính toán xu hướng
  double _calculateTrend(List<double> levels) {
    if (levels.length < 5) return 0.0;
    
    final first = levels.sublist(0, levels.length ~/ 2);
    final second = levels.sublist(levels.length ~/ 2);
    
    final firstAvg = first.reduce((a, b) => a + b) / first.length;
    final secondAvg = second.reduce((a, b) => a + b) / second.length;
    
    return secondAvg - firstAvg;
  }

  /// Tính toán độ dao động
  double _calculateVolatility(List<double> levels) {
    final average = levels.reduce((a, b) => a + b) / levels.length;
    final variance = levels.map((x) => math.pow(x - average, 2)).reduce((a, b) => a + b) / levels.length;
    return math.sqrt(variance);
  }

  /// Kích hoạt cảnh báo
  void _triggerAlert(AlertType type, double level) {
    final alert = AlertEvent(
      type: type,
      level: level,
      timestamp: DateTime.now(),
      message: _getAlertMessage(type, level),
    );

    _alertController.add(alert);

    // Thực hiện cảnh báo vật lý
    if (_vibrationEnabled) {
      HapticFeedback.heavyImpact();
    }

    if (_soundEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  /// Tạo thông điệp cảnh báo
  String _getAlertMessage(AlertType type, double level) {
    switch (type) {
      case AlertType.threshold:
        return 'Mức độ âm thanh vượt ngưỡng: ${level.toStringAsFixed(1)}dB';
      case AlertType.suddenIncrease:
        return 'Phát hiện tăng đột ngột: ${level.toStringAsFixed(1)}dB';
      case AlertType.highVolatility:
        return 'Dao động bất thường: ${level.toStringAsFixed(1)}dB';
      case AlertType.sustainedHigh:
        return 'Mức độ cao liên tục: ${level.toStringAsFixed(1)}dB';
    }
  }

  /// Cập nhật cài đặt
  void updateSettings({
    double? threshold,
    bool? vibration,
    bool? sound,
  }) {
    if (threshold != null) _alertThreshold = threshold;
    if (vibration != null) _vibrationEnabled = vibration;
    if (sound != null) _soundEnabled = sound;
  }

  /// Tạm dừng hệ thống
  void pause() {
    _isActive = false;
    _analysisTimer?.cancel();
  }

  /// Tiếp tục hệ thống
  void resume() {
    _isActive = true;
    _analysisTimer?.cancel();
    _analysisTimer = Timer.periodic(const Duration(seconds: 2), _analyzePattern);
  }

  /// Dọn dẹp tài nguyên
  void dispose() {
    _analysisTimer?.cancel();
    _alertController.close();
  }

  // Getters
  bool get isActive => _isActive;
  double get threshold => _alertThreshold;
  bool get vibrationEnabled => _vibrationEnabled;
  bool get soundEnabled => _soundEnabled;
}

/// Loại cảnh báo
enum AlertType {
  threshold,      // Vượt ngưỡng
  suddenIncrease, // Tăng đột ngột
  highVolatility, // Dao động cao
  sustainedHigh,  // Mức cao liên tục
}

/// Sự kiện cảnh báo
class AlertEvent {
  final AlertType type;
  final double level;
  final DateTime timestamp;
  final String message;

  AlertEvent({
    required this.type,
    required this.level,
    required this.timestamp,
    required this.message,
  });

  @override
  String toString() => 'AlertEvent(${type.toString().split('.').last}: $message)';
}
