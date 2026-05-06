import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Offline-first sync service.
/// - Stores test results locally in SQLite when offline.
/// - Automatically syncs pending results to Supabase when internet returns.
class OfflineSyncService {
  static final OfflineSyncService _instance = OfflineSyncService._internal();
  factory OfflineSyncService() => _instance;
  OfflineSyncService._internal();

  Database? _db;
  StreamSubscription<ConnectivityResult>? _connectivitySub;
  bool _isSyncing = false;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'talentscan_offline.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE pending_tests (
            id TEXT PRIMARY KEY,
            athlete_id TEXT NOT NULL,
            test_type TEXT NOT NULL,
            score REAL NOT NULL,
            cheat_flag INTEGER DEFAULT 0,
            cheat_reason TEXT,
            raw_data TEXT,
            recorded_at TEXT NOT NULL,
            synced INTEGER DEFAULT 0
          )
        ''');
      },
    );
  }

  Future<void> init() async {
    await database;
    _connectivitySub = Connectivity()
        .onConnectivityChanged
        .listen((result) async {
      final hasInternet = result != ConnectivityResult.none;
      if (hasInternet) {
        await syncPending();
      }
    });

    final result = await Connectivity().checkConnectivity();
    if (result != ConnectivityResult.none) {
      await syncPending();
    }
  }

  void dispose() {
    _connectivitySub?.cancel();
  }

  Future<bool> isOnline() async {
    final result = await Connectivity().checkConnectivity();
    return result != ConnectivityResult.none;
  }

  Future<void> saveTestResult({
    required String athleteId,
    required String testType,
    required double score,
    bool cheatFlag = false,
    String? cheatReason,
    Map<String, dynamic>? rawData,
  }) async {
    final online = await isOnline();
    final id = '${athleteId}_${testType}_${DateTime.now().millisecondsSinceEpoch}';

    if (online) {
      try {
        await Supabase.instance.client.from('test_results').insert({
          'athlete_id': athleteId,
          'test_type': testType,
          'score': score,
          'cheat_flag': cheatFlag,
          'cheat_reason': cheatReason,
          'raw_data': rawData,
          'timestamp': DateTime.now().toIso8601String(),
        });
        return;
      } catch (e) {
        debugPrint('Online save failed: $e');
      }
    }

    final db = await database;
    await db.insert(
      'pending_tests',
      {
        'id': id,
        'athlete_id': athleteId,
        'test_type': testType,
        'score': score,
        'cheat_flag': cheatFlag ? 1 : 0,
        'cheat_reason': cheatReason,
        'raw_data': rawData != null ? jsonEncode(rawData) : null,
        'recorded_at': DateTime.now().toIso8601String(),
        'synced': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> syncPending() async {
    if (_isSyncing) return 0;
    _isSyncing = true;
    int synced = 0;

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return 0;

      final db = await database;
      final pending = await db.query('pending_tests', where: 'synced = 0');

      if (pending.isEmpty) return 0;

      for (final row in pending) {
        try {
          await Supabase.instance.client.from('test_results').insert({
            'athlete_id': row['athlete_id'],
            'test_type': row['test_type'],
            'score': row['score'],
            'cheat_flag': (row['cheat_flag'] as int) == 1,
            'cheat_reason': row['cheat_reason'],
            'raw_data': row['raw_data'] != null ? jsonDecode(row['raw_data'] as String) : null,
            'timestamp': row['recorded_at'],
          });

          await db.update('pending_tests', {'synced': 1}, where: 'id = ?', whereArgs: [row['id']]);
          synced++;
        } catch (e) {
          debugPrint('Sync failed for ${row['id']}: $e');
        }
      }
    } finally {
      _isSyncing = false;
    }
    return synced;
  }

  Future<int> pendingCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM pending_tests WHERE synced = 0');
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
