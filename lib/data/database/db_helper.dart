import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/app_constants.dart';

/// Manages the local SQLite database: schema creation, one-time seeding
/// from the bundled JSON asset, and provides the raw [Database] instance
/// for the repository layer to query.
///
/// This class is a singleton — only one database connection is ever open
/// for the lifetime of the app, which avoids connection leaks and repeated
/// file-handle overhead.
class DbHelper {
  DbHelper._internal();

  static final DbHelper instance = DbHelper._internal();

  Database? _database;

  /// Cached in-flight init Future — guarantees all concurrent callers share
  /// a single [_initDatabase] call, which prevents the race condition where
  /// two simultaneous awaits both see `_database == null` and each start
  /// their own init (potentially double-seeding or returning an empty DB).
  Future<Database>? _initFuture;

  /// Returns the open database, opening and seeding it first if necessary.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _initFuture ??= _initDatabase();
    _database = await _initFuture!;
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final dbPath = p.join(documentsDirectory.path, AppConstants.databaseName);

    final db = await openDatabase(
      dbPath,
      version: AppConstants.databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );

    // Seed only if empty (first launch, or database file was deleted).
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM ayahs'),
    );
    if (count == null || count == 0) {
      await _seedFromBundledJson(db);
    }

    return db;
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('DROP TABLE IF EXISTS ayahs');
      await db.execute('DROP TABLE IF EXISTS paras');
      await db.execute('DROP TABLE IF EXISTS surahs');
      await _onCreate(db, newVersion);
      await _seedFromBundledJson(db);
    }
    if (oldVersion < 3) {
      await db.execute('CREATE TABLE IF NOT EXISTS favorite_surahs (surah_number INTEGER PRIMARY KEY)');
      await db.execute('CREATE TABLE IF NOT EXISTS bookmarks (global_ayah_number INTEGER PRIMARY KEY, timestamp INTEGER NOT NULL)');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE surahs (
        surah_number INTEGER PRIMARY KEY,
        english_name TEXT NOT NULL,
        arabic_name TEXT NOT NULL,
        total_ayahs INTEGER NOT NULL,
        starting_para_number INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE paras (
        para_number INTEGER PRIMARY KEY,
        start_surah_number INTEGER NOT NULL,
        start_ayah_number_in_surah INTEGER NOT NULL,
        end_surah_number INTEGER NOT NULL,
        end_ayah_number_in_surah INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ayahs (
        global_ayah_number INTEGER PRIMARY KEY,
        ayah_number_in_surah INTEGER NOT NULL,
        surah_number INTEGER NOT NULL,
        para_number INTEGER NOT NULL,
        ruku_number INTEGER NOT NULL,
        hizb_quarter INTEGER NOT NULL,
        arabic_text TEXT NOT NULL,
        urdu_text TEXT NOT NULL,
        arabic_audio_file TEXT NOT NULL,
        urdu_audio_file TEXT NOT NULL,
        FOREIGN KEY (surah_number) REFERENCES surahs (surah_number),
        FOREIGN KEY (para_number) REFERENCES paras (para_number)
      )
    ''');

    // Indexes for the two query patterns the app actually uses:
    // "get all ayahs for a Surah" and "get all Surahs touching a Para".
    await db.execute(
      'CREATE INDEX idx_ayahs_surah_number ON ayahs (surah_number)',
    );
    await db.execute(
      'CREATE INDEX idx_ayahs_para_number ON ayahs (para_number)',
    );

    // V3 tables
    await db.execute('CREATE TABLE IF NOT EXISTS favorite_surahs (surah_number INTEGER PRIMARY KEY)');
    await db.execute('CREATE TABLE IF NOT EXISTS bookmarks (global_ayah_number INTEGER PRIMARY KEY, timestamp INTEGER NOT NULL)');
  }

  Future<void> _seedFromBundledJson(Database db) async {
    final jsonString = await rootBundle.loadString(
      AppConstants.seedDataAssetPath,
    );
    final Map<String, dynamic> data = await compute(_parseJson, jsonString);

    final List<dynamic> surahs = data['surahs'];
    final List<dynamic> paras = data['paras'];
    final List<dynamic> ayahs = data['ayahs'];

    // Use a single transaction with batch inserts for performance —
    // inserting 6000+ rows individually would be very slow otherwise.
    await db.transaction((txn) async {
      final batch = txn.batch();

      for (final surah in surahs) {
        batch.insert('surahs', surah as Map<String, dynamic>);
      }
      for (final para in paras) {
        batch.insert('paras', para as Map<String, dynamic>);
      }
      for (final ayah in ayahs) {
        batch.insert('ayahs', ayah as Map<String, dynamic>);
      }

      await batch.commit(noResult: true);
    });
  }

  /// Closes the database connection. Should be called when the app is
  /// fully disposed (rarely needed explicitly, but provided to avoid
  /// any risk of a dangling connection during hot-restarts in debug mode).
  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
      _initFuture = null;
    }
  }
}

// Top-level function for compute
Map<String, dynamic> _parseJson(String jsonStr) {
  return jsonDecode(jsonStr) as Map<String, dynamic>;
}
