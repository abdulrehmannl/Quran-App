/// Represents a Para (Juz) — one of the 30 standard divisions of the Quran.
class Para {
  /// Para number, 1 to 30.
  final int paraNumber;

  /// The Surah number where this Para starts.
  final int startSurahNumber;

  /// The Ayah number (within [startSurahNumber]) where this Para starts.
  final int startAyahNumberInSurah;

  /// The Surah number where this Para ends.
  final int endSurahNumber;

  /// The Ayah number (within [endSurahNumber]) where this Para ends.
  final int endAyahNumberInSurah;

  const Para({
    required this.paraNumber,
    required this.startSurahNumber,
    required this.startAyahNumberInSurah,
    required this.endSurahNumber,
    required this.endAyahNumberInSurah,
  });

  factory Para.fromMap(Map<String, dynamic> map) {
    return Para(
      paraNumber: map['para_number'] as int,
      startSurahNumber: map['start_surah_number'] as int,
      startAyahNumberInSurah: map['start_ayah_number_in_surah'] as int,
      endSurahNumber: map['end_surah_number'] as int,
      endAyahNumberInSurah: map['end_ayah_number_in_surah'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'para_number': paraNumber,
      'start_surah_number': startSurahNumber,
      'start_ayah_number_in_surah': startAyahNumberInSurah,
      'end_surah_number': endSurahNumber,
      'end_ayah_number_in_surah': endAyahNumberInSurah,
    };
  }

  /// Simple display label, e.g. "Para 1".
  String get displayLabel => 'Para $paraNumber';
}
