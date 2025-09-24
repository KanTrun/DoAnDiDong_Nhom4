import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'dart:typed_data';

void main() {
  testWidgets('Test asset loading', (WidgetTester tester) async {
    try {
      print('🔍 Testing asset loading...');
      
      // Thử load asset
      final ByteData assetData = await rootBundle.load('assets/1-7974-A-49.wav');
      final Uint8List bytes = assetData.buffer.asUint8List();
      
      print('✅ Asset loaded successfully!');
      print('📁 File size: ${bytes.length} bytes');
      print('🎵 WAV header: ${bytes.take(12).toList()}');
      
      // Kiểm tra WAV header
      if (bytes.length >= 44) {
        String riff = String.fromCharCodes(bytes.sublist(0, 4));
        String wave = String.fromCharCodes(bytes.sublist(8, 12));
        String fmt = String.fromCharCodes(bytes.sublist(12, 16));
        
        print('🎼 RIFF signature: $riff');
        print('🌊 WAVE signature: $wave');
        print('📝 FMT signature: $fmt');
        
        if (riff == 'RIFF' && wave == 'WAVE') {
          print('✅ Valid WAV file detected!');
        } else {
          print('❌ Invalid WAV file format!');
        }
      }
      
      expect(bytes.length, greaterThan(0));
    } catch (e) {
      print('❌ Asset loading failed: $e');
      fail('Asset loading failed: $e');
    }
  });
}