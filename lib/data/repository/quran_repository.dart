import 'package:sqflite/sqflite.dart';

import '../database/db_helper.dart';
import '../models/ayah.dart';
import '../models/para.dart';
import '../models/surah.dart';

/// Single point of access for all Quran data reads.
///
/// Screens and providers must go through this class instead of touching
/// [DbHelper] or SQL directly — this keeps query logic in one place and
/// makes it easy to reason about correctness and performance.
class QuranRepository {
  final DbHelper _dbHelper;

  QuranRepository({DbHelper? dbHelper}) : _dbHelper = dbHelper ?? DbHelper.instance;

  /// Returns all 30 Paras, ordered by Para number.
  Future<List<Para>> getAllParas() async {
    final db = await _dbHelper.database;
    final rows = await db.query('paras', orderBy: 'para_number ASC');
    return rows.map(Para.fromMap).toList(growable: false);
  }

  /// Returns a single Para by its number, or null if not found.
  Future<Para?> getParaByNumber(int paraNumber) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'paras',
      where: 'para_number = ?',
      whereArgs: [paraNumber],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Para.fromMap(rows.first);
  }

  /// Returns all Surahs that fall (fully or partially) within the given Para.
  ///
  /// A Surah is considered part of a Para if any of its Ayahs carry that
  /// Para number — this correctly handles Surahs that span multiple Paras.
  Future<List<Surah>> getSurahsInPara(int paraNumber) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT DISTINCT s.surah_number, s.english_name, s.arabic_name,
             s.total_ayahs, s.starting_para_number
      FROM surahs s
      INNER JOIN ayahs a ON a.surah_number = s.surah_number
      WHERE a.para_number = ?
      ORDER BY s.surah_number ASC
    ''', [paraNumber]);
    return rows.map(Surah.fromMap).toList(growable: false);
  }

  /// Returns all 114 Surahs, ordered by Surah number.
  Future<List<Surah>> getAllSurahs() async {
    final db = await _dbHelper.database;
    final rows = await db.query('surahs', orderBy: 'surah_number ASC');
    return rows.map(Surah.fromMap).toList(growable: false);
  }

  /// Returns a single Surah by its number, or null if not found.
  Future<Surah?> getSurahByNumber(int surahNumber) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'surahs',
      where: 'surah_number = ?',
      whereArgs: [surahNumber],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Surah.fromMap(rows.first);
  }

  /// Returns all Ayahs belonging to a Surah, ordered by their position
  /// within that Surah. This is the primary query used by the reading screen.
  Future<List<Ayah>> getAyahsForSurah(int surahNumber) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'ayahs',
      where: 'surah_number = ?',
      whereArgs: [surahNumber],
      orderBy: 'ayah_number_in_surah ASC',
    );
    return rows.map(Ayah.fromMap).toList(growable: false);
  }

  /// Returns only the Ayahs of a Surah that fall within a specific Para.
  ///
  /// Useful when a Surah spans multiple Paras and the user navigated in
  /// via a specific Para — though for this app's flat reading screen we
  /// generally show the full Surah regardless (see [getAyahsForSurah]).
  Future<List<Ayah>> getAyahsForSurahInPara(
    int surahNumber,
    int paraNumber,
  ) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'ayahs',
      where: 'surah_number = ? AND para_number = ?',
      whereArgs: [surahNumber, paraNumber],
      orderBy: 'ayah_number_in_surah ASC',
    );
    return rows.map(Ayah.fromMap).toList(growable: false);
  }

  // ---- Favorites and Bookmarks ----

  Future<Set<int>> getFavoriteSurahNumbers() async {
    final db = await _dbHelper.database;
    final rows = await db.query('favorite_surahs');
    return rows.map((r) => r['surah_number'] as int).toSet();
  }

  Future<void> toggleFavoriteSurah(int surahNumber, bool isFavorite) async {
    final db = await _dbHelper.database;
    if (isFavorite) {
      await db.insert('favorite_surahs', {'surah_number': surahNumber}, conflictAlgorithm: ConflictAlgorithm.replace);
    } else {
      await db.delete('favorite_surahs', where: 'surah_number = ?', whereArgs: [surahNumber]);
    }
  }

  Future<Set<int>> getBookmarkedAyahNumbers() async {
    final db = await _dbHelper.database;
    final rows = await db.query('bookmarks');
    return rows.map((r) => r['global_ayah_number'] as int).toSet();
  }

  Future<void> toggleBookmark(int globalAyahNumber, bool isBookmarked) async {
    final db = await _dbHelper.database;
    if (isBookmarked) {
      await db.insert('bookmarks', {
        'global_ayah_number': globalAyahNumber,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } else {
      await db.delete('bookmarks', where: 'global_ayah_number = ?', whereArgs: [globalAyahNumber]);
    }
  }

  /// Returns full Ayah models for all bookmarked ayahs, ordered by newest first.
  Future<List<Ayah>> getBookmarkedAyahs() async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT a.* FROM ayahs a
      INNER JOIN bookmarks b ON a.global_ayah_number = b.global_ayah_number
      ORDER BY b.timestamp DESC
    ''');
    return rows.map(Ayah.fromMap).toList(growable: false);
  }

  /// Returns full Surah models for all favorite surahs.
  Future<List<Surah>> getFavoriteSurahs() async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT s.* FROM surahs s
      INNER JOIN favorite_surahs f ON s.surah_number = f.surah_number
      ORDER BY s.surah_number ASC
    ''');
    return rows.map(Surah.fromMap).toList(growable: false);
  }
}
