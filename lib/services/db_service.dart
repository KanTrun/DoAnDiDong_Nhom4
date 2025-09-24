import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/noise_record.dart';

class DBService {
  static Database? _database;
  
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    String path = join(await getDatabasesPath(), 'noise_records.db');
    
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE noise_records(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            start INTEGER NOT NULL,
            end INTEGER NOT NULL,
            mean_db REAL NOT NULL,
            label TEXT NOT NULL
          )
        ''');
        
        await db.execute('''
          CREATE INDEX idx_start ON noise_records(start)
        ''');
      },
    );
  }

  Future<int> insertRecord(NoiseRecord record) async {
    final db = await database;
    return await db.insert('noise_records', record.toMap());
  }

  Future<List<NoiseRecord>> getAllRecords() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'noise_records',
      orderBy: 'start DESC',
    );

    return List.generate(maps.length, (i) {
      return NoiseRecord.fromMap(maps[i]);
    });
  }

  Future<List<NoiseRecord>> getRecordsByDateRange(
      DateTime startDate, DateTime endDate) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'noise_records',
      where: 'start >= ? AND start <= ?',
      whereArgs: [
        startDate.millisecondsSinceEpoch,
        endDate.millisecondsSinceEpoch,
      ],
      orderBy: 'start DESC',
    );

    return List.generate(maps.length, (i) {
      return NoiseRecord.fromMap(maps[i]);
    });
  }

  Future<Map<String, dynamic>> getStatistics() async {
    final db = await database;
    
    final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM noise_records')) ?? 0;
    
    final avgResult = await db.rawQuery(
        'SELECT AVG(mean_db) as avg FROM noise_records');
    final average = (avgResult.first['avg'] as double?) ?? 0.0;
    
    final maxResult = await db.rawQuery(
        'SELECT MAX(mean_db) as max FROM noise_records');
    final maximum = (maxResult.first['max'] as double?) ?? 0.0;
    
    final minResult = await db.rawQuery(
        'SELECT MIN(mean_db) as min FROM noise_records');
    final minimum = (minResult.first['min'] as double?) ?? 0.0;

    return {
      'count': count,
      'average': average,
      'maximum': maximum,
      'minimum': minimum,
    };
  }

  Future<void> deleteRecord(int id) async {
    final db = await database;
    await db.delete(
      'noise_records',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteAllRecords() async {
    final db = await database;
    await db.delete('noise_records');
  }

  Future<void> close() async {
    final db = await database;
    db.close();
  }
}