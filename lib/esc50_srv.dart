import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tflite_flutter/tflite_flutter.dart' as tfl;
import 'services/audio_recorder_singleton.dart';

class Esc50Service {
  // 1) Load model (không Flex)
  late tfl.Interpreter _interp;
  late List<String> _labels;
  final FlutterSoundRecorder _recorder = AudioRecorderSingleton.instance;

  Future<void> initModel() async {
    final opts = tfl.InterpreterOptions()..threads = 2; // no delegate
    _interp = await tfl.Interpreter.fromAsset(
      'assets/model/esc50_resnet50_simp_float32.tflite',
      options: opts,
    );
    _interp.allocateTensors();

    final txt = await rootBundle.loadString('assets/model/labels_vi.txt');
    _labels = txt.trim().split('\n');
    
    // Initialize shared recorder
    await AudioRecorderSingleton.ensureOpened();
    
    print('✅ ESC50 Model initialized: ${_labels.length} labels');
    print('📊 Input shape: ${_interp.getInputTensors().first.shape}');
  }

  // 2) Ghi âm WAV 5s -> Int16List (PCM)
  Future<Int16List?> recordPcm5s441Mono() async {
    try {
      await AudioRecorderSingleton.ensureMicPermission();

      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/recording.wav';
      
      await _recorder.startRecorder(
        toFile: path,
        codec: Codec.pcm16WAV,
        sampleRate: 44100,
        numChannels: 1,
      );
      
      print('🎙️ Recording for 5 seconds...');
      await Future.delayed(const Duration(seconds: 5));
      
      await _recorder.stopRecorder();
      await Future.delayed(const Duration(milliseconds: 200)); // flush

      final file = File(path);
      if (!await file.exists()) {
        print('❌ No file');
        return null;
      }

      final bytes = await file.readAsBytes();
      if (bytes.length <= 44) {
        print('❌ File too small (${bytes.length} bytes)');
        return null;
      }
      
      // Đọc WAV data (skip header 44 bytes)
      final pcmBytes = bytes.sublist(44);
      final bd = ByteData.sublistView(pcmBytes);
      final n = pcmBytes.length ~/ 2;
      final pcm = Int16List(n);
      for (var i = 0; i < n; i++) {
        pcm[i] = bd.getInt16(i * 2, Endian.little);
      }
      
      print('✅ Recorded ${pcm.length} samples');
      return pcm;
      
    } catch (e) {
      print('❌ Recording error: $e');
      return null;
    }
  }

  // 3) PCM -> Mel (128 x 431) NHWC float32, dB + top_db=80, center pad, nfft=2048, hop=512
  Float32List pcmToMelNHWC(Int16List pcm) {
    // TODO: Implement mel-spectrogram conversion
    // n_mels = 128, n_fft = 2048, hop_length = 512
    // center padding (giống torchaudio/librosa center=True, reflect)
    // Power → dB (AmplitudeToDB tương đương 10*log10), global top_db=80
    // Đầu ra shape 128×431
    
    // For now, return dummy data with correct shape
    return Float32List(128 * 431);
  }

  // 4) Run inference
  Future<({String label, double prob})?> recordAndPredict() async {
    try {
      final pcm = await recordPcm5s441Mono();
      if (pcm == null) return null;
      
      final mel = pcmToMelNHWC(pcm); // length = 128*431
      // Create 4D tensor [1,128,431,1]
      final input = mel.buffer.asFloat32List(); 

      final out = Float32List(50);
      _interp.run(input, out);

      // softmax
      double maxLogit = out.reduce(math.max);
      double sum = 0;
      final exps = List<double>.generate(50, (i) {
        final v = math.exp(out[i] - maxLogit);
        sum += v;
        return v;
      });
      
      int best = 0;
      double bestP = exps[0] / sum;
      for (int i = 1; i < 50; i++) {
        final p = exps[i] / sum;
        if (p > bestP) {
          best = i;
          bestP = p;
        }
      }
      
      return (label: _labels[best], prob: bestP);
      
    } catch (e) {
      print('❌ Prediction error: $e');
      return null;
    }
  }

  void dispose() {
    AudioRecorderSingleton.release();
    _interp.close();
  }
}