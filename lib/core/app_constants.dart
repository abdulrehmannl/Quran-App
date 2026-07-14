/// App-wide constants.
///
/// Audio base URLs confirmed against everyayah.com's live directory listing:
/// - Arabic: Alafasy 128kbps
/// - Urdu translation: Shamshad Ali Khan (Jalandhri translation, recited)
///
/// Both use the same "SSSAAA.mp3" file naming convention
/// (Surah number zero-padded to 3 digits + Ayah-in-Surah zero-padded to 3 digits),
/// e.g. Surah 1, Ayah 1 -> "001001.mp3".
class AppConstants {
  AppConstants._();

  static const String arabicAudioBaseUrl =
      'https://everyayah.com/data/Alafasy_128kbps';

  static const String urduAudioBaseUrl =
      'https://everyayah.com/data/translations/urdu_shamshad_ali_khan_46kbps';

  static const String reciterName = 'Mishary Rashid Alafasy';
  static const String urduTranslatorVoice = 'Shamshad Ali Khan';

  /// Local database file name.
  static const String databaseName = 'quran_app.db';
  static const int databaseVersion = 3;

  /// Path (relative to app documents directory) where downloaded
  /// audio files are stored, organized by language.
  static const String arabicAudioFolderName = 'audio_arabic';
  static const String urduAudioFolderName = 'audio_urdu';

  /// Bundled seed data asset path.
  static const String seedDataAssetPath = 'assets/data/quran_seed.json';

  static const int totalSurahs = 114;
  static const int totalParas = 30;
  static const int totalAyahs = 6236;
}
