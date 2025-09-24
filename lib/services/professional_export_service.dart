import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'professional_db_service.dart';

/// Professional Export Service - Xuất dữ liệu theo chuẩn quốc tế
/// Hỗ trợ CSV, JSON, XML, PDF reports tuân thủ WHO/EPA standards
class ProfessionalExportService {
  static final ProfessionalExportService _instance = ProfessionalExportService._();
  ProfessionalExportService._();
  factory ProfessionalExportService() => _instance;

  final ProfessionalDBService _dbService = ProfessionalDBService();

  /// Export dữ liệu dạng CSV theo chuẩn scientific reporting
  Future<File> exportToCSV({
    List<Map<String, dynamic>>? recordings,
    DateTime? startDate,
    DateTime? endDate,
    String? filename,
  }) async {
    recordings ??= await _dbService.getProfessionalRecordings(
      startDate: startDate,
      endDate: endDate,
    );

    final dir = await getApplicationDocumentsDirectory();
    final exportDir = Directory(p.join(dir.path, 'NoiseMonitor_Exports', 'CSV'));
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }

    filename ??= 'noise_measurement_${DateTime.now().toIso8601String().split('T')[0]}.csv';
    final file = File(p.join(exportDir.path, filename));

    // CSV Header theo chuẩn scientific data
    final csvContent = StringBuffer();
    csvContent.writeln([
      'Session_ID',
      'Start_DateTime',
      'End_DateTime',
      'Duration_Seconds',
      'SPL_Min_dB',
      'SPL_Max_dB', 
      'SPL_Mean_dB',
      'SPL_Median_dB',
      'LAeq_dB',
      'Dominant_Frequency_Hz',
      'Frequency_Peak_Hz',
      'Noise_Classification',
      'Environmental_Impact',
      'WHO_Standard_Compliance',
      'EPA_Standard_Compliance',
      'Sample_Rate_Hz',
      'Bit_Depth',
      'Device_Info',
      'Location_Info',
      'Weather_Condition',
      'Notes',
      'Measurement_Date',
    ].map((h) => '"$h"').join(','));

