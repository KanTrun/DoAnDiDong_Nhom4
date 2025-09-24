import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

/// 🧠 Intelligent Audio Classifier with AI-powered sound recognition
class IntelligentAudioClassifier {
  static const String version = "2.1.0";
  
  // Tần số mẫu và cấu hình
  static const int sampleRate = 44100;
  static const int bufferSize = 4096;
  static const int analysisWindow = 1024;
  
  // Ngưỡng phân loại âm thanh
  static const Map<String, double> thresholds = {
    'silence': 30.0,        // Yên lặng < 30dB
    'whisper': 35.0,        // Thì thầm < 35dB  
    'normal_speech': 60.0,  // Nói bình thường < 60dB
    'loud_speech': 70.0,    // Nói to < 70dB
    'music': 80.0,          // Nhạc < 80dB
    'noise': 90.0,          // Tiếng ồn < 90dB
    'dangerous': 100.0,     // Nguy hiểm > 90dB
  };
  
  // Tần số đặc trưng cho các loại âm thanh
  static const Map<String, List<double>> frequencyPatterns = {
    'human_voice': [85.0, 255.0, 2000.0, 4000.0],     // Giọng người
    'music_bass': [20.0, 60.0, 250.0, 500.0],         // Nhạc bass
    'music_treble': [2000.0, 4000.0, 8000.0, 16000.0], // Nhạc treble
    'traffic_noise': [100.0, 500.0, 1000.0, 2000.0],  // Tiếng xe cộ
    'construction': [50.0, 200.0, 800.0, 1600.0],     // Tiếng xây dựng
    'nature_sounds': [200.0, 800.0, 3200.0, 6400.0],  // Thiên nhiên
  };
  
  // Bộ phân tích phổ
  late List<double> _window;
  late List<Complex> _fftBuffer;
  List<double> _magnitudeHistory = [];
  List<double> _frequencyHistory = [];
  
  // AI Pattern Recognition
  Map<String, double> _patternConfidence = {};
  String _lastClassification = "Unknown";
  double _classificationConfidence = 0.0;
  
  // Streaming data
  StreamController<AudioClassification>? _classificationController;
  Stream<AudioClassification>? _classificationStream;
  
  bool _isInitialized = false;
  
  IntelligentAudioClassifier() {
    _initializeClassifier();
  }
  
  void _initializeClassifier() {
    // Tạo cửa sổ Hanning để giảm nhiễu
    _window = List.generate(analysisWindow, (i) {
      return 0.5 * (1 - math.cos(2 * math.pi * i / (analysisWindow - 1)));
    });
    
    _fftBuffer = List.generate(analysisWindow, (i) => Complex(0, 0));
    
    _classificationController = StreamController<AudioClassification>.broadcast();
    _classificationStream = _classificationController!.stream;
    
    _isInitialized = true;
    print('🧠 [INTELLIGENT_CLASSIFIER] Initialized v$version');
  }
  
  Stream<AudioClassification>? get classificationStream => _classificationStream;
  
  /// Phân tích và phân loại dữ liệu âm thanh
  AudioClassification classifyAudio(Float32List audioData, double spl) {
    if (!_isInitialized) {
      return AudioClassification(
        type: 'error',
        confidence: 0.0,
        spl: spl,
        dominantFrequency: 0.0,
        description: 'Classifier not initialized',
      );
    }
    
    try {
      // 1. Phân tích phổ tần số
      final spectrum = _performFFT(audioData);
      final dominantFreq = _findDominantFrequency(spectrum);
      
      // 2. Phân loại dựa trên SPL
      String basicType = _classifyBySPL(spl);
      
      // 3. Phân loại chi tiết dựa trên tần số
      String detailedType = _classifyByFrequency(spectrum, dominantFreq);
      
      // 4. AI Pattern matching
      String aiType = _aiPatternRecognition(spectrum, spl, dominantFreq);
      
      // 5. Kết hợp các phương pháp
      final finalClassification = _combineClassifications(
        basicType, detailedType, aiType, spl, dominantFreq
      );
      
      // 6. Cập nhật lịch sử
      _updateHistory(spl, dominantFreq);
      
      // 7. Gửi kết quả
      _classificationController?.add(finalClassification);
      
      return finalClassification;
      
    } catch (e) {
      print('❌ [CLASSIFIER_ERROR] $e');
      return AudioClassification(
        type: 'error',
        confidence: 0.0,
        spl: spl,
        dominantFrequency: 0.0,
        description: 'Classification error: $e',
      );
    }
  }
  
  /// Phân tích FFT
  List<double> _performFFT(Float32List audioData) {
    final dataLength = math.min(audioData.length, analysisWindow);
    
    // Áp dụng cửa sổ Hanning và chuẩn bị dữ liệu FFT
    for (int i = 0; i < dataLength; i++) {
      _fftBuffer[i] = Complex(audioData[i] * _window[i], 0.0);
    }
    
    // Điền padding với 0
    for (int i = dataLength; i < analysisWindow; i++) {
      _fftBuffer[i] = Complex(0.0, 0.0);
    }
    
    // Thực hiện FFT
    _fft(_fftBuffer);
    
    // Tính magnitude spectrum
    List<double> magnitude = [];
    for (int i = 0; i < analysisWindow ~/ 2; i++) {
      final real = _fftBuffer[i].real;
      final imag = _fftBuffer[i].imaginary;
      magnitude.add(math.sqrt(real * real + imag * imag));
    }
    
    return magnitude;
  }
  
