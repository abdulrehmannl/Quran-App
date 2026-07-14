/// Hardcoded metadata about the Quran that is not included in the raw database.
class QuranMetadata {
  /// The names of the 30 Paras (Juz) of the Quran.
  static const List<String> paraNames = [
    "الٓمٓ",                   // 1 (Alif Lam Meem)
    "سَيَقُولُ",               // 2 (Sayaqool)
    "تِلْكَ الرُّسُلُ",             // 3 (Tilkal Rusull)
    "لَنْ تَنَالُوا",             // 4 (Lan Tana Loo)
    "وَالْمُحْصَنَاتُ",             // 5 (Wal Mohsanat)
    "لَا يُحِبُّ اللَّهُ",           // 6 (La Yuhibbullah)
    "وَإِذَا سَمِعُوا",            // 7 (Wa Iza Samiu)
    "وَلَوْ أَنَّنَا",              // 8 (Wa Lau Annana)
    "قَالَ الْمَلَأُ",             // 9 (Qalal Malao)
    "وَاعْلَمُوا",               // 10 (Wa A'lamu)
    "يَعْتَذِرُونَ",               // 11 (Yatazeroon)
    "وَمَا مِنْ دَابَّةٍ",           // 12 (Wa Mamin Da'abat)
    "وَمَا أُبَرِّئُ",              // 13 (Wa Ma Ubrioo)
    "رُبَمَا",                  // 14 (Rubama)
    "سُبْحَانَ الَّذِي",            // 15 (Subhanallah)
    "قَالَ أَلَمْ",               // 16 (Qal Alam)
    "اقْتَرَبَ لِلنَّاسِ",           // 17 (Aqtarabo)
    "قَدْ أَفْلَحَ",               // 18 (Qadd Aflaha)
    "وَقَالَ الَّذِينَ",            // 19 (Wa Qalallazina)
    "أَمَّنْ خَلَقَ",               // 20 (A'man Khalaq)
    "اتْلُ مَا أُوحِيَ",           // 21 (Utlu Ma Oohi)
    "وَمَنْ يَقْنُتْ",              // 22 (Wa Manyaqnut)
    "وَمَا لِيَ",                // 23 (Wa Mali)
    "فَمَنْ أَظْلَمُ",              // 24 (Faman Azlam)
    "إِلَيْهِ يُرَدُّ",              // 25 (Elahe Yuraddo)
    "حمٓ",                    // 26 (Ha'a Meem)
    "قَالَ فَمَا خَطْبُكُمْ",         // 27 (Qala Fama Khatbukum)
    "قَدْ سَمِعَ اللَّهُ",           // 28 (Qadd Sami Allah)
    "تَبَارَكَ الَّذِي",            // 29 (Tabarakallah)
    "عَمَّ يَتَسَاءَلُونَ",           // 30 (Amma Yatasa'aloon)
  ];

  /// Returns whether a Surah is Makki or Madani. 
  /// List of 114 booleans: `false` for Makki, `true` for Madani.
  /// (Index 0 corresponds to Surah 1)
  static const List<bool> isMadani = [
    false, true, true, true, true, false, false, true, true, false, // 1-10
    false, false, true, false, false, false, false, false, false, false, // 11-20
    false, true, false, true, false, false, false, false, false, false, // 21-30
    false, false, true, false, false, false, false, false, false, false, // 31-40
    false, false, false, false, false, false, true, true, true, false, // 41-50
    false, false, false, false, false, false, true, true, true, true, // 51-60
    true, true, true, true, true, true, false, false, false, false, // 61-70
    false, false, false, false, false, true, false, false, false, false, // 71-80
    false, false, false, false, false, false, false, false, false, false, // 81-90
    false, false, false, false, false, false, false, true, true, false, // 91-100
    false, false, false, false, false, false, false, false, false, true, // 101-110
    false, false, false, false // 111-114
  ];

  /// Returns the revelation type string for a given surah number (1-114).
  static String getRevelationType(int surahNumber) {
    if (surahNumber < 1 || surahNumber > 114) return 'Unknown';
    return isMadani[surahNumber - 1] ? 'Madani' : 'Makki';
  }

  /// Returns the Para name for a given para number (1-30).
  static String getParaName(int paraNumber) {
    if (paraNumber < 1 || paraNumber > 30) return '';
    return paraNames[paraNumber - 1];
  }
}
