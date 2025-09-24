import 'package:flutter_test/flutter_test.dart';
import 'dart:typed_data';
import '../lib/esc50_service_simple.dart';

void main() {
  test('Test mel filterbank normalization', () async {
    print("🧪 Testing mel filterbank...");
    
    try {
      // Tạo dummy audio cho test 
      final Int16List dummyAudio = Int16List.fromList(List.filled(44100, 1000)); // 1 giây audio
      
      // Convert to mel spectrogram - sẽ chạy mel filterbank với debug output
      final result = await wavToMelDbNHWC(dummyAudio);
      
      print("✅ Test completed. Result shape: ${result.length}");
      expect(result.length, greaterThan(0));
      
    } catch (e, stackTrace) {
      print("❌ Test failed: $e");
      print("Stack trace: $stackTrace");
      rethrow;
    }
  });
}