  /// Tìm tần số dominant
  double _findDominantFrequency(List<double> spectrum) {
    double maxMagnitude = 0.0;
    int maxIndex = 0;
    
    for (int i = 1; i < spectrum.length; i++) {
      if (spectrum[i] > maxMagnitude) {
        maxMagnitude = spectrum[i];
        maxIndex = i;
      }
    }
    
    // Chuyển đổi index thành tần số
    return (maxIndex * sampleRate / 2.0) / spectrum.length;
  }
  
  /// Phân loại dựa trên SPL
  String _classifyBySPL(double spl) {
    if (spl < thresholds['silence']!) return 'silence';
    if (spl < thresholds['whisper']!) return 'whisper';
    if (spl < thresholds['normal_speech']!) return 'normal_speech';
    if (spl < thresholds['loud_speech']!) return 'loud_speech';
    if (spl < thresholds['music']!) return 'music';
    if (spl < thresholds['noise']!) return 'noise';
    return 'dangerous';
  }
  
  /// Phân loại dựa trên tần số
  String _classifyByFrequency(List<double> spectrum, double dominantFreq) {
    // Phân tích energy trong các dải tần
    final lowEnergy = _calculateBandEnergy(spectrum, 20, 250);    // Bass
    final midEnergy = _calculateBandEnergy(spectrum, 250, 2000); // Mid
    final highEnergy = _calculateBandEnergy(spectrum, 2000, 8000); // Treble
    
    final totalEnergy = lowEnergy + midEnergy + highEnergy;
    if (totalEnergy == 0) return 'silence';
    
    // Tính tỷ lệ energy
    final lowRatio = lowEnergy / totalEnergy;
    final midRatio = midEnergy / totalEnergy;
    final highRatio = highEnergy / totalEnergy;
    
    // Phân loại dựa trên tỷ lệ energy
    if (midRatio > 0.6 && dominantFreq > 85 && dominantFreq < 4000) {
      return 'human_voice';
    } else if (lowRatio > 0.4) {
      return 'music_bass';
    } else if (highRatio > 0.4) {
      return 'music_treble';
    } else if (lowRatio > 0.3 && midRatio > 0.3) {
      return 'traffic_noise';
    } else {
      return 'environmental';
    }
  }
  
  /// AI Pattern Recognition
  String _aiPatternRecognition(List<double> spectrum, double spl, double dominantFreq) {
    Map<String, double> scores = {};
    
    // Tính điểm cho mỗi pattern
    for (final entry in frequencyPatterns.entries) {
      final patternName = entry.key;
      final frequencies = entry.value;
      
      double score = 0.0;
      for (final freq in frequencies) {
        final binIndex = (freq * spectrum.length * 2 / sampleRate).round();
        if (binIndex < spectrum.length) {
          score += spectrum[binIndex];
        }
      }
      
      // Normalize điểm số
      score = score / frequencies.length;
      scores[patternName] = score;
    }
    
    // Tìm pattern có điểm cao nhất
    String bestPattern = 'unknown';
    double maxScore = 0.0;
    
    for (final entry in scores.entries) {
      if (entry.value > maxScore) {
        maxScore = entry.value;
        bestPattern = entry.key;
      }
    }
    
    _patternConfidence[bestPattern] = maxScore;
    return bestPattern;
  }
  
  /// Kết hợp các phương pháp phân loại
  AudioClassification _combineClassifications(
    String basicType, String detailedType, String aiType,
    double spl, double dominantFreq
  ) {
    // Logic kết hợp thông minh
    String finalType = basicType;
    double confidence = 0.5;
    String description = _getVietnameseDescription(finalType);
    
    // Nếu AI và frequency analysis đồng ý
    if (detailedType == aiType) {
      finalType = aiType;
      confidence = 0.85;
    } 
    // Nếu có sự khác biệt, ưu tiên AI nếu confidence cao
    else if (_patternConfidence.containsKey(aiType) && 
             _patternConfidence[aiType]! > 100.0) {
      finalType = aiType;
      confidence = 0.75;
    }
    // Fallback to detailed analysis
    else {
      finalType = detailedType;
      confidence = 0.65;
    }
    
    // Điều chỉnh confidence dựa trên lịch sử
    confidence = _adjustConfidenceWithHistory(finalType, confidence);
    
    _lastClassification = finalType;
    _classificationConfidence = confidence;
    
    return AudioClassification(
      type: finalType,
      confidence: confidence,
      spl: spl,
      dominantFrequency: dominantFreq,
      description: _getVietnameseDescription(finalType),
      metadata: {
        'basic_type': basicType,
        'detailed_type': detailedType,
        'ai_type': aiType,
        'pattern_confidence': _patternConfidence[aiType] ?? 0.0,
      },
    );
  }
  
