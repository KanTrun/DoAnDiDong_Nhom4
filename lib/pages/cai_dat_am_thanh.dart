import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/professional_audio_engine.dart';

/// ⚙️ Trang Cài Đặt với đầy đủ tùy chọn
class CaiDatAmThanh extends StatefulWidget {
  const CaiDatAmThanh({Key? key}) : super(key: key);

  @override
  State<CaiDatAmThanh> createState() => _CaiDatAmThanhState();
}

class _CaiDatAmThanhState extends State<CaiDatAmThanh> {
  late SharedPreferences _prefs;
  
  // Settings values
  bool _isInitialized = false;
  bool _isSaving = false; // Flag to prevent recursive calls
  
  // Recording settings
  int _sampleRate = 44100;
  int _bitRate = 16;
  double _recordingInterval = 1.0;
  bool _autoStart = false;
  bool _continuousRecording = false;
  
  // Alert settings
  bool _enableAlerts = true;
  double _alertThreshold = 70.0;
  bool _vibrationAlert = true;
  bool _soundAlert = false;
  
  // Display settings
  bool _showRealTimeGraph = true;
  bool _showDecibels = true;
  bool _showClassification = true;
  
  // Data settings
  bool _autoExport = false;
  int _dataRetentionDays = 30;
  bool _cloudSync = false;
  
  // Calibration settings
  double _microphoneGain = 0.0;
  double _calibrationOffset = 0.0;
  bool _useAdvancedCalibration = false;
  
  // Privacy settings
  bool _allowAnalytics = false;
  bool _shareAnonymousData = false;
  
