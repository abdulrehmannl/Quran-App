import 'package:flutter/foundation.dart';

import '../data/models/ayah.dart';
import '../data/models/para.dart';
import '../data/models/surah.dart';
import '../data/repository/quran_repository.dart';
import '../services/last_read_service.dart';

/// Holds and manages all non-audio reading state: the list of Paras,
/// the Surahs within a selected Para, the Ayahs within a selected Surah,
/// the Urdu-translation-visible toggle, and the current font size.
///
/// Screens listen to this via [Provider]/[Consumer] and call its methods
/// to navigate; it never touches the database directly, only through
/// [QuranRepository].
class QuranProvider extends ChangeNotifier {
  final QuranRepository _repository;

  // ---- Last read position ----
  int? _lastReadSurahNumber;
  int? get lastReadSurahNumber => _lastReadSurahNumber;

  int _lastReadAyahIndex = 0;
  int get lastReadAyahIndex => _lastReadAyahIndex;

  int _lastReadViewModeIndex = 0;
  int get lastReadViewModeIndex => _lastReadViewModeIndex;

  QuranProvider({QuranRepository? repository})
      : _repository = repository ?? QuranRepository() {
    _loadLastRead();
    loadFavoritesAndBookmarks();
  }

  Future<void> _loadLastRead() async {
    _lastReadSurahNumber = await LastReadService.load();
    _lastReadAyahIndex = await LastReadService.loadAyahIndex();
    _lastReadViewModeIndex = await LastReadService.loadViewMode();
    final savedFontSize = await LastReadService.loadFontSize();
    if (savedFontSize != null) {
      _fontSize = savedFontSize;
    }
    notifyListeners();
  }

  /// Persists the ayah index (0-based) the user was last reading.
  /// Called from [ReadingScreen] when the user navigates away.
  Future<void> saveLastReadAyahIndex(int ayahIndex) async {
    _lastReadAyahIndex = ayahIndex;
    await LastReadService.saveAyahIndex(ayahIndex);
    notifyListeners();
  }

  /// Persists the view mode index the user was last using.
  Future<void> saveLastReadViewModeIndex(int viewModeIndex) async {
    _lastReadViewModeIndex = viewModeIndex;
    await LastReadService.saveViewMode(viewModeIndex);
    notifyListeners();
  }

  // ---- Para list state ----

  List<Para> _paras = [];
  List<Para> get paras => _paras;

  bool _isLoadingParas = false;
  bool get isLoadingParas => _isLoadingParas;

  /// Loads all 30 Paras. Call once when the Para list screen opens.
  Future<void> loadParas() async {
    if (_paras.isNotEmpty) return; // Already loaded; Paras never change.
    _isLoadingParas = true;
    notifyListeners();

    _paras = await _repository.getAllParas();

    _isLoadingParas = false;
    notifyListeners();
  }

  // ---- Surah list (within a Para) state ----

  int? _selectedParaNumber;
  int? get selectedParaNumber => _selectedParaNumber;

  List<Surah> _surahsInSelectedPara = [];
  List<Surah> get surahsInSelectedPara => _surahsInSelectedPara;

  bool _isLoadingSurahs = false;
  bool get isLoadingSurahs => _isLoadingSurahs;

  /// Loads the Surahs belonging to [paraNumber] and marks it as selected.
  Future<void> loadSurahsForPara(int paraNumber) async {
    _selectedParaNumber = paraNumber;
    _isLoadingSurahs = true;
    _surahsInSelectedPara = [];
    notifyListeners();

    _surahsInSelectedPara = await _repository.getSurahsInPara(paraNumber);

    _isLoadingSurahs = false;
    notifyListeners();
  }

  // ---- Reading screen (Ayahs within a Surah) state ----

  Surah? _selectedSurah;
  Surah? get selectedSurah => _selectedSurah;

  List<Ayah> _ayahsInSelectedSurah = [];
  List<Ayah> get ayahsInSelectedSurah => _ayahsInSelectedSurah;

  bool _isLoadingAyahs = true;
  bool get isLoadingAyahs => _isLoadingAyahs;

  /// Loads the full Ayah list for [surahNumber] and marks it as selected.
  Future<void> loadSurahForReading(int surahNumber) async {
    // Persist the surah number immediately so "Continue Reading" always knows
    // which surah the user last opened.  We do NOT reset the ayah index here —
    // that is managed exclusively by ReadingScreen.dispose() (which saves
    // wherever the user actually scrolled to) and by initState() (which
    // initialises _currentVisibleAyahIndex = widget.initialAyahIndex).
    _lastReadSurahNumber = surahNumber;
    await LastReadService.save(surahNumber);
    debugPrint('loadSurahForReading started for surah: $surahNumber');
    _isLoadingAyahs = true;
    _ayahsInSelectedSurah = [];
    debugPrint('loadSurahForReading: before first notifyListeners');
    notifyListeners();
    debugPrint('loadSurahForReading: after first notifyListeners');

    try {
      _selectedSurah = await _repository.getSurahByNumber(surahNumber);
      _ayahsInSelectedSurah = await _repository.getAyahsForSurah(surahNumber);
      debugPrint('loadSurahForReading: repository returned ${_ayahsInSelectedSurah.length} ayahs');
    } catch (e, stack) {
      // Surface the error in debug; in production the list stays empty and
      // the reading screen's retry logic will re-attempt.
      debugPrint('loadSurahForReading error: $e\n$stack');
    } finally {
      _isLoadingAyahs = false;
      debugPrint('loadSurahForReading: before final notifyListeners');
      notifyListeners();
      debugPrint('loadSurahForReading: after final notifyListeners');
    }
  }

