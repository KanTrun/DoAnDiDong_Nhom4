import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../esc50_service_simple.dart' as esc50;

/// 🗄️ Database Service for Audio Classification History
class AudioHistoryDatabase {
  static final AudioHistoryDatabase _instance = AudioHistoryDatabase._internal();
  factory AudioHistoryDatabase() => _instance;
  AudioHistoryDatabase._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'audio_history.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE audio_predictions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        timestamp TEXT NOT NULL,
        predicted_label TEXT NOT NULL,
        predicted_label_vi TEXT NOT NULL,
        confidence REAL NOT NULL,
        class_index INTEGER NOT NULL,
        audio_level REAL,
        all_confidences TEXT,
        session_id TEXT,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE audio_sessions (
        id TEXT PRIMARY KEY,
        start_time INTEGER NOT NULL,
        end_time INTEGER,
        total_predictions INTEGER DEFAULT 0,
        max_confidence REAL DEFAULT 0.0,
        most_frequent_class TEXT,
        created_at INTEGER NOT NULL
      )
    ''');

    print("✅ [DATABASE] Audio history database created successfully");
  }

  /// Save a prediction result to database
  Future<int> savePrediction(esc50.Esc50Result result, {
    double? audioLevel,
    String? sessionId,
  }) async {
    try {
      final db = await database;
      
      final id = await db.insert('audio_predictions', {
        'timestamp': result.timestamp.toIso8601String(),
        'predicted_label': result.label,
        'predicted_label_vi': result.labelVi,
        'confidence': result.confidence,
        'class_index': result.classIndex,
        'audio_level': audioLevel,
        'all_confidences': result.allConfidences.join(','),
        'session_id': sessionId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });

      print("💾 [DATABASE] Saved prediction: ${result.labelVi} (${(result.confidence * 100).toStringAsFixed(1)}%)");
      return id;
    } catch (e) {
      print("❌ [DATABASE] Error saving prediction: $e");
      return -1;
    }
  }

  /// Get recent predictions
  Future<List<Map<String, dynamic>>> getRecentPredictions({int limit = 50}) async {
    try {
      final db = await database;
      
      final results = await db.query(
        'audio_predictions',
        orderBy: 'created_at DESC',
        limit: limit,
      );

      return results;
    } catch (e) {
      print("❌ [DATABASE] Error getting recent predictions: $e");
      return [];
    }
  }

  /// Get predictions for a specific date
  Future<List<Map<String, dynamic>>> getPredictionsByDate(DateTime date) async {
    try {
      final db = await database;
      
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));
      
      final results = await db.query(
        'audio_predictions',
        where: 'created_at >= ? AND created_at < ?',
        whereArgs: [
          startOfDay.millisecondsSinceEpoch,
          endOfDay.millisecondsSinceEpoch,
        ],
        orderBy: 'created_at DESC',
      );

      return results;
    } catch (e) {
      print("❌ [DATABASE] Error getting predictions by date: $e");
      return [];
    }
  }

  /// Get statistics for a time period
  Future<Map<String, dynamic>> getStatistics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final db = await database;
      
      String whereClause = '';
      List<dynamic> whereArgs = [];
      
      if (startDate != null && endDate != null) {
        whereClause = 'WHERE created_at >= ? AND created_at <= ?';
        whereArgs = [
          startDate.millisecondsSinceEpoch,
          endDate.millisecondsSinceEpoch,
        ];
      }

      // Total predictions
      final totalResult = await db.rawQuery(
        'SELECT COUNT(*) as total FROM audio_predictions $whereClause',
        whereArgs,
      );
      final total = totalResult.first['total'] as int;

      // Average confidence
      final avgResult = await db.rawQuery(
        'SELECT AVG(confidence) as avg_confidence FROM audio_predictions $whereClause',
        whereArgs,
      );
      final avgConfidence = (avgResult.first['avg_confidence'] as double?) ?? 0.0;

      // Most frequent class
      final freqResult = await db.rawQuery(
        '''SELECT predicted_label_vi, COUNT(*) as count 
           FROM audio_predictions $whereClause 
           GROUP BY predicted_label_vi 
           ORDER BY count DESC 
           LIMIT 1''',
        whereArgs,
      );
      final mostFrequent = freqResult.isNotEmpty ? freqResult.first['predicted_label_vi'] as String : '';

      // Class distribution
      final distResult = await db.rawQuery(
        '''SELECT predicted_label_vi, COUNT(*) as count, AVG(confidence) as avg_conf
           FROM audio_predictions $whereClause 
           GROUP BY predicted_label_vi 
           ORDER BY count DESC 
           LIMIT 10''',
        whereArgs,
      );

      return {
        'total_predictions': total,
        'average_confidence': avgConfidence,
        'most_frequent_class': mostFrequent,
        'class_distribution': distResult,
      };
    } catch (e) {
      print("❌ [DATABASE] Error getting statistics: $e");
      return {};
    }
  }

  /// Start a new session
  Future<String> startSession() async {
    try {
      final db = await database;
      final sessionId = DateTime.now().millisecondsSinceEpoch.toString();
      
      await db.insert('audio_sessions', {
        'id': sessionId,
        'start_time': DateTime.now().millisecondsSinceEpoch,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });

      print("🎬 [DATABASE] Started session: $sessionId");
      return sessionId;
    } catch (e) {
      print("❌ [DATABASE] Error starting session: $e");
      return '';
    }
  }

  /// End a session
  Future<void> endSession(String sessionId) async {
    try {
      final db = await database;
      
      // Update session end time and statistics
      final predictions = await db.query(
        'audio_predictions',
        where: 'session_id = ?',
        whereArgs: [sessionId],
      );

      if (predictions.isNotEmpty) {
        final totalPredictions = predictions.length;
        final maxConfidence = predictions.map((p) => p['confidence'] as double).reduce((a, b) => a > b ? a : b);
        
        // Most frequent class in this session
        final classCount = <String, int>{};
        for (final pred in predictions) {
          final label = pred['predicted_label_vi'] as String;
          classCount[label] = (classCount[label] ?? 0) + 1;
        }
        final mostFrequent = classCount.entries.reduce((a, b) => a.value > b.value ? a : b).key;

        await db.update(
          'audio_sessions',
          {
            'end_time': DateTime.now().millisecondsSinceEpoch,
            'total_predictions': totalPredictions,
            'max_confidence': maxConfidence,
            'most_frequent_class': mostFrequent,
          },
          where: 'id = ?',
          whereArgs: [sessionId],
        );
      }

      print("🏁 [DATABASE] Ended session: $sessionId");
    } catch (e) {
      print("❌ [DATABASE] Error ending session: $e");
    }
  }

  /// Clear old data (keep last N days)
  Future<void> cleanupOldData({int keepDays = 30}) async {
    try {
      final db = await database;
      final cutoffTime = DateTime.now().subtract(Duration(days: keepDays));
      
      final deletedPredictions = await db.delete(
        'audio_predictions',
        where: 'created_at < ?',
        whereArgs: [cutoffTime.millisecondsSinceEpoch],
      );

      final deletedSessions = await db.delete(
        'audio_sessions',
        where: 'created_at < ?',
        whereArgs: [cutoffTime.millisecondsSinceEpoch],
      );

      print("🧹 [DATABASE] Cleanup: removed $deletedPredictions predictions and $deletedSessions sessions");
    } catch (e) {
      print("❌ [DATABASE] Error during cleanup: $e");
    }
  }

  /// Close database
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
      print("🔒 [DATABASE] Database closed");
    }
  }
}