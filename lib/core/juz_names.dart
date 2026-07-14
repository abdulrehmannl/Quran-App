/// Standard names of the 30 Paras (Juz), by their starting words.
///
/// This is fixed, well-known reference data (the same across virtually
/// every printed Quran and Quran app), so it's hardcoded here rather than
/// derived from the Ayah data.
class JuzNames {
  JuzNames._();

  /// Index 0 = Para 1, index 29 = Para 30.
  static const List<({String english, String arabic})> names = [
    (english: 'Alif Lam Meem', arabic: 'الٓمٓ'),
    (english: 'Sayaqul', arabic: 'سَيَقُولُ'),
    (english: 'Tilkal Rusul', arabic: 'تِلْكَ الرُّسُلُ'),
    (english: 'Lan Tana lu', arabic: 'لَنْ تَنَالُوا'),
    (english: 'Wal Muhsanat', arabic: 'وَالْمُحْصَنَاتُ'),
    (english: 'La Yuhibbullah', arabic: 'لَا يُحِبُّ اللَّهُ'),
    (english: "Wa Iza Sami'u", arabic: 'وَإِذَا سَمِعُوا'),
    (english: 'Wa Lau Annana', arabic: 'وَلَوْ أَنَّنَا'),
    (english: "Qalal Mala'u", arabic: 'قَالَ الْمَلَأُ'),
    (english: "Wa'lamu", arabic: 'وَاعْلَمُوا'),
    (english: 'Yatazirun', arabic: 'يَعْتَذِرُونَ'),
    (english: "Wa Mamin Da'abatin", arabic: 'وَمَا مِنْ دَابَّةٍ'),
    (english: 'Wa Ma Ubrioo', arabic: 'وَمَا أُبَرِّئُ'),
    (english: 'Rubama', arabic: 'رُبَمَا'),
    (english: 'Subhanallazi', arabic: 'سُبْحَانَ الَّذِي'),
    (english: 'Qal Alam', arabic: 'قَالَ أَلَمْ'),
    (english: 'Iqtaraba', arabic: 'اقْتَرَبَ لِلنَّاسِ'),
    (english: 'Qad Aflaha', arabic: 'قَدْ أَفْلَحَ'),
    (english: 'Wa Qalallazina', arabic: 'وَقَالَ الَّذِينَ'),
    (english: 'Amman Khalaqa', arabic: 'أَمَّنْ خَلَقَ'),
    (english: "Utlu Ma Oohiya", arabic: 'اتْلُ مَا أُوحِيَ'),
    (english: 'Waman Yaqnut', arabic: 'وَمَنْ يَقْنُتْ'),
    (english: 'Wa Mali', arabic: 'وَمَا لِيَ'),
    (english: 'Faman Azlam', arabic: 'فَمَنْ أَظْلَمُ'),
    (english: 'Ilaihi Yuraddu', arabic: 'إِلَيْهِ يُرَدُّ'),
    (english: "Ha Meem", arabic: 'حمٓ'),
    (english: 'Qala Fama Khatbukum', arabic: 'قَالَ فَمَا خَطْبُكُمْ'),
    (english: 'Qad Sami Allah', arabic: 'قَدْ سَمِعَ اللَّهُ'),
    (english: 'Tabarakallazi', arabic: 'تَبَارَكَ الَّذِي'),
    (english: "Amma Yatasa'alun", arabic: 'عَمَّ يَتَسَاءَلُونَ'),
  ];

  /// Returns the display data for a given Para number (1-30).
  static ({String english, String arabic}) forPara(int paraNumber) {
    return names[paraNumber - 1];
  }
}
