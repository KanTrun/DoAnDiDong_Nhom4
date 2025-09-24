import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

/// 📳 Service quản lý cảnh báo rung và âm thanh
class AlertService {
  
  /// Kích hoạt cảnh báo rung
  static Future<void> triggerVibration({
    Duration duration = const Duration(milliseconds: 500),
    VibrationPattern pattern = VibrationPattern.single,
  }) async {
    try {
      switch (pattern) {
        case VibrationPattern.single:
          await HapticFeedback.mediumImpact();
          break;
        case VibrationPattern.double:
          await HapticFeedback.mediumImpact();
          await Future.delayed(const Duration(milliseconds: 100));
          await HapticFeedback.mediumImpact();
          break;
        case VibrationPattern.warning:
          for (int i = 0; i < 3; i++) {
            await HapticFeedback.heavyImpact();
            await Future.delayed(const Duration(milliseconds: 200));
          }
          break;
        case VibrationPattern.emergency:
          for (int i = 0; i < 5; i++) {
            await HapticFeedback.heavyImpact();
            await Future.delayed(const Duration(milliseconds: 100));
          }
          break;
      }
      print('📳 [ALERT] Vibration triggered: $pattern');
    } catch (e) {
      print('❌ [ALERT] Vibration error: $e');
    }
  }
  
  /// Phát âm thanh cảnh báo
  static Future<void> playAlertSound({
    AlertSoundType type = AlertSoundType.beep,
  }) async {
    try {
      // Sử dụng SystemSound cho cảnh báo
      switch (type) {
        case AlertSoundType.beep:
          await SystemSound.play(SystemSoundType.click);
          break;
        case AlertSoundType.warning:
          // Phát nhiều tiếng beep cho cảnh báo
          for (int i = 0; i < 3; i++) {
            await SystemSound.play(SystemSoundType.click);
            await Future.delayed(const Duration(milliseconds: 200));
          }
          break;
        case AlertSoundType.emergency:
          // Phát âm thanh khẩn cấp
          for (int i = 0; i < 5; i++) {
            await SystemSound.play(SystemSoundType.alert);
            await Future.delayed(const Duration(milliseconds: 100));
          }
          break;
      }
      print('🔊 [ALERT] Sound played: $type');
    } catch (e) {
      print('❌ [ALERT] Sound error: $e');
    }
  }
  