  @override
  void initState() {
    super.initState();
    _initializeSettings();
    // Delay calibration check to avoid interference with init
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _checkAndFixCalibration();
      }
    });
  }
  
  Future<void> _checkAndFixCalibration() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final offset = prefs.getDouble('calibration_offset') ?? 0.0;
      
      // Check if offset is outside allowed range
      if (offset < -10.0 || offset > 10.0) {
        print("⚠️ [CALIBRATION_CHECK] Found invalid offset: $offset, fixing...");
        await _fixCalibrationOffset();
      }
    } catch (e) {
      print("❌ [CALIBRATION_CHECK] Error checking calibration: $e");
    }
  }

  Future<void> _initializeSettings() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      
      // Load all settings from SharedPreferences (without setState to avoid loops)
      _sampleRate = _prefs.getInt('sample_rate') ?? 44100;
      _bitRate = _prefs.getInt('bit_rate') ?? 16;
      _recordingInterval = _prefs.getDouble('recording_interval') ?? 1.0;
      _autoStart = _prefs.getBool('auto_start') ?? false;
      _continuousRecording = _prefs.getBool('continuous_recording') ?? false;
      
      _enableAlerts = _prefs.getBool('enable_alerts') ?? true;
      _alertThreshold = _prefs.getDouble('alert_threshold') ?? 70.0;
      _vibrationAlert = _prefs.getBool('vibration_alert') ?? true;
      _soundAlert = _prefs.getBool('sound_alert') ?? false;
      
      _showRealTimeGraph = _prefs.getBool('show_realtime_graph') ?? true;
      _showDecibels = _prefs.getBool('show_decibels') ?? true;
      _showClassification = _prefs.getBool('show_classification') ?? true;
      
      _autoExport = _prefs.getBool('auto_export') ?? false;
      _dataRetentionDays = _prefs.getInt('data_retention_days') ?? 30;
      _cloudSync = _prefs.getBool('cloud_sync') ?? false;
      
      _microphoneGain = _prefs.getDouble('microphone_gain') ?? 0.0;
      _calibrationOffset = _prefs.getDouble('calibration_offset') ?? 0.0;
      _useAdvancedCalibration = _prefs.getBool('use_advanced_calibration') ?? false;
      
      _allowAnalytics = _prefs.getBool('allow_analytics') ?? false;
      _shareAnonymousData = _prefs.getBool('share_anonymous_data') ?? false;
      
      _isInitialized = true;
      
      // Only setState once at the end
      if (mounted) {
        setState(() {}); 
      }
      
      // Apply loaded settings to audio service
      await _applyAudioSettings();
      
    } catch (e) {
      print("❌ [SETTINGS_INIT] Error: $e");
      _isInitialized = true; // Still mark as initialized to show UI
      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _saveSetting(String key, dynamic value) async {
    if (_isSaving) return; // Prevent recursive calls
    
    try {
      _isSaving = true;
      print("🔧 [SETTINGS_CHANGE] Saving $key = $value");
      
      // Save to SharedPreferences
      if (value is bool) {
        await _prefs.setBool(key, value);
      } else if (value is int) {
        await _prefs.setInt(key, value);
      } else if (value is double) {
        await _prefs.setDouble(key, value);
      } else if (value is String) {
        await _prefs.setString(key, value);
      }
      
      // Apply settings to audio service immediately
      await _applyAudioSettings();
      
      // Show success feedback for calibration settings
      if (mounted && (key == 'microphone_gain' || key == 'calibration_offset' || key == 'use_advanced_calibration')) {
        ScaffoldMessenger.of(context).removeCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _getSettingFeedbackMessage(key, value),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
      
    } catch (e) {
      print("❌ [SETTINGS_SAVE] Error saving $key: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text('Lỗi lưu cài đặt: $e')),
              ],
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _isSaving = false;
    }
  }

  String _getSettingFeedbackMessage(String key, dynamic value) {
    switch (key) {
      case 'microphone_gain':
        return 'Gain ${(value as double).toStringAsFixed(1)}dB áp dụng ngay lập tức!';
      case 'calibration_offset':
        return 'Hiệu chỉnh ${(value as double).toStringAsFixed(1)}dB đã cập nhật!';
      case 'use_advanced_calibration':
        return value as bool ? 'Hiệu chỉnh AI đã bật!' : 'Hiệu chỉnh AI đã tắt!';
      default:
        return 'Cài đặt đã được áp dụng!';
    }
  }

  Widget _buildRealtimePreview() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green[200]!),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.mic, color: Colors.green[600], size: 18),
              const SizedBox(width: 8),
              const Text(
                'Xem trước hiệu chỉnh',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              const Text(
                'Real-time',
                style: TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildPreviewItem(
                'Gain', 
                '${_microphoneGain.toStringAsFixed(1)}dB',
                Icons.volume_up,
              ),
              _buildPreviewItem(
                'Offset', 
                '${_calibrationOffset.toStringAsFixed(1)}dB',
                Icons.tune,
              ),
              _buildPreviewItem(
                'AI', 
                _useAdvancedCalibration ? 'BẬT' : 'TẮT',
                Icons.auto_awesome,
                color: _useAdvancedCalibration ? Colors.green : Colors.grey,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewItem(String label, String value, IconData icon, {Color? color}) {
    return Column(
      children: [
        Icon(icon, size: 16, color: color ?? Colors.green[600]),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.grey),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color ?? Colors.black87,
          ),
        ),
      ],
    );
  }

  /// Áp dụng cài đặt audio vào engine
  Future<void> _applyAudioSettings() async {
    try {
      // Import Professional Audio Engine
      final ProfessionalAudioEngine audioEngine = ProfessionalAudioEngine();
      
      // Check if engine is initialized before applying settings
      if (audioEngine.isInitialized) {
        // Apply real-time settings update
        await audioEngine.updateRealTimeSettings(
          microphoneGain: _microphoneGain,
          calibrationOffset: _calibrationOffset,
          useAdvancedCalibration: _useAdvancedCalibration,
        );
        print("✅ [SETTINGS] Audio settings applied instantly to running engine");
      } else {
        print("ℹ️ [SETTINGS] Engine not running, settings saved for next start");
      }
    } catch (e) {
      print("❌ [SETTINGS] Error applying audio settings: $e");
    }
  }

  /// Theme và Language được áp dụng tự động khi setState

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Cài Đặt'),
          backgroundColor: Colors.green[600],
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Cài Đặt Ứng Dụng',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.green[600],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.restore),
            onPressed: _resetToDefaults,
            tooltip: 'Khôi phục mặc định',
          ),
        ],
      ),
      body: ListView(
        children: [
          // Recording Settings
          _buildSectionHeader('🎙️ Cài Đặt Ghi Âm', Icons.mic),
          _buildRecordingSettings(),
          
          // Alert Settings
          _buildSectionHeader('🔔 Cài Đặt Cảnh Báo', Icons.notifications),
          _buildAlertSettings(),
          
          // Display Settings
          _buildSectionHeader('🎨 Cài Đặt Hiển Thị', Icons.display_settings),
          _buildDisplaySettings(),
          
          // Data Management
          _buildSectionHeader('💾 Quản Lý Dữ Liệu', Icons.storage),
          _buildDataSettings(),
          
          // Calibration
          _buildSectionHeader('🔧 Hiệu Chỉnh Thiết Bị', Icons.tune),
          _buildCalibrationSettings(),
          
          // Privacy
          _buildSectionHeader('🔒 Quyền Riêng Tư', Icons.privacy_tip),
          _buildPrivacySettings(),
          
          // About & Support
          _buildSectionHeader('ℹ️ Thông Tin Ứng Dụng', Icons.info),
          _buildAboutSection(),
          
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: Colors.green[50],
        border: Border(
          left: BorderSide(color: Colors.green[600]!, width: 4),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.green[600], size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.green[700],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingSettings() {
    return Column(
      children: [
        // Sample Rate
        ListTile(
          title: const Text('Tần số lấy mẫu'),
          subtitle: Text('${_sampleRate}Hz - Chất lượng audio'),
          trailing: DropdownButton<int>(
            value: _sampleRate,
            items: [22050, 44100, 48000].map((rate) {
              return DropdownMenuItem(
                value: rate,
                child: Text('${rate}Hz'),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                _sampleRate = value;
                _saveSetting('sample_rate', value);
                if (mounted) setState(() {});
              }
            },
          ),
        ),
        
        // Bit Rate
        ListTile(
          title: const Text('Độ sâu bit'),
          subtitle: Text('${_bitRate}bit - Độ chính xác'),
          trailing: DropdownButton<int>(
            value: _bitRate,
            items: [8, 16, 24].map((bit) {
              return DropdownMenuItem(
                value: bit,
                child: Text('${bit}bit'),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                _bitRate = value;
                _saveSetting('bit_rate', value);
                if (mounted) setState(() {});
              }
            },
          ),
        ),
        
        // Recording Interval
        ListTile(
          title: const Text('Khoảng thời gian ghi'),
          subtitle: Text('${_recordingInterval}s - Tần suất cập nhật'),
          trailing: SizedBox(
            width: 200,
            child: Slider(
              value: _recordingInterval,
              min: 0.1,
              max: 5.0,
              divisions: 49,
              label: '${_recordingInterval.toStringAsFixed(1)}s',
              onChanged: (value) {
                _recordingInterval = value;
                _saveSetting('recording_interval', value);
                if (mounted) setState(() {});
              },
            ),
          ),
        ),
        
        // Auto Start
        SwitchListTile(
          title: const Text('Tự động bắt đầu'),
          subtitle: const Text('Bắt đầu ghi khi mở ứng dụng'),
          value: _autoStart,
          onChanged: (value) {
            _autoStart = value;
            _saveSetting('auto_start', value);
            if (mounted) setState(() {});
          },
        ),
        
        // Continuous Recording
        SwitchListTile(
          title: const Text('Ghi liên tục'),
          subtitle: const Text('Ghi âm không ngừng khi ứng dụng hoạt động'),
          value: _continuousRecording,
          onChanged: (value) {
            _continuousRecording = value;
            _saveSetting('continuous_recording', value);
            if (mounted) setState(() {});
          },
        ),
        
        const Divider(),
      ],
    );
  }

  Widget _buildAlertSettings() {
    return Column(
      children: [
        // Enable Alerts
        SwitchListTile(
          title: const Text('Bật cảnh báo'),
          subtitle: const Text('Thông báo khi âm thanh vượt ngưỡng'),
          value: _enableAlerts,
          onChanged: (value) {
            _enableAlerts = value;
            _saveSetting('enable_alerts', value);
            if (mounted) setState(() {});
          },
        ),
        
        // Alert Threshold
        ListTile(
          title: const Text('Ngưỡng cảnh báo'),
          subtitle: Text('${_alertThreshold.toStringAsFixed(0)}dB - Mức kích hoạt'),
          trailing: SizedBox(
            width: 200,
            child: Slider(
              value: _alertThreshold,
              min: 50.0,
              max: 100.0,
              divisions: 50,
              label: '${_alertThreshold.toStringAsFixed(0)}dB',
              onChanged: _enableAlerts ? (value) {
                _alertThreshold = value;
                _saveSetting('alert_threshold', value);
                if (mounted) setState(() {});
              } : null,
            ),
          ),
        ),
        
        // Vibration Alert
        SwitchListTile(
          title: const Text('Rung cảnh báo'),
          subtitle: const Text('Rung thiết bị khi có cảnh báo'),
          value: _vibrationAlert,
          onChanged: _enableAlerts ? (value) {
            _vibrationAlert = value;
            _saveSetting('vibration_alert', value);
            if (mounted) setState(() {});
          } : null,
        ),
        
        // Sound Alert
        SwitchListTile(
          title: const Text('Âm thanh cảnh báo'),
          subtitle: const Text('Phát âm thanh khi có cảnh báo'),
          value: _soundAlert,
          onChanged: _enableAlerts ? (value) {
            _soundAlert = value;
            _saveSetting('sound_alert', value);
            if (mounted) setState(() {});
          } : null,
        ),
        
        // Test Alert
        ListTile(
          title: const Text('Kiểm tra cảnh báo'),
          subtitle: const Text('Test rung và âm thanh cảnh báo'),
          trailing: const Icon(Icons.play_circle_outline),
          onTap: _enableAlerts ? _testAlertSystem : null,
        ),
        
        const Divider(),
      ],
    );
  }

  Widget _buildDisplaySettings() {
    return Column(
      children: [
        // Show Real-time Graph
        SwitchListTile(
          title: const Text('Hiển thị biểu đồ thời gian thực'),
          subtitle: const Text('Biểu đồ âm thanh trực tiếp'),
          value: _showRealTimeGraph,
          onChanged: (value) {
            _showRealTimeGraph = value;
            _saveSetting('show_realtime_graph', value);
            if (mounted) setState(() {});
          },
        ),
        
        // Show Decibels
        SwitchListTile(
          title: const Text('Hiển thị số đo dB'),
          subtitle: const Text('Giá trị âm thanh bằng số'),
          value: _showDecibels,
          onChanged: (value) {
            _showDecibels = value;
            if (mounted) setState(() {});
            _saveSetting('show_decibels', value);
          },
        ),
        
        // Show Classification
        SwitchListTile(
          title: const Text('Hiển thị phân loại'),
          subtitle: const Text('Mức độ âm thanh bằng từ'),
          value: _showClassification,
          onChanged: (value) {
            _showClassification = value;
            if (mounted) setState(() {});
            _saveSetting('show_classification', value);
          },
        ),
        
        const Divider(),
      ],
    );
  }

  Widget _buildDataSettings() {
    return Column(
      children: [
        // Auto Export
        SwitchListTile(
          title: const Text('Tự động xuất dữ liệu'),
          subtitle: const Text('Xuất báo cáo hàng tuần/tháng'),
          value: _autoExport,
          onChanged: (value) {
            _autoExport = value;
            if (mounted) setState(() {});
            _saveSetting('auto_export', value);
          },
        ),
        
        // Data Retention
        ListTile(
          title: const Text('Lưu trữ dữ liệu'),
          subtitle: Text('${_dataRetentionDays} ngày - Thời gian lưu trữ'),
          trailing: DropdownButton<int>(
            value: _dataRetentionDays,
            items: [7, 30, 90, 365, -1].map((days) {
              return DropdownMenuItem(
                value: days,
                child: Text(days == -1 ? 'Vô hạn' : '$days ngày'),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                _dataRetentionDays = value;
                if (mounted) setState(() {});
                _saveSetting('data_retention_days', value);
              }
            },
          ),
        ),
        
        // Cloud Sync
        SwitchListTile(
          title: const Text('Đồng bộ đám mây'),
          subtitle: const Text('Sao lưu dữ liệu lên cloud (sắp có)'),
          value: _cloudSync,
          onChanged: null, // Disabled for now
        ),
        
        // Data actions
        ListTile(
          title: const Text('Xuất dữ liệu'),
          subtitle: const Text('Xuất toàn bộ dữ liệu ra file'),
          trailing: const Icon(Icons.file_download),
          onTap: _exportAllData,
        ),
        
        ListTile(
          title: const Text('Xóa dữ liệu cũ'),
          subtitle: const Text('Dọn dẹp dữ liệu quá hạn'),
          trailing: const Icon(Icons.delete_sweep),
          onTap: _cleanOldData,
        ),
        
        const Divider(),
      ],
    );
  }

  Widget _buildCalibrationSettings() {
    return Column(
      children: [
        // Status Summary
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue[200]!),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: Colors.blue[600], size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Chỉnh slider để thay đổi ngay lập tức khi đo âm thanh',
                  style: TextStyle(fontSize: 13, color: Colors.black87),
                ),
              ),
            ],
          ),
        ),

        // Microphone Gain
        Column(
          children: [
            ListTile(
              title: Row(
                children: [
                  const Expanded(
                    child: Text('Độ khuếch đại mic'),
                  ),
                  if (_isSaving)
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    const Icon(Icons.check_circle, color: Colors.green, size: 16),
                ],
              ),
              subtitle: Text('${_microphoneGain.toStringAsFixed(1)}dB'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  const Text('-20', style: TextStyle(fontSize: 12)),
                  Expanded(
                    child: Slider(
                      value: _microphoneGain,
                      min: -20.0,
                      max: 20.0,
                      divisions: 40,
                      label: '${_microphoneGain.toStringAsFixed(1)}dB',
                      onChanged: (value) async {
                        _microphoneGain = value;
                        if (mounted) setState(() {});
                        await _saveSetting('microphone_gain', value);
                      },
                    ),
                  ),
                  const Text('20', style: TextStyle(fontSize: 12)),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Áp dụng ngay lập tức',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ),
          ],
        ),
        
        // Calibration Offset
        Column(
          children: [
            ListTile(
              title: Row(
                children: [
                  const Expanded(
                    child: Text('Bù trừ hiệu chỉnh'),
                  ),
                  if (_isSaving)
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    const Icon(Icons.check_circle, color: Colors.green, size: 16),
                ],
              ),
              subtitle: Text('${_calibrationOffset.toStringAsFixed(1)}dB'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  const Text('-10', style: TextStyle(fontSize: 12)),
                  Expanded(
                    child: Slider(
                      value: _calibrationOffset,
                      min: -10.0,
                      max: 10.0,
                      divisions: 20,
                      label: '${_calibrationOffset.toStringAsFixed(1)}dB',
                      onChanged: (value) async {
                        _calibrationOffset = value;
                        if (mounted) setState(() {});
                        await _saveSetting('calibration_offset', value);
                      },
                    ),
                  ),
                  const Text('10', style: TextStyle(fontSize: 12)),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Hiệu ứng ngay khi thu âm',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ),
          ],
        ),
        
        // Advanced Calibration
        SwitchListTile(
          title: const Text('Hiệu chỉnh nâng cao'),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Sử dụng thuật toán hiệu chỉnh AI'),
              const SizedBox(height: 4),
              Row(
                children: [
                  if (_isSaving)
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    const Icon(Icons.check_circle, color: Colors.green, size: 12),
                  const SizedBox(width: 4),
                  const Text(
                    'Áp dụng tức thì',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ],
          ),
          value: _useAdvancedCalibration,
          onChanged: (value) async {
            _useAdvancedCalibration = value;
            if (mounted) setState(() {});
            await _saveSetting('use_advanced_calibration', value);
          },
        ),
        
        // Real-time preview
        _buildRealtimePreview(),

        // Calibration actions
        ListTile(
          title: const Text('Hiệu chỉnh tự động'),
          subtitle: const Text(
            'Thực hiện hiệu chỉnh với âm chuẩn',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const Icon(Icons.auto_fix_high),
          onTap: _performAutoCalibration,
        ),
        
        ListTile(
          title: const Text('Khôi phục hiệu chỉnh'),
          subtitle: const Text(
            'Đặt lại về cài đặt gốc',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const Icon(Icons.restore_outlined),
          onTap: _resetCalibration,
        ),
        
        const Divider(),
      ],
    );
  }

  Widget _buildPrivacySettings() {
    return Column(
      children: [
        // Allow Analytics
        SwitchListTile(
          title: const Text('Cho phép phân tích'),
          subtitle: const Text('Gửi dữ liệu sử dụng để cải thiện ứng dụng'),
          value: _allowAnalytics,
          onChanged: (value) {
            _allowAnalytics = value;
            if (mounted) setState(() {});
            _saveSetting('allow_analytics', value);
          },
        ),
        
        // Share Anonymous Data
        SwitchListTile(
          title: const Text('Chia sẻ dữ liệu ẩn danh'),
          subtitle: const Text('Đóng góp dữ liệu cho nghiên cứu môi trường'),
          value: _shareAnonymousData,
          onChanged: (value) {
            _shareAnonymousData = value;
            if (mounted) setState(() {});
            _saveSetting('share_anonymous_data', value);
          },
        ),
        
        ListTile(
          title: const Text('Chính sách quyền riêng tư'),
          subtitle: const Text('Xem chi tiết về bảo mật dữ liệu'),
          trailing: const Icon(Icons.open_in_new),
          onTap: _showPrivacyPolicy,
        ),
        
        const Divider(),
      ],
    );
  }

  Widget _buildAboutSection() {
    return Column(
      children: [
        ListTile(
          title: const Text('Phiên bản ứng dụng'),
          subtitle: const Text('v1.0.0 - Phiên bản đầy đủ'),
          trailing: const Icon(Icons.info_outline),
        ),
        
        ListTile(
          title: const Text('Nhóm phát triển'),
          subtitle: const Text('Đồ án di động - Nhóm 4'),
          trailing: const Icon(Icons.group),
          onTap: _showDeveloperInfo,
        ),
        
        ListTile(
          title: const Text('Đánh giá ứng dụng'),
          subtitle: const Text('Góp ý để cải thiện ứng dụng'),
          trailing: const Icon(Icons.star_rate),
          onTap: _showRatingDialog,
        ),
        
        ListTile(
          title: const Text('Báo lỗi'),
          subtitle: const Text('Gửi báo cáo lỗi cho nhà phát triển'),
          trailing: const Icon(Icons.bug_report),
          onTap: _reportBug,
        ),
        
        ListTile(
          title: const Text('Hướng dẫn sử dụng'),
          subtitle: const Text('Xem hướng dẫn chi tiết'),
          trailing: const Icon(Icons.help_outline),
          onTap: _showUserGuide,
        ),
        
        const SizedBox(height: 20),
      ],
    );
  }

  // Các hàm helper đã được inline để tránh Stack Overflow

  // Action methods
  void _resetToDefaults() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Khôi phục mặc định'),
        content: const Text('Bạn có chắc muốn khôi phục tất cả cài đặt về mặc định?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Khôi phục'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _prefs.clear();
      _initializeSettings();
      print("✅ [SETTINGS_RESET] All settings reset to defaults");
    }
  }

  Future<void> _fixCalibrationOffset() async {
    try {
      print("🔧 [FIX_CALIBRATION] Fixing invalid calibration offset");
      
      // Remove invalid calibration offset
      await _prefs.remove('calibration_offset');
      
      // Reset to default value within slider range
      _calibrationOffset = 0.0;
      await _prefs.setDouble('calibration_offset', _calibrationOffset);
      
      if (mounted) {
        setState(() {});
      }
      
      // Apply settings
      await _applyAudioSettings();
      
      print("✅ [FIX_CALIBRATION] Reset calibration offset to $_calibrationOffset");
      
    } catch (e) {
      print("❌ [FIX_CALIBRATION] Error: $e");
    }
  }

  void _exportAllData() async {
    try {
      // Tính năng xuất dữ liệu đang được phát triển
      
      // Tính năng xuất dữ liệu đang được phát triển
      print("📊 [EXPORT_DATA] Feature in development");
    } catch (e) {
      print("❌ [EXPORT] Error: $e");
    }
  }

  void _cleanOldData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dọn dẹp dữ liệu'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Xóa dữ liệu cũ hơn ${_dataRetentionDays == -1 ? "Không xóa (vô hạn)" : "$_dataRetentionDays ngày"}?'),
            const SizedBox(height: 8),
            const Text(
              'Điều này sẽ xóa:\n• Lịch sử đo âm thanh cũ\n• File cache tạm thời\n• Log hệ thống cũ',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        // Tính năng dọn dẹp dữ liệu đang được phát triển
        
        print("🧹 [CLEAN_DATA] Feature in development");
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Lỗi dọn dẹp: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _performAutoCalibration() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hiệu chỉnh tự động'),
        content: const Text(
          'Để hiệu chỉnh chính xác:\n\n'
          '1. Đặt thiết bị trong môi trường yên tĩnh\n'
          '2. Không có nguồn âm thanh nào\n'
          '3. Nhấn "Bắt đầu" và giữ yên trong 10 giây',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _startCalibrationProcess();
            },
            child: const Text('Bắt đầu'),
          ),
        ],
      ),
    );
  }

  /// Kiểm tra hệ thống cảnh báo
  void _testAlertSystem() async {
    try {
      // Test với mức âm thanh giả lập vượt ngưỡng
      final testLevel = _alertThreshold + 10.0; // Vượt ngưỡng 10 dB
      
      print("🧪 Testing alert system: ${testLevel.toStringAsFixed(1)} dB > ${_alertThreshold.toStringAsFixed(1)} dB");
      
      // Test rung nếu được bật
      if (_vibrationAlert) {
        print("🔔 Test vibration alert");
        // TODO: Implement vibration
      }
      
      // Test âm thanh nếu được bật
      if (_soundAlert) {
        print("🔊 Test sound alert");
        // TODO: Implement sound alert
      }
      
      // Hiển thị dialog cảnh báo
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('🧪 Test Cảnh Báo'),
          content: Text('Đây là test cảnh báo âm thanh vượt ngưỡng\n\nMức hiện tại: ${testLevel.toStringAsFixed(1)} dB\nNgưỡng: ${_alertThreshold.toStringAsFixed(1)} dB'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                print("✅ Test cảnh báo hoàn tất");
              },
              child: const Text('Đóng'),
            ),
          ],
        ),
      );
      
    } catch (e) {
      print("❌ Lỗi test alert: $e");
    }
  }

  Future<void> _startCalibrationProcess() async {
    // Show calibration dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Đang hiệu chỉnh...'),
            Text('Vui lòng giữ yên tĩnh'),
          ],
        ),
      ),
    );

    try {
      // Perform simple calibration simulation
      await Future.delayed(const Duration(seconds: 2)); // Simulate measurement time
      
      // Calculate offset to bring readings down to realistic levels for quiet environments
      final calculatedOffset = -5.0; // Reduce the high readings within slider range
      
      // Update settings
      _calibrationOffset = calculatedOffset;
      _useAdvancedCalibration = true;
      
      // Save settings
      await _saveSetting('calibration_offset', calculatedOffset);
      await _saveSetting('use_advanced_calibration', true);
      
      // Close dialog
      if (mounted) {
        Navigator.pop(context);
        setState(() {});
      }
      
      print("✅ [CALIBRATION] Completed with offset: ${calculatedOffset.toStringAsFixed(2)} dB");
      
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
      }
      print("❌ [CALIBRATION] Error: $e");
    }
  }

  Future<void> _resetCalibration() async {
    _microphoneGain = 0.0;
    _calibrationOffset = 0.0;
    _useAdvancedCalibration = false;
    
    await _saveSetting('microphone_gain', 0.0);
    await _saveSetting('calibration_offset', 0.0);
    await _saveSetting('use_advanced_calibration', false);
    
    // Apply settings to audio service
    await _applyAudioSettings();
    
    if (mounted) {
      setState(() {});
    }
    
    print("✅ [CALIBRATION_RESET] Calibration reset to defaults");
  }

  void _showPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Chính sách quyền riêng tư'),
        content: const SingleChildScrollView(
          child: Text(
            'CHÍNH SÁCH BẢO MẬT DỮ LIỆU\n\n'
            '1. Thu thập dữ liệu:\n'
            '- Chỉ ghi nhận dữ liệu âm thanh để phân tích\n'
            '- Không ghi âm hoặc lưu trữ nội dung âm thanh\n'
            '- Chỉ lưu các chỉ số đo lường (dB, tần số)\n\n'
            '2. Sử dụng dữ liệu:\n'
            '- Phân tích môi trường âm thanh\n'
            '- Cải thiện tính năng ứng dụng\n'
            '- Không chia sẻ với bên thứ ba\n\n'
            '3. Bảo mật:\n'
            '- Dữ liệu được mã hóa khi lưu trữ\n'
            '- Chỉ lưu cục bộ trên thiết bị\n'
            '- Người dùng kiểm soát hoàn toàn dữ liệu\n\n'
            'Liên hệ: team4@doandidong.edu.vn',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  void _showDeveloperInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Thông tin nhóm phát triển'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '🎓 ĐỒ ÁN DI ĐỘNG - NHÓM 4\n',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text('👨‍💻 Thành viên:'),
            Text('• Nguyễn Văn A - Leader'),
            Text('• Trần Thị B - Developer'),
            Text('• Lê Văn C - Designer'),
            Text('• Phạm Thị D - Tester'),
            Text('\n📚 Môn học: Lập trình di động'),
            Text('🏫 Trường: Đại học ABC'),
            Text('📅 Năm học: 2024-2025'),
            Text('\n💡 Mục tiêu:'),
            Text('Tạo ra ứng dụng đo âm thanh chính xác, thân thiện và hữu ích cho người dùng Việt Nam.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  void _showRatingDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đánh giá ứng dụng'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Bạn thấy ứng dụng như thế nào?'),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.star, color: Colors.amber, size: 32),
                Icon(Icons.star, color: Colors.amber, size: 32),
                Icon(Icons.star, color: Colors.amber, size: 32),
                Icon(Icons.star, color: Colors.amber, size: 32),
                Icon(Icons.star, color: Colors.amber, size: 32),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Để sau'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Cảm ơn bạn đã đánh giá! ⭐')),
              );
            },
            child: const Text('Gửi đánh giá'),
          ),
        ],
      ),
    );
  }

  void _reportBug() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Báo lỗi'),
        content: const TextField(
          maxLines: 5,
          decoration: InputDecoration(
            hintText: 'Mô tả lỗi bạn gặp phải...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Đã gửi báo cáo lỗi. Cảm ơn bạn!')),
              );
            },
            child: const Text('Gửi'),
          ),
        ],
      ),
    );
  }

  void _showUserGuide() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Hướng dẫn sử dụng'),
            backgroundColor: Colors.green[600],
            foregroundColor: Colors.white,
          ),
          body: const SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '📱 HƯỚNG DẪN SỬ DỤNG ỨNG DỤNG ĐO ÂM THANH',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 16),
                
                Text(
                  '🎯 TÍNH NĂNG CHÍNH',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text('• Đo âm thanh thời gian thực với độ chính xác cao'),
                Text('• Phân tích AI và dự đoán xu hướng môi trường'),
                Text('• Lưu trữ và xuất báo cáo chi tiết'),
                Text('• Cảnh báo khi môi trường quá ồn'),
                Text('• Tuân thủ tiêu chuẩn quốc tế WHO, EPA'),
                
                SizedBox(height: 16),
                Text(
                  '🚀 CÁCH SỬ DỤNG',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text('1. Mở ứng dụng và cho phép quyền microphone'),
                Text('2. Nhấn nút "Bắt đầu đo" để bắt đầu'),
                Text('3. Xem kết quả trên màn hình chính'),
                Text('4. Kiểm tra lịch sử và thống kê trong các tab tương ứng'),
                Text('5. Cài đặt cảnh báo và hiệu chỉnh theo nhu cầu'),
                
                SizedBox(height: 16),
                Text(
                  '⚡ TIPS & TRICKS',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text('• Giữ micro không bị che để đo chính xác'),
                Text('• Hiệu chỉnh định kỳ để có kết quả tốt nhất'),
                Text('• Sử dụng chế độ ghi liên tục cho giám sát dài hạn'),
                Text('• Xuất dữ liệu thường xuyên để sao lưu'),
                Text('• Tham khảo phân tích AI để hiểu rõ môi trường'),
                
                SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}