  /// Tính energy trong dải tần
  double _calculateBandEnergy(List<double> spectrum, double lowFreq, double highFreq) {
    final lowBin = (lowFreq * spectrum.length * 2 / sampleRate).round();
    final highBin = (highFreq * spectrum.length * 2 / sampleRate).round();
    
    double energy = 0.0;
    for (int i = math.max(0, lowBin); i < math.min(spectrum.length, highBin); i++) {
      energy += spectrum[i] * spectrum[i];
    }
    
    return energy;
  }
  
  /// Điều chỉnh confidence dựa trên lịch sử
  double _adjustConfidenceWithHistory(String type, double baseConfidence) {
    // Nếu cùng loại với lần trước, tăng confidence
    if (type == _lastClassification) {
      return math.min(1.0, baseConfidence + 0.1);
    }
    
    return baseConfidence;
  }
  
  /// Cập nhật lịch sử
  void _updateHistory(double spl, double dominantFreq) {
    _magnitudeHistory.add(spl);
    _frequencyHistory.add(dominantFreq);
    
    // Giữ lịch sử trong 100 mẫu gần nhất
    if (_magnitudeHistory.length > 100) {
      _magnitudeHistory.removeAt(0);
    }
    if (_frequencyHistory.length > 100) {
      _frequencyHistory.removeAt(0);
    }
  }
  
  /// Mô tả tiếng Việt
  String _getVietnameseDescription(String type) {
    const descriptions = {
      'silence': 'Im lặng',
      'whisper': 'Thì thầm',
      'normal_speech': 'Nói chuyện bình thường',
      'loud_speech': 'Nói to',
      'human_voice': 'Giọng nói con người',
      'music_bass': 'Nhạc bass',
      'music_treble': 'Nhạc treble',
      'music': 'Âm nhạc',
      'traffic_noise': 'Tiếng xe cộ',
      'construction': 'Tiếng xây dựng',
      'nature_sounds': 'Âm thanh thiên nhiên',
      'environmental': 'Âm thanh môi trường',
      'noise': 'Tiếng ồn',
      'dangerous': 'Mức nguy hiểm',
      'unknown': 'Không xác định',
      'error': 'Lỗi phân tích',
    };
    
    return descriptions[type] ?? 'Không xác định';
  }
  
  /// Simple FFT implementation
  void _fft(List<Complex> data) {
    final n = data.length;
    
    if (n <= 1) return;
    
    // Bit-reversal permutation
    for (int i = 1, j = 0; i < n; i++) {
      int bit = n >> 1;
      for (; (j & bit) != 0; bit >>= 1) {
        j ^= bit;
      }
      j ^= bit;
      
      if (i < j) {
        final temp = data[i];
        data[i] = data[j];
        data[j] = temp;
      }
    }
    
    // FFT
    for (int len = 2; len <= n; len <<= 1) {
      final ang = 2 * math.pi / len;
      final wlen = Complex(math.cos(ang), math.sin(ang));
      
      for (int i = 0; i < n; i += len) {
        Complex w = Complex(1, 0);
        for (int j = 0; j < len ~/ 2; j++) {
          final u = data[i + j];
          final v = data[i + j + len ~/ 2] * w;
          data[i + j] = u + v;
          data[i + j + len ~/ 2] = u - v;
          w = w * wlen;
        }
      }
    }
  }
  
  void dispose() {
    _classificationController?.close();
    _magnitudeHistory.clear();
    _frequencyHistory.clear();
    _patternConfidence.clear();
    _isInitialized = false;
    print('🧠 [INTELLIGENT_CLASSIFIER] Disposed');
  }
}

/// Kết quả phân loại âm thanh
class AudioClassification {
  final String type;
  final double confidence;
  final double spl;
  final double dominantFrequency;
  final String description;
  final Map<String, dynamic>? metadata;
  
  AudioClassification({
    required this.type,
    required this.confidence,
    required this.spl,
    required this.dominantFrequency,
    required this.description,
    this.metadata,
  });
  
  @override
  String toString() {
    return 'AudioClassification(type: $type, confidence: ${(confidence * 100).toStringAsFixed(1)}%, spl: ${spl.toStringAsFixed(1)}dB, freq: ${dominantFrequency.toStringAsFixed(0)}Hz)';
  }
}

/// Complex number class cho FFT
class Complex {
  final double real;
  final double imaginary;
  
  Complex(this.real, this.imaginary);
  
  Complex operator +(Complex other) => Complex(real + other.real, imaginary + other.imaginary);
  Complex operator -(Complex other) => Complex(real - other.real, imaginary - other.imaginary);
  Complex operator *(Complex other) => Complex(
    real * other.real - imaginary * other.imaginary,
    real * other.imaginary + imaginary * other.real
  );
  
  double get magnitude => math.sqrt(real * real + imaginary * imaginary);
  double get phase => math.atan2(imaginary, real);
}
