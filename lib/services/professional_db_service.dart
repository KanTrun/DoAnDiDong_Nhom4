import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'dart:convert';

/// Professional Database Service với tính năng nâng cao
/// Hỗ trợ lưu trữ dữ liệu audio theo chuẩn quốc tế
class ProfessionalDBService {
  static final ProfessionalDBService _instance = ProfessionalDBService._();
  ProfessionalDBService._();
  factory ProfessionalDBService() => _instance;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'professional_noise_monitor.db');
    
    _db = await openDatabase(
      path,
      version: 3, // Nâng cấp database version
      onCreate: _createTables,
      onUpgrade: _upgradeTables,
    );
    
    return _db!;
  }

  /// Tạo các bảng database theo chuẩn chuyên nghiệp
  Future<void> _createTables(Database db, int version) async {
    // Bảng recordings chính với đầy đủ thông tin
    await db.execute('''
      CREATE TABLE IF NOT EXISTS professional_recordings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id TEXT NOT NULL,
        start_time INTEGER NOT NULL,
        end_time INTEGER NOT NULL,
        duration_seconds REAL NOT NULL,
        
        -- SPL Measurements (Sound Pressure Level)
        spl_min REAL NOT NULL,
        spl_max REAL NOT NULL,
        spl_mean REAL NOT NULL,
        spl_median REAL NOT NULL,
        
        -- LAeq (A-weighted equivalent level) 
        laeq REAL NOT NULL,
        laeq_short REAL,
        laeq_long REAL,
        
        -- Frequency Analysis
        dominant_frequency REAL,
        frequency_peak REAL,
        frequency_range_low REAL,
        frequency_range_high REAL,
        
        -- Environmental Classification
        noise_classification TEXT NOT NULL,
        environmental_impact TEXT,
        who_standard_compliance TEXT,
        epa_standard_compliance TEXT,
        
        -- Technical Data
        sample_rate INTEGER DEFAULT 48000,
        bit_depth INTEGER DEFAULT 16,
        channels INTEGER DEFAULT 1,
        
        -- Metadata
        device_info TEXT,
        location_info TEXT,
        weather_condition TEXT,
        notes TEXT,
        
        -- Export & Compliance
        exported BOOLEAN DEFAULT FALSE,
        report_generated BOOLEAN DEFAULT FALSE,
        compliance_checked BOOLEAN DEFAULT FALSE,
        
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
    ''');

    // Bảng detailed measurements cho từng giây
    await db.execute('''
      CREATE TABLE IF NOT EXISTS measurement_details (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        recording_id INTEGER NOT NULL,
        timestamp INTEGER NOT NULL,
        spl_value REAL NOT NULL,
        laeq_instantaneous REAL,
        frequency_data TEXT, -- JSON string của frequency spectrum
        octave_band_data TEXT, -- JSON của 1/3 octave analysis
        
        FOREIGN KEY (recording_id) REFERENCES professional_recordings (id)
      );
    ''');

    // Bảng calibration data
    await db.execute('''
      CREATE TABLE IF NOT EXISTS calibration_data (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        device_id TEXT NOT NULL,
        calibration_factor REAL NOT NULL,
        reference_spl REAL NOT NULL,
        calibration_date INTEGER NOT NULL,
        is_active BOOLEAN DEFAULT TRUE,
        notes TEXT
      );
    ''');

    // Bảng export history
    await db.execute('''
      CREATE TABLE IF NOT EXISTS export_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        recording_id INTEGER NOT NULL,
        export_type TEXT NOT NULL, -- 'CSV', 'PDF', 'JSON', 'XML'
        file_path TEXT NOT NULL,
        export_date INTEGER NOT NULL,
        file_size INTEGER,
        
        FOREIGN KEY (recording_id) REFERENCES professional_recordings (id)
      );
    ''');

    // Tạo indexes để tối ưu performance
    await db.execute('CREATE INDEX idx_recordings_date ON professional_recordings(start_time, end_time);');
    await db.execute('CREATE INDEX idx_recordings_classification ON professional_recordings(noise_classification);');
    await db.execute('CREATE INDEX idx_measurements_recording ON measurement_details(recording_id, timestamp);');
  }

  Future<void> _upgradeTables(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 3) {
      await _createTables(db, newVersion);
    }
  }

  /// Lưu professional recording với đầy đủ metadata
  Future<int> insertProfessionalRecording({
    required String sessionId,
    required DateTime startTime,
    required DateTime endTime,
    required double duration,
    required Map<String, double> splData, // min, max, mean, median
    required double laeq,
    required String noiseClassification,
    Map<String, double>? frequencyData,
    Map<String, dynamic>? environmentalData,
    Map<String, dynamic>? technicalData,
    String? notes,
  }) async {
    final db = await database;
    
    final now = DateTime.now().millisecondsSinceEpoch;
    
    return await db.insert('professional_recordings', {
      'session_id': sessionId,
      'start_time': startTime.millisecondsSinceEpoch,
      'end_time': endTime.millisecondsSinceEpoch,
      'duration_seconds': duration,
      
      // SPL Data
      'spl_min': splData['min'] ?? 0.0,
      'spl_max': splData['max'] ?? 0.0,
      'spl_mean': splData['mean'] ?? 0.0,
      'spl_median': splData['median'] ?? 0.0,
      
      // LAeq
      'laeq': laeq,
      'laeq_short': frequencyData?['laeq_short'],
      'laeq_long': frequencyData?['laeq_long'],
      
      // Frequency
      'dominant_frequency': frequencyData?['dominant'],
      'frequency_peak': frequencyData?['peak'],
      'frequency_range_low': frequencyData?['range_low'],
      'frequency_range_high': frequencyData?['range_high'],
      
      // Classification
      'noise_classification': noiseClassification,
      'environmental_impact': environmentalData?['impact'],
      'who_standard_compliance': environmentalData?['who_compliance'],
      'epa_standard_compliance': environmentalData?['epa_compliance'],
      
      // Technical
      'sample_rate': technicalData?['sample_rate'] ?? 48000,
      'bit_depth': technicalData?['bit_depth'] ?? 16,
      'channels': technicalData?['channels'] ?? 1,
      
      // Metadata
      'device_info': technicalData?['device_info'],
      'location_info': environmentalData?['location'],
      'weather_condition': environmentalData?['weather'],
      'notes': notes,
      
      'created_at': now,
      'updated_at': now,
    });
  }

  /// Lưu measurement details cho real-time analysis
  Future<void> insertMeasurementDetails({
    required int recordingId,
    required DateTime timestamp,
    required double splValue,
    double? laeqInstantaneous,
    Map<String, dynamic>? frequencySpectrum,
    Map<String, dynamic>? octaveBandData,
  }) async {
    final db = await database;
    
    await db.insert('measurement_details', {
      'recording_id': recordingId,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'spl_value': splValue,
      'laeq_instantaneous': laeqInstantaneous,
      'frequency_data': frequencySpectrum != null ? jsonEncode(frequencySpectrum) : null,
      'octave_band_data': octaveBandData != null ? jsonEncode(octaveBandData) : null,
    });
  }

  /// Lấy recordings với filter nâng cao
  Future<List<Map<String, dynamic>>> getProfessionalRecordings({
    DateTime? startDate,
    DateTime? endDate,
    String? classification,
    double? minSpl,
    double? maxSpl,
    int? limit,
    String orderBy = 'start_time DESC',
  }) async {
    final db = await database;
    
    final whereClause = <String>[];
    final args = <dynamic>[];
    
    if (startDate != null) {
      whereClause.add('start_time >= ?');
      args.add(startDate.millisecondsSinceEpoch);
    }
    
    if (endDate != null) {
      whereClause.add('end_time <= ?');
      args.add(endDate.millisecondsSinceEpoch);
    }
    
    if (classification != null) {
      whereClause.add('noise_classification = ?');
      args.add(classification);
    }
    
    if (minSpl != null) {
      whereClause.add('spl_mean >= ?');
      args.add(minSpl);
    }
    
    if (maxSpl != null) {
      whereClause.add('spl_mean <= ?');
      args.add(maxSpl);
    }
    
    String query = 'SELECT * FROM professional_recordings';
    if (whereClause.isNotEmpty) {
      query += ' WHERE ${whereClause.join(' AND ')}';
    }
    query += ' ORDER BY $orderBy';
    
    if (limit != null) {
      query += ' LIMIT $limit';
    }
    
    return await db.rawQuery(query, args);
  }

  /// Lấy detailed measurements cho một recording
  Future<List<Map<String, dynamic>>> getMeasurementDetails(int recordingId) async {
    final db = await database;
    return await db.query(
      'measurement_details',
      where: 'recording_id = ?',
      whereArgs: [recordingId],
      orderBy: 'timestamp ASC',
    );
  }

  /// Thống kê tổng hợp theo chuẩn chuyên nghiệp
  Future<Map<String, dynamic>> getAdvancedStatistics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final db = await database;
    
    final whereClause = <String>[];
    final args = <dynamic>[];
    
    if (startDate != null) {
      whereClause.add('start_time >= ?');
      args.add(startDate.millisecondsSinceEpoch);
    }
    
    if (endDate != null) {
      whereClause.add('end_time <= ?');
      args.add(endDate.millisecondsSinceEpoch);
    }
    
    final where = whereClause.isNotEmpty ? 'WHERE ${whereClause.join(' AND ')}' : '';
    
    // Thống kê cơ bản
    final basicStats = await db.rawQuery('''
      SELECT 
        COUNT(*) as total_recordings,
        AVG(spl_mean) as avg_spl,
        MIN(spl_min) as min_spl,
        MAX(spl_max) as max_spl,
        AVG(laeq) as avg_laeq,
        AVG(duration_seconds) as avg_duration,
        SUM(duration_seconds) as total_duration
      FROM professional_recordings $where
    ''', args);
    
    // Phân loại noise
    final classificationStats = await db.rawQuery('''
      SELECT 
        noise_classification,
        COUNT(*) as count,
        AVG(spl_mean) as avg_spl
      FROM professional_recordings $where
      GROUP BY noise_classification
      ORDER BY count DESC
    ''', args);
    
    // Tuân thủ WHO/EPA standards
    final complianceStats = await db.rawQuery('''
      SELECT 
        who_standard_compliance,
        epa_standard_compliance,
        COUNT(*) as count
      FROM professional_recordings $where
      GROUP BY who_standard_compliance, epa_standard_compliance
    ''', args);
    
    return {
      'basic': basicStats.isNotEmpty ? basicStats.first : {},
      'classification': classificationStats,
      'compliance': complianceStats,
      'analysis_date': DateTime.now().toIso8601String(),
    };
  }

  /// Lưu calibration data
  Future<int> saveCalibrationData({
    required String deviceId,
    required double calibrationFactor,
    required double referenceSpl,
    String? notes,
  }) async {
    final db = await database;
    
    // Đặt tất cả calibration cũ thành inactive
    await db.update(
      'calibration_data',
      {'is_active': 0},
      where: 'device_id = ?',
      whereArgs: [deviceId],
    );
    
    // Thêm calibration mới
    return await db.insert('calibration_data', {
      'device_id': deviceId,
      'calibration_factor': calibrationFactor,
      'reference_spl': referenceSpl,
      'calibration_date': DateTime.now().millisecondsSinceEpoch,
      'is_active': 1,
      'notes': notes,
    });
  }

  /// Lấy active calibration
  Future<Map<String, dynamic>?> getActiveCalibration(String deviceId) async {
    final db = await database;
    final result = await db.query(
      'calibration_data',
      where: 'device_id = ? AND is_active = ?',
      whereArgs: [deviceId, 1],
      limit: 1,
    );
    
    return result.isNotEmpty ? result.first : null;
  }

  /// Record export history
  Future<int> recordExport({
    required int recordingId,
    required String exportType,
    required String filePath,
    int? fileSize,
  }) async {
    final db = await database;
    
    return await db.insert('export_history', {
      'recording_id': recordingId,
      'export_type': exportType,
      'file_path': filePath,
      'export_date': DateTime.now().millisecondsSinceEpoch,
      'file_size': fileSize,
    });
  }

  /// Cleanup old data (tuân thủ data retention policies)
  Future<void> cleanupOldData({
    Duration? retentionPeriod = const Duration(days: 365), // 1 năm
  }) async {
    if (retentionPeriod == null) return;
    
    final db = await database;
    final cutoffTime = DateTime.now()
        .subtract(retentionPeriod)
        .millisecondsSinceEpoch;
    
    // Xóa measurement details cũ
    await db.delete(
      'measurement_details',
      where: '''recording_id IN (
        SELECT id FROM professional_recordings 
        WHERE end_time < ?
      )''',
      whereArgs: [cutoffTime],
    );
    
    // Xóa recordings cũ
    await db.delete(
      'professional_recordings',
      where: 'end_time < ?',
      whereArgs: [cutoffTime],
    );
  }

  /// Reset toàn bộ database (xóa tất cả dữ liệu)
  Future<bool> resetDatabase() async {
    try {
      final db = await database;
      
      // Xóa toàn bộ dữ liệu từ tất cả các bảng
      await db.execute('DELETE FROM measurement_details');
      await db.execute('DELETE FROM professional_recordings');
      await db.execute('DELETE FROM calibration_data');
      await db.execute('DELETE FROM export_history');
      
      // Reset auto increment counters
      await db.execute('DELETE FROM sqlite_sequence');
      
      print('✅ Database đã được reset thành công');
      return true;
    } catch (e) {
      print('❌ Lỗi reset database: $e');
      return false;
    }
  }

  /// Kiểm tra số lượng recordings trong database
  Future<int> getRecordingsCount() async {
    try {
      final db = await database;
      final result = await db.rawQuery('SELECT COUNT(*) as count FROM professional_recordings');
      return result.first['count'] as int;
    } catch (e) {
      print('❌ Lỗi đếm recordings: $e');
      return 0;
    }
  }

  /// Đóng database
  Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
    }
  }
}