    // Data rows
    for (final record in recordings) {
      final row = [
        record['session_id'] ?? '',
        _formatDateTime(record['start_time']),
        _formatDateTime(record['end_time']),
        record['duration_seconds']?.toString() ?? '',
        record['spl_min']?.toString() ?? '',
        record['spl_max']?.toString() ?? '',
        record['spl_mean']?.toString() ?? '',
        record['spl_median']?.toString() ?? '',
        record['laeq']?.toString() ?? '',
        record['dominant_frequency']?.toString() ?? '',
        record['frequency_peak']?.toString() ?? '',
        record['noise_classification'] ?? '',
        record['environmental_impact'] ?? '',
        record['who_standard_compliance'] ?? '',
        record['epa_standard_compliance'] ?? '',
        record['sample_rate']?.toString() ?? '',
        record['bit_depth']?.toString() ?? '',
        record['device_info'] ?? '',
        record['location_info'] ?? '',
        record['weather_condition'] ?? '',
        record['notes'] ?? '',
        _formatDateTime(record['created_at']),
      ];
      csvContent.writeln(row.map((cell) => '"${cell.toString().replaceAll('"', '""')}"').join(','));
    }

    await file.writeAsString(csvContent.toString(), encoding: utf8);

    // Record export in database
    for (final record in recordings) {
      await _dbService.recordExport(
        recordingId: record['id'],
        exportType: 'CSV',
        filePath: file.path,
        fileSize: await file.length(),
      );
    }

    return file;
  }

  /// Export dạng JSON với metadata đầy đủ
  Future<File> exportToJSON({
    List<Map<String, dynamic>>? recordings,
    DateTime? startDate,
    DateTime? endDate,
    String? filename,
    bool includeDetailedMeasurements = false,
  }) async {
    recordings ??= await _dbService.getProfessionalRecordings(
      startDate: startDate,
      endDate: endDate,
    );

    final dir = await getApplicationDocumentsDirectory();
    final exportDir = Directory(p.join(dir.path, 'NoiseMonitor_Exports', 'JSON'));
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }

    filename ??= 'noise_measurement_${DateTime.now().toIso8601String().split('T')[0]}.json';
    final file = File(p.join(exportDir.path, filename));

    // JSON structure theo chuẩn scientific data format
    final jsonData = <String, dynamic>{
      'export_metadata': {
        'export_date': DateTime.now().toIso8601String(),
        'export_version': '1.0',
        'standard_compliance': ['IEC 61672 Class 2', 'WHO Guidelines', 'EPA Standards'],
        'data_format': 'Professional Noise Monitoring Data',
        'total_recordings': recordings.length,
        'date_range': {
          'start': startDate?.toIso8601String(),
          'end': endDate?.toIso8601String(),
        }
      },
      'measurement_parameters': {
        'frequency_weighting': 'A-weighted',
        'time_weighting': 'Fast (125ms)',
        'calibration_reference': '94 dB SPL @ 1kHz',
        'measurement_uncertainty': '±1.5 dB',
      },
      'recordings': <Map<String, dynamic>>[]
    };

    // Process each recording
    for (final record in recordings) {
      final recordingData = {
        'id': record['id'],
        'session_info': {
          'session_id': record['session_id'],
          'start_time': _formatDateTime(record['start_time']),
          'end_time': _formatDateTime(record['end_time']),
          'duration_seconds': record['duration_seconds'],
        },
        'acoustic_measurements': {
          'spl': {
            'minimum_dB': record['spl_min'],
            'maximum_dB': record['spl_max'],
            'mean_dB': record['spl_mean'],
            'median_dB': record['spl_median'],
          },
          'laeq': {
            'overall_dB': record['laeq'],
            'short_term_dB': record['laeq_short'],
            'long_term_dB': record['laeq_long'],
          },
          'frequency_analysis': {
            'dominant_frequency_hz': record['dominant_frequency'],
            'peak_frequency_hz': record['frequency_peak'],
            'frequency_range': {
              'low_hz': record['frequency_range_low'],
              'high_hz': record['frequency_range_high'],
            }
          }
        },
        'environmental_classification': {
          'noise_type': record['noise_classification'],
          'environmental_impact': record['environmental_impact'],
          'who_compliance': record['who_standard_compliance'],
          'epa_compliance': record['epa_standard_compliance'],
        },
        'technical_parameters': {
          'sample_rate_hz': record['sample_rate'],
          'bit_depth': record['bit_depth'],
          'channels': record['channels'],
        },
        'metadata': {
          'device_info': record['device_info'],
          'location_info': record['location_info'],
          'weather_condition': record['weather_condition'],
          'notes': record['notes'],
          'measurement_date': _formatDateTime(record['created_at']),
        }
      };

      // Include detailed measurements if requested
      if (includeDetailedMeasurements) {
        final details = await _dbService.getMeasurementDetails(record['id']);
        recordingData['detailed_measurements'] = details.map((detail) => {
          'timestamp': _formatDateTime(detail['timestamp']),
          'spl_db': detail['spl_value'],
          'laeq_instantaneous': detail['laeq_instantaneous'],
          'frequency_spectrum': detail['frequency_data'] != null 
            ? jsonDecode(detail['frequency_data']) : null,
          'octave_bands': detail['octave_band_data'] != null 
            ? jsonDecode(detail['octave_band_data']) : null,
        }).toList();
      }

      (jsonData['recordings'] as List<Map<String, dynamic>>).add(recordingData);
    }

    // Write JSON file với pretty formatting
    final encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(jsonData), encoding: utf8);

    // Record export
    for (final record in recordings) {
      await _dbService.recordExport(
        recordingId: record['id'],
        exportType: 'JSON',
        filePath: file.path,
        fileSize: await file.length(),
      );
    }

