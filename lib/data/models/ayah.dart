/// Represents a single verse (Ayah) of the Quran.
///
/// Holds the Arabic text, Urdu translation text, and the relative
/// audio file paths (local, once downloaded) for both languages.
class Ayah {
  /// Global Ayah number across the whole Quran (1 to 6236).
  final int globalAyahNumber;

  /// Ayah number within its Surah (starts at 1 for every Surah).
  final int ayahNumberInSurah;

  /// The Surah number this Ayah belongs to (1 to 114).
  final int surahNumber;

  /// The Para/Juz number this Ayah belongs to (1 to 30).
  final int paraNumber;

  /// The Ruku number across the entire Quran (1 to 558).
  final int rukuNumber;

  /// The Hizb Quarter index across the entire Quran (1 to 240).
  final int hizbQuarter;

  /// Arabic Uthmani script text of the verse.
  final String arabicText;

  /// Urdu translation text of the verse.
  final String urduText;

  /// Relative file name for the Arabic audio (e.g. "001001.mp3").
  final String arabicAudioFileName;

  /// Relative file name for the Urdu translation audio (e.g. "001001.mp3").
  final String urduAudioFileName;

  const Ayah({
    required this.globalAyahNumber,
    required this.ayahNumberInSurah,
    required this.surahNumber,
    required this.paraNumber,
    required this.rukuNumber,
    required this.hizbQuarter,
    required this.arabicText,
    required this.urduText,
    required this.arabicAudioFileName,
    required this.urduAudioFileName,
  });

  /// Builds an [Ayah] from a database row (Map).
  factory Ayah.fromMap(Map<String, dynamic> map) {
    return Ayah(
      globalAyahNumber: map['global_ayah_number'] as int,
      ayahNumberInSurah: map['ayah_number_in_surah'] as int,
      surahNumber: map['surah_number'] as int,
      paraNumber: map['para_number'] as int,
      rukuNumber: map['ruku_number'] as int? ?? 1,
      hizbQuarter: map['hizb_quarter'] as int? ?? 1,
      arabicText: map['arabic_text'] as String,
      urduText: map['urdu_text'] as String,
      arabicAudioFileName: map['arabic_audio_file'] as String,
      urduAudioFileName: map['urdu_audio_file'] as String,
    );
  }

  /// Converts this [Ayah] into a Map for database insertion.
  Map<String, dynamic> toMap() {
    return {
      'global_ayah_number': globalAyahNumber,
      'ayah_number_in_surah': ayahNumberInSurah,
      'surah_number': surahNumber,
      'para_number': paraNumber,
      'ruku_number': rukuNumber,
      'hizb_quarter': hizbQuarter,
      'arabic_text': arabicText,
      'urdu_text': urduText,
      'arabic_audio_file': arabicAudioFileName,
      'urdu_audio_file': urduAudioFileName,
    };
  }
}
