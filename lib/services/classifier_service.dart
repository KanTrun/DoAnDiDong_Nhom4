import 'dart:async';
import 'dart:math';

class ClassifierService {
  static double? _manualDb;
  
  static void setManualDb(double db) {
    _manualDb = db;
  }

  static String classifyNoise(double db) {
    if (db < 40) return 'Rất yên tĩnh';
    if (db < 50) return 'Yên tĩnh';
    if (db < 60) return 'Bình thường';
    if (db < 70) return 'Ồn ào';
    if (db < 80) return 'Rất ồn ào';
    return 'Nguy hiểm';
  }

  static String getAdvice(double db) {
    if (db < 40) return 'Môi trường lý tưởng để nghỉ ngơi';
    if (db < 50) return 'Tốt cho việc tập trung làm việc';
    if (db < 60) return 'Mức độ âm thanh chấp nhận được';
    if (db < 70) return 'Nên giảm tiếng ồn xung quanh';
    if (db < 80) return 'Cần sử dụng tai nghe chống ồn';
    return 'Rời khỏi khu vực ngay lập tức';
  }

  // Simulation methods for demo
  static double simulateDecibel() {
    final random = Random();
    return 30 + random.nextDouble() * 50; // 30-80 dB
  }

  static Stream<double> getDecibelStream() async* {
    while (true) {
      await Future.delayed(const Duration(milliseconds: 500));
      yield _manualDb ?? simulateDecibel();
    }
  }
}