  /// Hiển thị cảnh báo trên màn hình
  static void showInAppAlert(
    BuildContext context, {
    required String title,
    required String message,
    required double currentLevel,
    required double threshold,
    VoidCallback? onDismiss,
  }) {
    final urgencyLevel = _calculateUrgencyLevel(currentLevel, threshold);
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: _getAlertColor(urgencyLevel),
          title: Row(
            children: [
              Icon(
                _getAlertIcon(urgencyLevel),
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Text(
                      '📊 Mức hiện tại: ${currentLevel.toStringAsFixed(1)} dB',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '⚠️ Ngưỡng cảnh báo: ${threshold.toStringAsFixed(1)} dB',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                onDismiss?.call();
              },
              child: const Text(
                'Đã hiểu',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }
  
  /// Kích hoạt cảnh báo tổng hợp
  static Future<void> triggerAlert(
    BuildContext context, {
    required double currentLevel,
    required double threshold,
    required bool enableVibration,
    required bool enableSound,
    required bool showDialog,
  }) async {
    final urgencyLevel = _calculateUrgencyLevel(currentLevel, threshold);
    
    // Rung thiết bị nếu được bật
    if (enableVibration) {
      VibrationPattern pattern;
      switch (urgencyLevel) {
        case AlertUrgency.low:
          pattern = VibrationPattern.single;
          break;
        case AlertUrgency.medium:
          pattern = VibrationPattern.double;
          break;
        case AlertUrgency.high:
          pattern = VibrationPattern.warning;
          break;
        case AlertUrgency.critical:
          pattern = VibrationPattern.emergency;
          break;
      }
      await triggerVibration(pattern: pattern);
    }
    
    // Phát âm thanh nếu được bật
    if (enableSound) {
      AlertSoundType soundType;
      switch (urgencyLevel) {
        case AlertUrgency.low:
          soundType = AlertSoundType.beep;
          break;
        case AlertUrgency.medium:
        case AlertUrgency.high:
          soundType = AlertSoundType.warning;
          break;
        case AlertUrgency.critical:
          soundType = AlertSoundType.emergency;
          break;
      }
      await playAlertSound(type: soundType);
    }
    
    // Hiển thị dialog nếu được yêu cầu
    if (showDialog && context.mounted) {
      showInAppAlert(
        context,
        title: _getAlertTitle(urgencyLevel),
        message: _getAlertMessage(urgencyLevel, currentLevel),
        currentLevel: currentLevel,
        threshold: threshold,
      );
    }
    
    print('🚨 [ALERT] Full alert triggered - Level: $currentLevel dB, Threshold: $threshold dB, Urgency: $urgencyLevel');
  }
  
  /// Tính mức độ khẩn cấp dựa trên mức vượt ngưỡng
  static AlertUrgency _calculateUrgencyLevel(double current, double threshold) {
    final excess = current - threshold;
    
    if (excess <= 5) return AlertUrgency.low;
    if (excess <= 10) return AlertUrgency.medium;  
    if (excess <= 20) return AlertUrgency.high;
    return AlertUrgency.critical;
  }
  
  /// Lấy màu cảnh báo theo mức độ
  static Color _getAlertColor(AlertUrgency urgency) {
    switch (urgency) {
      case AlertUrgency.low:
        return Colors.orange;
      case AlertUrgency.medium:
        return Colors.deepOrange;
      case AlertUrgency.high:
        return Colors.red;
      case AlertUrgency.critical:
        return Colors.red[900]!;
    }
  }
  
  /// Lấy icon cảnh báo theo mức độ
  static IconData _getAlertIcon(AlertUrgency urgency) {
    switch (urgency) {
      case AlertUrgency.low:
        return Icons.warning_amber;
      case AlertUrgency.medium:
        return Icons.warning;
      case AlertUrgency.high:
        return Icons.error;
      case AlertUrgency.critical:
        return Icons.dangerous;
    }
  }
  
  /// Lấy tiêu đề cảnh báo
  static String _getAlertTitle(AlertUrgency urgency) {
    switch (urgency) {
      case AlertUrgency.low:
        return '⚠️ Cảnh báo âm thanh';
      case AlertUrgency.medium:
        return '🔊 Môi trường ồn ào';
      case AlertUrgency.high:
        return '🚨 Mức âm thanh cao';
      case AlertUrgency.critical:
        return '🆘 KHẨN CẤP - Âm thanh nguy hiểm';
    }
  }
  
  /// Lấy nội dung cảnh báo
  static String _getAlertMessage(AlertUrgency urgency, double level) {
    switch (urgency) {
      case AlertUrgency.low:
        return 'Môi trường bắt đầu ồn ào. Hãy lưu ý và cân nhắc di chuyển nếu cần.';
      case AlertUrgency.medium:
        return 'Mức âm thanh đang tăng cao. Khuyến nghị giảm thời gian tiếp xúc.';
      case AlertUrgency.high:
        return 'Mức âm thanh rất cao có thể ảnh hưởng đến thính giác. Hãy rời khỏi khu vực này.';
      case AlertUrgency.critical:
        return 'MỨC ÂM THANH CỰC KỲ NGUY HIỂM! Rời khỏi ngay lập tức và sử dụng bảo vệ tai.';
    }
  }
}

/// Các loại rung cảnh báo
enum VibrationPattern {
  single,    // Rung 1 lần
  double,    // Rung 2 lần
  warning,   // Rung cảnh báo (3 lần)
  emergency, // Rung khẩn cấp (5 lần liên tiếp)
}

/// Các loại âm thanh cảnh báo
enum AlertSoundType {
  beep,      // Tiếng beep đơn giản
  warning,   // Âm thanh cảnh báo
  emergency, // Âm thanh khẩn cấp
}

/// Mức độ khẩn cấp của cảnh báo
enum AlertUrgency {
  low,      // Thấp: vượt ngưỡng 0-5 dB
  medium,   // Trung bình: vượt ngưỡng 5-10 dB
  high,     // Cao: vượt ngưỡng 10-20 dB
  critical, // Nguy hiểm: vượt ngưỡng >20 dB
}