    return file;
  }

  /// Export Professional Statistical Report
  Future<File> exportStatisticalReport({
    DateTime? startDate,
    DateTime? endDate,
    String? filename,
  }) async {
    final stats = await _dbService.getAdvancedStatistics(
      startDate: startDate,
      endDate: endDate,
    );

    final dir = await getApplicationDocumentsDirectory();
    final exportDir = Directory(p.join(dir.path, 'NoiseMonitor_Exports', 'Reports'));
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }

    filename ??= 'statistical_report_${DateTime.now().toIso8601String().split('T')[0]}.json';
    final file = File(p.join(exportDir.path, filename));

    // Professional statistical report structure
    final reportData = {
      'report_metadata': {
        'title': 'Professional Noise Monitoring Statistical Report',
        'generated_date': DateTime.now().toIso8601String(),
        'report_period': {
          'start_date': startDate?.toIso8601String(),
          'end_date': endDate?.toIso8601String(),
        },
        'standards_reference': [
          'IEC 61672-1:2013 Electroacoustics',
          'WHO Environmental Noise Guidelines 2018',
          'EPA Noise Control Act Guidelines',
        ]
      },
      'executive_summary': _generateExecutiveSummary(stats),
      'statistical_analysis': stats,
      'recommendations': _generateRecommendations(stats),
      'compliance_assessment': _assessCompliance(stats),
    };

    final encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(reportData), encoding: utf8);

    return file;
  }

  /// Export dữ liệu cho compliance reporting
  Future<File> exportComplianceReport({
    DateTime? startDate,
    DateTime? endDate,
    String? filename,
  }) async {
    final recordings = await _dbService.getProfessionalRecordings(
      startDate: startDate,
      endDate: endDate,
    );

    final dir = await getApplicationDocumentsDirectory();
    final exportDir = Directory(p.join(dir.path, 'NoiseMonitor_Exports', 'Compliance'));
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }

    filename ??= 'compliance_report_${DateTime.now().toIso8601String().split('T')[0]}.json';
    final file = File(p.join(exportDir.path, filename));

    // Analyze compliance
    final whoCompliant = recordings.where((r) => r['who_standard_compliance'] == 'Compliant').length;
    final epaCompliant = recordings.where((r) => r['epa_standard_compliance'] == 'Compliant').length;
    final totalRecordings = recordings.length;

    final complianceReport = {
      'compliance_summary': {
        'assessment_date': DateTime.now().toIso8601String(),
        'total_measurements': totalRecordings,
        'who_guidelines_compliance': {
          'compliant_measurements': whoCompliant,
          'non_compliant_measurements': totalRecordings - whoCompliant,
          'compliance_rate_percent': totalRecordings > 0 ? (whoCompliant / totalRecordings * 100).toStringAsFixed(2) : '0.00',
        },
        'epa_standards_compliance': {
          'compliant_measurements': epaCompliant,
          'non_compliant_measurements': totalRecordings - epaCompliant,
          'compliance_rate_percent': totalRecordings > 0 ? (epaCompliant / totalRecordings * 100).toStringAsFixed(2) : '0.00',
        }
      },
      'detailed_analysis': recordings.map((record) => {
        'measurement_id': record['id'],
        'datetime': _formatDateTime(record['start_time']),
        'spl_mean_db': record['spl_mean'],
        'laeq_db': record['laeq'],
        'classification': record['noise_classification'],
        'who_compliance_status': record['who_standard_compliance'],
        'epa_compliance_status': record['epa_standard_compliance'],
        'environmental_impact': record['environmental_impact'],
      }).toList(),
      'recommendations': _generateComplianceRecommendations(recordings),
    };

    final encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(complianceReport), encoding: utf8);

    return file;
  }

  /// Get export directory path
  Future<String> getExportDirectory() async {
    final dir = await getApplicationDocumentsDirectory();
    final exportDir = Directory(p.join(dir.path, 'NoiseMonitor_Exports'));
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }
    return exportDir.path;
  }

  /// List all exported files
  Future<List<Map<String, dynamic>>> getExportHistory() async {
    final dir = await getApplicationDocumentsDirectory();
    final exportDir = Directory(p.join(dir.path, 'NoiseMonitor_Exports'));
    
    if (!await exportDir.exists()) return [];

    final files = <Map<String, dynamic>>[];
    
    await for (final entity in exportDir.list(recursive: true)) {
      if (entity is File) {
        final stat = await entity.stat();
        files.add({
          'filename': p.basename(entity.path),
          'path': entity.path,
          'size_bytes': stat.size,
          'created_date': stat.modified.toIso8601String(),
          'type': p.extension(entity.path).toUpperCase().substring(1),
        });
      }
    }

    files.sort((a, b) => b['created_date'].compareTo(a['created_date']));
    return files;
  }

  // Helper methods
  String _formatDateTime(dynamic timestamp) {
    if (timestamp == null) return '';
    final dateTime = timestamp is int 
      ? DateTime.fromMillisecondsSinceEpoch(timestamp)
      : DateTime.parse(timestamp.toString());
    return dateTime.toIso8601String();
  }

  Map<String, dynamic> _generateExecutiveSummary(Map<String, dynamic> stats) {
    final basic = stats['basic'] as Map<String, dynamic>? ?? {};
    
    return {
      'total_monitoring_sessions': basic['total_recordings'] ?? 0,
      'average_noise_level_db': basic['avg_spl']?.toStringAsFixed(1) ?? 'N/A',
      'peak_noise_level_db': basic['max_spl']?.toStringAsFixed(1) ?? 'N/A',
      'total_monitoring_hours': basic['total_duration'] != null 
        ? (basic['total_duration'] / 3600).toStringAsFixed(1) : 'N/A',
      'primary_noise_sources': _getPrimaryNoiseSources((stats['classification'] as List?)?.cast<Map<String, dynamic>>() ?? []),
    };
  }

  List<String> _getPrimaryNoiseSources(List<Map<String, dynamic>> classifications) {
    if (classifications.isEmpty) return ['No data available'];
    
    classifications.sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));
    return classifications.take(3).map((c) => c['noise_classification'].toString()).toList();
  }

  List<String> _generateRecommendations(Map<String, dynamic> stats) {
    final basic = stats['basic'] as Map<String, dynamic>? ?? {};
    final avgSpl = basic['avg_spl'] as double? ?? 0.0;
    
    final recommendations = <String>[];
    
    if (avgSpl > 70) {
      recommendations.add('Average noise levels exceed WHO recommended limits. Consider noise reduction measures.');
    }
    
    if (avgSpl > 85) {
      recommendations.add('CRITICAL: Noise levels may cause hearing damage. Immediate action required.');
    }
    
    if (avgSpl < 35) {
      recommendations.add('Environment meets excellent acoustic standards.');
    }
    
    recommendations.add('Continue regular monitoring to track trends and ensure compliance.');
    
    return recommendations;
  }

  Map<String, dynamic> _assessCompliance(Map<String, dynamic> stats) {
    final basic = stats['basic'] as Map<String, dynamic>? ?? {};
    final avgSpl = basic['avg_spl'] as double? ?? 0.0;
    
    return {
      'who_guidelines': {
        'day_time_limit_db': 55,
        'night_time_limit_db': 40,
        'current_average_db': avgSpl.toStringAsFixed(1),
        'compliance_status': avgSpl <= 55 ? 'Compliant' : 'Non-Compliant',
      },
      'epa_standards': {
        'residential_limit_db': 55,
        'commercial_limit_db': 65,
        'current_average_db': avgSpl.toStringAsFixed(1),
        'compliance_status': avgSpl <= 65 ? 'Compliant' : 'Non-Compliant',
      }
    };
  }

  List<String> _generateComplianceRecommendations(List<Map<String, dynamic>> recordings) {
    final recommendations = <String>[];
    
    final highNoiseRecordings = recordings.where((r) => 
      (r['spl_mean'] as double?) != null && r['spl_mean'] > 70).length;
    
    if (highNoiseRecordings > 0) {
      recommendations.add('${highNoiseRecordings} measurements exceeded recommended noise levels.');
      recommendations.add('Implement noise control measures during peak periods.');
    }
    
    final nonCompliantWho = recordings.where((r) => 
      r['who_standard_compliance'] == 'Non-Compliant').length;
    
    if (nonCompliantWho > 0) {
      recommendations.add('${nonCompliantWho} measurements do not meet WHO guidelines.');
      recommendations.add('Review WHO Environmental Noise Guidelines for specific recommendations.');
    }
    
    if (recommendations.isEmpty) {
      recommendations.add('All measurements meet current compliance standards.');
      recommendations.add('Maintain current noise management practices.');
    }
    
    return recommendations;
  }
}