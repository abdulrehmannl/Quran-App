import 'package:shared_preferences/shared_preferences.dart';

class LastReadService {
  static const String _keySurah = 'last_read_surah';
  static const String _keyAyah = 'last_read_ayah_index';
  static const String _keyViewMode = 'last_read_view_mode';

  /// Returns the last-read surah number, or null if never set.
  static Future<int?> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keySurah);
  }

  /// Saves the last-read surah number.
  static Future<void> save(int surahNumber) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keySurah, surahNumber);
  }

  /// Returns the last-read ayah index (0-based) within the saved surah,
  /// or 0 if never set.
  static Future<int> loadAyahIndex() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyAyah) ?? 0;
  }

  /// Saves the last-read ayah index (0-based) within the current surah.
  static Future<void> saveAyahIndex(int ayahIndex) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyAyah, ayahIndex);
  }

  /// Returns the last-read view mode index (0 for verse, 1 for book).
  static Future<int> loadViewMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyViewMode) ?? 0;
  }

  /// Saves the last-read view mode index.
  static Future<void> saveViewMode(int viewModeIndex) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyViewMode, viewModeIndex);
  }

  static const String _keyFontSize = 'last_font_size';

  static Future<double?> loadFontSize() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyFontSize);
  }

  static Future<void> saveFontSize(double size) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyFontSize, size);
  }
}

