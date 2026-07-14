/// Represents a Surah (chapter) of the Quran.
///
/// This is metadata only — the actual [Ayah] list for a Surah is
/// fetched separately from the repository/database, to avoid loading
/// unnecessary data when only showing a list of Surahs.
class Surah {
  /// Surah number, 1 to 114.
  final int surahNumber;

  /// Surah name in English transliteration (e.g. "Al-Baqarah").
  final String englishName;

  /// Surah name in Arabic script (e.g. "البقرة").
  final String arabicName;

  /// Total number of Ayahs in this Surah.
  final int totalAyahs;

  /// The Para/Juz number where this Surah starts.
  /// Note: some Surahs span multiple Paras — this is the starting Para.
  final int startingParaNumber;

  const Surah({
    required this.surahNumber,
    required this.englishName,
    required this.arabicName,
    required this.totalAyahs,
    required this.startingParaNumber,
  });

  factory Surah.fromMap(Map<String, dynamic> map) {
    return Surah(
      surahNumber: map['surah_number'] as int,
      englishName: map['english_name'] as String,
      arabicName: map['arabic_name'] as String,
      totalAyahs: map['total_ayahs'] as int,
      startingParaNumber: map['starting_para_number'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'surah_number': surahNumber,
      'english_name': englishName,
      'arabic_name': arabicName,
      'total_ayahs': totalAyahs,
      'starting_para_number': startingParaNumber,
    };
  }
}
