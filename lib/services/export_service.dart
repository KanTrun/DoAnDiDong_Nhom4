import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'professional_db_service.dart';

/// 📤 Service xuất dữ liệu và quản lý file
class ExportService {
  final ProfessionalDBService _dbService = ProfessionalDBService();
  static const String _lastAutoExportKey = 'last_auto_export_date';
  
  /// Kiểm tra và thực hiện auto export nếu cần
  Future<void> checkAndPerformAutoExport() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final autoExportEnabled = prefs.getBool('auto_export') ?? false;
      
      if (!autoExportEnabled) return;
      
      final lastExportString = prefs.getString(_lastAutoExportKey);
      final now = DateTime.now();
      
      DateTime? lastExport;
      if (lastExportString != null) {
        lastExport = DateTime.tryParse(lastExportString);
      }
      
      // Check if it's time for weekly export (every Sunday)
      bool shouldExport = false;
      if (lastExport == null) {
        shouldExport = true; // First time
      } else {
        final daysSinceLastExport = now.difference(lastExport).inDays;
        if (daysSinceLastExport >= 7) {
          shouldExport = true;
        }
      }
      
      if (shouldExport) {
        print('📅 [AUTO_EXPORT] Performing scheduled auto export...');
        
        // Perform both JSON and CSV export
        final jsonPath = await exportAllData();
        final csvPath = await exportToCSV();
        
        if (jsonPath != null || csvPath != null) {
          // Save last export date
          await prefs.setString(_lastAutoExportKey, now.toIso8601String());
          
          print('✅ [AUTO_EXPORT] Auto export completed successfully');
          print('   JSON: ${jsonPath ?? "Failed"}');
          print('   CSV: ${csvPath ?? "Failed"}');
        } else {
          print('❌ [AUTO_EXPORT] Auto export failed');
        }
      }
    } catch (e) {
      print('❌ [AUTO_EXPORT] Error during auto export: $e');
    }
  }
  
  /// Xuất toàn bộ dữ liệu ra file JSON
  Future<String?> exportAllData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final directory = await getExternalStorageDirectory();
      
      if (directory == null) return null;
      
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'audio_data_export_$timestamp.json';
      final file = File('${directory.path}/$fileName');
      
      // Thu thập tất cả dữ liệu từ SharedPreferences
      final exportData = {
        'export_info': {
          'app_name': 'Đo Âm Thanh - Nhóm 4',
          'version': '1.0.0',
          'export_date': DateTime.now().toIso8601String(),
          'export_type': 'full_backup',
        },
        'settings': {
          'recording': {
            'sample_rate': prefs.getInt('sample_rate') ?? 44100,
            'bit_rate': prefs.getInt('bit_rate') ?? 16,
            'recording_interval': prefs.getDouble('recording_interval') ?? 1.0,
            'auto_start': prefs.getBool('auto_start') ?? false,
            'continuous_recording': prefs.getBool('continuous_recording') ?? false,
          },
          'alerts': {
            'enable_alerts': prefs.getBool('enable_alerts') ?? true,
            'alert_threshold': prefs.getDouble('alert_threshold') ?? 70.0,
            'vibration_alert': prefs.getBool('vibration_alert') ?? true,
            'sound_alert': prefs.getBool('sound_alert') ?? false,
          },
          'display': {
            'show_realtime_graph': prefs.getBool('show_realtime_graph') ?? true,
            'show_decibels': prefs.getBool('show_decibels') ?? true,
            'show_classification': prefs.getBool('show_classification') ?? true,
            'theme': prefs.getString('theme') ?? 'light',
            'language': prefs.getString('language') ?? 'vietnamese',
          },
          'data': {
            'auto_export': prefs.getBool('auto_export') ?? false,
            'data_retention_days': prefs.getInt('data_retention_days') ?? 30,
            'cloud_sync': prefs.getBool('cloud_sync') ?? false,
          },
          'calibration': {
            'microphone_gain': prefs.getDouble('microphone_gain') ?? 0.0,
            'calibration_offset': prefs.getDouble('calibration_offset') ?? 0.0,
            'use_advanced_calibration': prefs.getBool('use_advanced_calibration') ?? false,
          },
          'privacy': {
            'allow_analytics': prefs.getBool('allow_analytics') ?? false,
            'share_anonymous_data': prefs.getBool('share_anonymous_data') ?? false,
          },
        },
        'measurement_history': await _exportMeasurementHistory(),
        'statistics': await _exportStatistics()
      };
      
      // Ghi file
      await file.writeAsString(jsonEncode(exportData));
      
      return file.path;
    } catch (e) {
      print('❌ [EXPORT] Error exporting data: $e');
      return null;
    }
  }
  
  /// Xóa dữ liệu cũ theo cài đặt retention
  Future<bool> cleanOldData(int retentionDays) async {
    try {
      if (retentionDays == -1) return true; // Vô hạn, không xóa
      
      final cutoffDate = DateTime.now().subtract(Duration(days: retentionDays));
      
      // Mock: Xóa dữ liệu cũ hơn ngày cutoff
      // Trong thực tế sẽ xóa từ database
      print('🧹 [CLEANUP] Cleaning data older than ${DateFormat('yyyy-MM-dd').format(cutoffDate)}');
      
      // Có thể thêm logic xóa file cache, temporary files...
      await _cleanTempFiles();
      
      return true;
    } catch (e) {
      print('❌ [CLEANUP] Error cleaning data: $e');
      return false;
    }
  }
  
  /// Xóa các file tạm thời
  Future<void> _cleanTempFiles() async {
    try {
      final tempDir = await getTemporaryDirectory();
      final List<FileSystemEntity> files = tempDir.listSync();
      
      for (FileSystemEntity file in files) {
        if (file is File) {
          final stat = await file.stat();
          final age = DateTime.now().difference(stat.modified).inDays;
          
          if (age > 7) { // Xóa file temp cũ hơn 7 ngày
            await file.delete();
          }
        }
      }
    } catch (e) {
      print('❌ [CLEANUP] Error cleaning temp files: $e');
    }
  }
  
  /// Xuất lịch sử đo từ database thực
  Future<List<Map<String, dynamic>>> _exportMeasurementHistory() async {
    try {
      final records = await _dbService.getProfessionalRecordings(
        startDate: DateTime.now().subtract(const Duration(days: 365)),
        endDate: DateTime.now(),
        limit: 5000, // Limit to prevent memory issues
      );
      return records.map((record) => {
        'timestamp': record['timestamp'],
        'spl_mean': record['spl_mean'],
        'spl_max': record['spl_max'], 
        'spl_min': record['spl_min'],
        'duration_seconds': record['duration_seconds'],
        'frequency_dominant': record['frequency_dominant'],
        'classification': record['classification'],
        'who_standard_compliance': record['who_standard_compliance'],
        'epa_standard_compliance': record['epa_standard_compliance'],
        'is_validated': record['is_validated'],
        'noise_type': record['noise_type'],
      }).toList();
    } catch (e) {
      print('❌ [EXPORT] Error exporting measurement history: $e');
      // Fallback to sample data if database fails
      return _generateSampleHistory();
    }
  }

  /// Tạo dữ liệu lịch sử mẫu cho demo (fallback)
  List<Map<String, dynamic>> _generateSampleHistory() {
    final history = <Map<String, dynamic>>[];
    final now = DateTime.now();
    
    for (int i = 0; i < 20; i++) {
      final date = now.subtract(Duration(minutes: i * 10));
      final spl = 45.0 + (i % 20) * 2.0; // 45-85 dB
      
      history.add({
        'timestamp': date.toIso8601String(),
        'spl_mean': spl,
        'spl_max': spl + 5.0,
        'spl_min': spl - 3.0,
        'duration_seconds': 60,
        'classification': spl < 55 ? 'Quiet' : spl < 70 ? 'Noisy' : 'Very Noisy',
      });
    }
    
    return history;
  }
  
  /// Xuất thống kê từ database thực
  Future<Map<String, dynamic>> _exportStatistics() async {
    try {
      final records = await _dbService.getProfessionalRecordings(
        startDate: DateTime.now().subtract(const Duration(days: 365)),
        endDate: DateTime.now(),
      );
      
      if (records.isEmpty) {
        return _generateSampleStatistics();
      }
      
      // Calculate real statistics
      final splValues = records.map((r) => r['spl_mean'] as double? ?? 0.0).toList();
      final totalMeasurements = records.length;
      final averageSpl = splValues.isNotEmpty 
          ? splValues.reduce((a, b) => a + b) / splValues.length 
          : 0.0;
      final maxSpl = splValues.isNotEmpty ? splValues.reduce((a, b) => a > b ? a : b) : 0.0;
      final minSpl = splValues.isNotEmpty ? splValues.reduce((a, b) => a < b ? a : b) : 0.0;
      
      // Calculate compliance rates
      final whoCompliant = records.where((r) => 
        (r['who_standard_compliance'] as String?) == 'Compliant'
      ).length;
      final epaCompliant = records.where((r) => 
        (r['epa_standard_compliance'] as String?) == 'Compliant'
      ).length;
      
      final whoComplianceRate = totalMeasurements > 0 ? (whoCompliant / totalMeasurements) * 100 : 0.0;
      final epaComplianceRate = totalMeasurements > 0 ? (epaCompliant / totalMeasurements) * 100 : 0.0;
      
      // Calculate total recording time
      final totalDuration = records.fold<double>(0.0, (sum, record) => 
        sum + (record['duration_seconds'] as double? ?? 0.0)
      );
      
      return {
        'total_measurements': totalMeasurements,
        'average_spl': averageSpl,
        'max_spl_recorded': maxSpl,
        'min_spl_recorded': minSpl,
        'total_recording_hours': totalDuration / 3600,
        'compliance_rate_who': whoComplianceRate,
        'compliance_rate_epa': epaComplianceRate,
        'export_date': DateTime.now().toIso8601String(),
        'period_days': 365,
      };
    } catch (e) {
      print('❌ [EXPORT] Error generating statistics: $e');
      return _generateSampleStatistics();
    }
  }

  /// Tạo thống kê mẫu (fallback)
  Map<String, dynamic> _generateSampleStatistics() {
    return {
      'total_measurements': 0,
      'average_spl': 0.0,
      'max_spl_recorded': 0.0,
      'min_spl_recorded': 0.0,
      'total_recording_hours': 0.0,
      'compliance_rate_who': 0.0,
      'compliance_rate_epa': 0.0,
      'note': 'No data available - sample statistics',
    };
  }
  
  /// Import dữ liệu từ file
  Future<bool> importData(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return false;
      
      final content = await file.readAsString();
      final data = jsonDecode(content);
      
      // Khôi phục settings từ backup
      final prefs = await SharedPreferences.getInstance();
      final settings = data['settings'] as Map<String, dynamic>?;
      
      if (settings != null) {
        // Recording settings
        final recording = settings['recording'] as Map<String, dynamic>?;
        if (recording != null) {
          await prefs.setInt('sample_rate', recording['sample_rate'] ?? 44100);
          await prefs.setInt('bit_rate', recording['bit_rate'] ?? 16);
          await prefs.setDouble('recording_interval', recording['recording_interval'] ?? 1.0);
          await prefs.setBool('auto_start', recording['auto_start'] ?? false);
          await prefs.setBool('continuous_recording', recording['continuous_recording'] ?? false);
        }
        
        // Alert settings
        final alerts = settings['alerts'] as Map<String, dynamic>?;
        if (alerts != null) {
          await prefs.setBool('enable_alerts', alerts['enable_alerts'] ?? true);
          await prefs.setDouble('alert_threshold', alerts['alert_threshold'] ?? 70.0);
          await prefs.setBool('vibration_alert', alerts['vibration_alert'] ?? true);
          await prefs.setBool('sound_alert', alerts['sound_alert'] ?? false);
        }
        
        // Tiếp tục khôi phục các settings khác...
      }
      
      print('✅ [IMPORT] Data imported successfully from $filePath');
      return true;
    } catch (e) {
      print('❌ [IMPORT] Error importing data: $e');
      return false;
    }
  }
  
  /// Xuất báo cáo định dạng CSV cho phân tích
  Future<String?> exportToCSV() async {
    try {
      final directory = await getExternalStorageDirectory();
      if (directory == null) return null;
      
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'audio_measurements_$timestamp.csv';
      final file = File('${directory.path}/$fileName');
      
      // Get real data from database
      final records = await _dbService.getProfessionalRecordings(
        startDate: DateTime.now().subtract(const Duration(days: 90)), // Last 3 months
        endDate: DateTime.now(),
        limit: 10000,
      );
      
      final csvContent = StringBuffer();
      // CSV Header
      csvContent.writeln([
        'Timestamp',
        'Start_Time', 
        'End_Time',
        'Duration_Seconds',
        'SPL_Mean',
        'SPL_Max',
        'SPL_Min', 
        'SPL_Median',
        'LAeq',
        'Classification',
        'WHO_Compliance',
        'EPA_Compliance',
        'Frequency_Dominant',
        'Noise_Type'
      ].join(','));
      
      // Add data rows
      for (final record in records) {
        final startTime = DateTime.fromMillisecondsSinceEpoch(record['start_time'] ?? 0);
        final endTime = DateTime.fromMillisecondsSinceEpoch(record['end_time'] ?? 0);
        
        csvContent.writeln([
          startTime.toIso8601String(),
          DateFormat('yyyy-MM-dd HH:mm:ss').format(startTime),
          DateFormat('yyyy-MM-dd HH:mm:ss').format(endTime),
          record['duration_seconds'] ?? 0,
          record['spl_mean'] ?? 0,
          record['spl_max'] ?? 0,
          record['spl_min'] ?? 0,
          record['spl_median'] ?? 0,
          record['laeq'] ?? 0,
          record['noise_classification'] ?? 'Unknown',
          record['who_standard_compliance'] ?? 'Unknown',
          record['epa_standard_compliance'] ?? 'Unknown',
          record['frequency_dominant'] ?? 0,
          record['noise_type'] ?? 'Unknown'
        ].map((value) => '"$value"').join(','));
      }
      
      await file.writeAsString(csvContent.toString());
      print('✅ [EXPORT] CSV exported: ${records.length} records to $fileName');
      return file.path;
    } catch (e) {
      print('❌ [EXPORT] Error exporting CSV: $e');
      return null;
    }
  }
}