  /// Clears reading-screen state. Call when leaving the reading screen
  /// so stale data isn't briefly shown if the user opens another Surah.
  void clearReadingState() {
    _selectedSurah = null;
    _ayahsInSelectedSurah = [];
    notifyListeners();
  }

  // ---- All Surahs list (for the Surahs tab) ----

  List<Surah> _allSurahs = [];
  List<Surah> get allSurahs => _allSurahs;

  bool _isLoadingAllSurahs = false;
  bool get isLoadingAllSurahs => _isLoadingAllSurahs;

  /// Gets a single Surah by number, from cache if available, else from repo.
  Future<Surah?> getSurahByNumber(int number) async {
    if (_allSurahs.isNotEmpty) {
      return _allSurahs.firstWhere((s) => s.surahNumber == number);
    }
    return await _repository.getSurahByNumber(number);
  }

  /// Loads all 114 Surahs once. Used by the Surahs tab in [ParaListScreen].
  Future<void> loadAllSurahs() async {
    if (_allSurahs.isNotEmpty) return; // Already loaded.
    _isLoadingAllSurahs = true;
    notifyListeners();

    try {
      _allSurahs = await _repository.getAllSurahs();
    } catch (e, stack) {
      debugPrint('loadAllSurahs error: $e\n$stack');
    } finally {
      _isLoadingAllSurahs = false;
      notifyListeners();
    }
  }

  /// Fetches every single Ayah in the Quran. Used for the global download feature.
  Future<List<Ayah>> getAllQuranAyahs() async {
    List<Ayah> all = [];
    for (int i = 1; i <= 114; i++) {
      all.addAll(await _repository.getAyahsForSurah(i));
    }
    return all;
  }

  // ---- Urdu translation toggle ----

  bool _urduTranslationEnabled = false;
  bool get urduTranslationEnabled => _urduTranslationEnabled;

  void setUrduTranslationEnabled(bool enabled) {
    if (_urduTranslationEnabled == enabled) return;
    _urduTranslationEnabled = enabled;
    notifyListeners();
  }

  // ---- Favorites and Bookmarks ----

  Set<int> _favoriteSurahs = {};
  Set<int> get favoriteSurahs => _favoriteSurahs;

  Set<int> _bookmarkedAyahs = {};
  Set<int> get bookmarkedAyahs => _bookmarkedAyahs;

  Future<void> loadFavoritesAndBookmarks() async {
    _favoriteSurahs = await _repository.getFavoriteSurahNumbers();
    _bookmarkedAyahs = await _repository.getBookmarkedAyahNumbers();
    notifyListeners();
  }

  Future<void> toggleFavoriteSurah(int surahNumber) async {
    final isFavorite = _favoriteSurahs.contains(surahNumber);
    await _repository.toggleFavoriteSurah(surahNumber, !isFavorite);
    if (isFavorite) {
      _favoriteSurahs.remove(surahNumber);
    } else {
      _favoriteSurahs.add(surahNumber);
    }
    notifyListeners();
  }

  Future<void> toggleBookmark(int globalAyahNumber) async {
    final isBookmarked = _bookmarkedAyahs.contains(globalAyahNumber);
    await _repository.toggleBookmark(globalAyahNumber, !isBookmarked);
    if (isBookmarked) {
      _bookmarkedAyahs.remove(globalAyahNumber);
    } else {
      _bookmarkedAyahs.add(globalAyahNumber);
    }
    notifyListeners();
  }

  Future<List<Surah>> getFavoriteSurahsList() async {
    return await _repository.getFavoriteSurahs();
  }

  Future<List<Ayah>> getBookmarkedAyahsList() async {
    return await _repository.getBookmarkedAyahs();
  }
  // ---- Font size (for pinch-zoom + slider) ----

  static const double _minFontSize = 24.0;
  static const double _maxFontSize = 56.0;
  static const double _defaultFontSize = 32.0;

  double _fontSize = _defaultFontSize;
  double get fontSize => _fontSize;
  double get minFontSize => _minFontSize;
  double get maxFontSize => _maxFontSize;

  /// Sets font size directly, clamped to the allowed range.
  /// Used by both the font-size slider and pinch-zoom gesture handling.
  void setFontSize(double size) {
    final clamped = size.clamp(_minFontSize, _maxFontSize);
    if (clamped == _fontSize) return;
    _fontSize = clamped;
    LastReadService.saveFontSize(clamped);
    notifyListeners();
  }
}
