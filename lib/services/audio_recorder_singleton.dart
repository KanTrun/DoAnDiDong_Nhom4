import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';

/// 🎙️ Singleton FlutterSoundRecorder để tránh xung đột
/// 
/// Chỉ một recorder instance duy nhất trong toàn bộ app
/// để tránh lỗi "audio session conflict" trên Android
class AudioRecorderSingleton {
  AudioRecorderSingleton._();
  
  static final FlutterSoundRecorder _instance = FlutterSoundRecorder();
  static bool _opened = false;
  static int _refCount = 0;

  /// Lấy shared recorder instance
  static FlutterSoundRecorder get instance => _instance;

  /// Đảm bảo recorder đã được mở
  static Future<void> ensureOpened() async {
    if (!_opened) {
      print('🎙️ Opening shared FlutterSoundRecorder...');
      await _instance.openRecorder();
      _opened = true;
    }
    _refCount++;
    print('🎙️ Recorder ref count: $_refCount');
  }

  /// Giảm reference count, close nếu không còn ai dùng
  static Future<void> release() async {
    if (_refCount > 0) {
      _refCount--;
      print('🎙️ Recorder ref count: $_refCount');
    }
    
    if (_refCount == 0 && _opened) {
      print('🎙️ Closing shared FlutterSoundRecorder...');
      await _instance.closeRecorder();
      _opened = false;
    }
  }

  /// Kiểm tra và xin quyền microphone
  static Future<void> ensureMicPermission() async {
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      throw Exception('Microphone permission denied');
    }
  }

  /// Kiểm tra xem recorder có sẵn sàng không
  static bool get isReady => _opened;
}