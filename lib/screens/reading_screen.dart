
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../audio/audio_queue_manager.dart';
import '../providers/audio_provider.dart';
import '../providers/quran_provider.dart';
import '../widgets/ayah_tile.dart';
import '../widgets/font_size_slider.dart';
import '../widgets/play_button.dart';
import '../widgets/quran_book_view.dart';
import '../widgets/surah_header.dart';

/// Toggle between a verse-by-verse list and a continuous book-page view.
enum _ViewMode { verse, book }



/// The main reading screen for a single Surah.
///
/// ### Root cause of blank-screen bug (Issues 2 & 4)
///
/// The previous approach checked `quranProvider.isLoadingAyahs` from Provider
/// in the build method. However Flutter's `context.watch` can miss a
/// `notifyListeners()` call when it fires during the navigation push animation
/// (the element is temporarily inactive mid-transition). This caused the
/// text to never appear unless something else (e.g. audio download) forced
/// an unrelated rebuild that happened to pick up the already-loaded data.
///
/// ### Fix
///
/// Track loading state **locally** via `_isLoading` (a `StatefulWidget` field
/// initialised to `true`). Local `setState` is always delivered — it bypasses
/// the Provider subscription entirely. Provider's `context.watch` is still
/// used for content display, font size, and playback highlighting; it is NOT
/// used as the loading gate.
class ReadingScreen extends StatefulWidget {
  final int surahNumber;
  /// If non-null, the screen will scroll to this ayah index (0-based)
  /// once the data finishes loading — used by "Continue Reading".
  final int initialAyahIndex;
  /// If non-null, the screen will start in this view mode (0 = verse, 1 = book).
  final int initialViewModeIndex;

  const ReadingScreen({
    super.key,
    required this.surahNumber,
    this.initialAyahIndex = 0,
    this.initialViewModeIndex = 0,
  });

  @override
  State<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends State<ReadingScreen> {
  late ScrollController _scrollController; // For Book View
  final ItemScrollController _verseScrollController = ItemScrollController();
  final ItemPositionsListener _versePositionsListener = ItemPositionsListener.create();

  int? _lastHighlightedIndex;
  int? _selectedAyahIndex;
  late _ViewMode _viewMode;
  late PageController _pageController;



  // ── Local loading state ──────────────────────────────────────────────────
  bool _isLoading = true;
  bool _loadFailed = false;

  static const int _maxRetries = 3;
  int _retryCount = 0;

  // Tracks the topmost visible ayah as the user scrolls, so we can
  // save it as the "last read position" when the screen is closed.
  int _currentVisibleAyahIndex = 0;
  bool _isInitialScrollDone = false;

  // Tracks the last ayah that was explicitly interacted with (tapped or
  // reached via audio playback). This takes priority over scroll-based
  // position when saving on dispose, ensuring that a tapped or played
  // verse is never overwritten by a scroll-position estimate.
  int? _lastExplicitAyahIndex;

  // Saved references so dispose() can use them safely.
  late AudioProvider _audioProvider;
  late QuranProvider _quranProvider;

  @override
  void initState() {
    super.initState();
    _audioProvider = context.read<AudioProvider>();
    _quranProvider = context.read<QuranProvider>();
    _currentVisibleAyahIndex = widget.initialAyahIndex;
    // Restore the selected/highlighted verse from the last session so the
    // user can immediately see which verse they left off at.
    _selectedAyahIndex = widget.initialAyahIndex > 0 ? widget.initialAyahIndex : null;
    // Pre-seed the explicit index so that going straight back without
    // scrolling or playing still saves the correct restored verse.
    _lastExplicitAyahIndex = widget.initialAyahIndex > 0 ? widget.initialAyahIndex : null;
    _viewMode = _ViewMode.values[widget.initialViewModeIndex.clamp(0, _ViewMode.values.length - 1)];
    _pageController = PageController(initialPage: _viewMode.index);

    _scrollController = ScrollController();

    _scheduleLoad();

    // Track which ayah is roughly visible so we can save it on exit.
    _scrollController.addListener(_onScrollBook);
    _versePositionsListener.itemPositions.addListener(_onScrollVerse);
    _audioProvider.addListener(_onAudioChanged);
  }

  void _onAudioChanged() {
    final playingIndex = _audioProvider.currentlyPlayingAyahIndex;
    if (_audioProvider.isSurahLoaded(widget.surahNumber) &&
        _audioProvider.playbackStatus != PlaybackStatus.stopped &&
        playingIndex != null) {
      // Always update both trackers so the audio position is never lost.
      _currentVisibleAyahIndex = playingIndex;
      _lastExplicitAyahIndex = playingIndex;
      _quranProvider.saveLastReadAyahIndex(playingIndex);
    }
  }

  // ── Loading ──────────────────────────────────────────────────────────────

  void _scheduleLoad() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      await _quranProvider.loadSurahForReading(widget.surahNumber);

      if (!mounted) return;

      if (_quranProvider.ayahsInSelectedSurah.isEmpty) {
        if (_retryCount < _maxRetries) {
          _retryCount++;
          debugPrint(
              'ReadingScreen: ayahs still empty — retry #$_retryCount');
          _scheduleLoad();
        } else {
          setState(() {
            _isLoading = false;
            _loadFailed = true;
          });
        }
      } else {
        setState(() => _isLoading = false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (_viewMode == _ViewMode.book && widget.initialAyahIndex > 0) {
            _scrollToAyah(widget.initialAyahIndex, animate: false);
          }
          // Only after we've jumped to the correct ayah should we allow scroll listeners
          // to overwrite the database.
          _isInitialScrollDone = true;
        });
      }
    });
  }

  // ── Disposal ─────────────────────────────────────────────────────────────

  @override
  void dispose() {
    _audioProvider.removeListener(_onAudioChanged);
    _scrollController.removeListener(_onScrollBook);
    _versePositionsListener.itemPositions.removeListener(_onScrollVerse);

    // Save the most accurate position before leaving.
    // Priority: explicit (tapped / audio-played) verse > scroll estimate.
    // This prevents the scroll-position estimator from overwriting a
    // deliberately selected or currently-playing verse.
    final indexToSave = _lastExplicitAyahIndex ?? _currentVisibleAyahIndex;
    _quranProvider.saveLastReadAyahIndex(indexToSave);
    _quranProvider.saveLastReadViewModeIndex(_viewMode.index);
    Future.microtask(() {
      _audioProvider.stopAndClear();
    });
    _scrollController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  // ── Scroll tracker ────────────────────────────────────────────────────────

  /// Called on every scroll event. Estimates which ayah is at the top of
  /// the viewport and persists it immediately to SharedPreferences so the
  /// position survives even if the OS kills the app (dispose() may never run).
  void _onScrollVerse() {
    if (_isLoading || _loadFailed) return;
    if (_viewMode != _ViewMode.verse) return;
    
    final positions = _versePositionsListener.itemPositions.value;
    if (positions.isEmpty) return;
    
    // Find the first item that is at least partially visible on screen
    final visibleItems = positions.where((p) => p.itemTrailingEdge > 0).toList();
    if (visibleItems.isEmpty) return;
    visibleItems.sort((a, b) => a.index.compareTo(b.index));
    final firstItem = visibleItems.first;
    
    // Index 0 is the header, Index 1 is Ayah 0, etc.
    final estimated = (firstItem.index - 1).clamp(0, _quranProvider.ayahsInSelectedSurah.length - 1);
    
    if (estimated != _currentVisibleAyahIndex) {
      _currentVisibleAyahIndex = estimated;
      // Only overwrite the explicit selection if the user has scrolled
      // away from it (more than a few verses), so a casual scroll while
      // an ayah is highlighted doesn't erase that selection.
      final explicit = _lastExplicitAyahIndex;
      if (explicit == null || (estimated - explicit).abs() > 2) {
        _lastExplicitAyahIndex = estimated;
      }
      _quranProvider.saveLastReadAyahIndex(_lastExplicitAyahIndex ?? estimated);
    }
  }

  void _onScrollBook() {
    if (_isLoading || _loadFailed || !_isInitialScrollDone) return;
    if (_viewMode != _ViewMode.book) return;
    if (!_scrollController.hasClients) return;
    final ayahs = _quranProvider.ayahsInSelectedSurah;
    if (ayahs.isEmpty) return;

    final maxExtent = _scrollController.position.maxScrollExtent;
    if (maxExtent <= 0) return;
    final fraction = _scrollController.offset / maxExtent;
    final totalChars =
        ayahs.fold<int>(0, (sum, a) => sum + a.arabicText.length);
    final charTarget = (fraction * totalChars).round();
    int charsSoFar = 0;
    int estimated = 0;
    for (int i = 0; i < ayahs.length; i++) {
      charsSoFar += ayahs[i].arabicText.length;
      if (charsSoFar >= charTarget) {
        estimated = i;
        break;
      }
      estimated = i;
    }
    estimated = estimated.clamp(0, ayahs.length - 1);

    if (estimated != _currentVisibleAyahIndex) {
      _currentVisibleAyahIndex = estimated;
      // Only overwrite the explicit selection if the user has scrolled
      // away from it significantly (more than a few verses).
      final explicit = _lastExplicitAyahIndex;
      if (explicit == null || (estimated - explicit).abs() > 2) {
        _lastExplicitAyahIndex = estimated;
      }
      // Persist immediately so the OS-killed-app case is also covered.
      _quranProvider.saveLastReadAyahIndex(_lastExplicitAyahIndex ?? estimated);
    }
  }



  // ── Scroll helper ─────────────────────────────────────────────────────────

  void _scrollToAyah(int ayahIndex, {bool animate = true}) {
    if (_viewMode == _ViewMode.book) {
      if (!_scrollController.hasClients) return;

      final ayahs = _quranProvider.ayahsInSelectedSurah;
      if (ayahs.isEmpty) return;

      int totalChars = 0;
      int charsBefore = 0;
      for (int i = 0; i < ayahs.length; i++) {
        if (i < ayahIndex) {
          charsBefore += ayahs[i].arabicText.length;
        }
        totalChars += ayahs[i].arabicText.length;
      }

      if (totalChars > 0) {
        final fraction = charsBefore / totalChars;
        // Adding a slight offset to ensure the highlighted text is visible and somewhat centered
        final maxScroll = _scrollController.position.maxScrollExtent;
        final targetOffset = maxScroll * fraction;
        final clamped = targetOffset.clamp(0.0, maxScroll);
        
        if (animate) {
          _scrollController.animateTo(
            clamped,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
          );
        } else {
          _scrollController.jumpTo(clamped);
        }
      }
      return;
    }

    if (_viewMode == _ViewMode.verse) {
      if (!_verseScrollController.isAttached) return;
      // Index 0 is the Surah header, Ayah 0 is at index 1.
      // If we are scrolling to the very first Ayah, it is much better UX 
      // to scroll to the Surah header (index 0) so the header isn't cut off.
      final targetIndex = ayahIndex == 0 ? 0 : ayahIndex + 1;
      
      if (animate) {
        _verseScrollController.scrollTo(
          index: targetIndex,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      } else {
        _verseScrollController.jumpTo(index: targetIndex);
      }
    }
  }



  // ── Handlers ─────────────────────────────────────────────────────────────

  Future<void> _handlePlayPressed({int? startIndex}) async {
    final ayahs = _quranProvider.ayahsInSelectedSurah;
    if (ayahs.isEmpty) return;

    final includeUrdu = _quranProvider.urduTranslationEnabled;

    final alreadyReady = await _audioProvider.isSurahAudioReady(
      ayahs: ayahs,
      includeUrdu: includeUrdu,
    );
    if (!mounted) return;

    if (!alreadyReady) {
      await _audioProvider.downloadSurahAudio(
        surahNumber: widget.surahNumber,
        ayahs: ayahs,
        includeUrdu: includeUrdu,
      );
      if (!mounted) return;
      if (_audioProvider.downloadError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_audioProvider.downloadError!)),
        );
        return;
      }
    }

    if (!mounted) return;

    final isLoaded = _audioProvider.isSurahLoaded(widget.surahNumber);
    final isStopped = _audioProvider.playbackStatus == PlaybackStatus.stopped;
    final playFrom = startIndex ?? _selectedAyahIndex ?? 0;

    if (isLoaded && !isStopped && startIndex == null && _selectedAyahIndex == null) {
      await _audioProvider.resume();
    } else {
      if (mounted) {
        setState(() => _selectedAyahIndex = null);
      }
      await _audioProvider.play(
        surahNumber: widget.surahNumber,
        ayahs: ayahs,
        includeUrdu: includeUrdu,
        startIndex: playFrom,
      );
    }
  }

  void _showAyahOptions(int ayahIndex) {
    final audioProvider = context.read<AudioProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final ayah = _quranProvider.ayahsInSelectedSurah[ayahIndex];
    
    showModalBottomSheet(
      context: context,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Verse ${ayah.ayahNumberInSurah}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Icon(Icons.play_circle_outline, color: colorScheme.primary),
                title: Text('Play from here', style: TextStyle(color: colorScheme.onSurface)),
                onTap: () {
                  Navigator.pop(context);
                  if (audioProvider.isSurahLoaded(widget.surahNumber) && audioProvider.playbackStatus != PlaybackStatus.stopped) {
                    audioProvider.seekToAyah(ayahIndex);
                  } else {
                    _handlePlayPressed(startIndex: ayahIndex);
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.bookmark_border, color: colorScheme.primary),
                title: Text('Add to Bookmarks', style: TextStyle(color: colorScheme.onSurface)),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(context);
                  final wasBookmarked = _quranProvider.bookmarkedAyahs.contains(ayah.globalAyahNumber);
                  await _quranProvider.toggleBookmark(ayah.globalAyahNumber);
                  if (mounted) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          !wasBookmarked
                              ? 'Bookmark added'
                              : 'Bookmark removed',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleUrduToggle(bool enabled) async {
    if (enabled && _viewMode == _ViewMode.book) {
      _pageController.animateToPage(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }

    _quranProvider.setUrduTranslationEnabled(enabled);

    if (_audioProvider.isSurahLoaded(widget.surahNumber)) {
      final ayahs = _quranProvider.ayahsInSelectedSurah;
      final ready = await _audioProvider.isSurahAudioReady(
        ayahs: ayahs,
        includeUrdu: enabled,
      );
      if (!mounted) return;

      if (!ready) {
        await _audioProvider.downloadSurahAudio(
          surahNumber: widget.surahNumber,
          ayahs: ayahs,
          includeUrdu: enabled,
        );
        if (!mounted) return;
      }
      await _audioProvider.toggleUrduAudio(enabled);
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // context.watch is still needed for content (ayahs list, font size,
    // Urdu toggle, playback highlight). It is NOT the loading gate.
    final quranProvider = context.watch<QuranProvider>();
    final audioProvider = context.watch<AudioProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    // debugPrint removed — it fired on every audio tick and every scroll
    // rebuild, adding unnecessary CPU overhead during playback/scrolling.

    final playingIndex = audioProvider.currentlyPlayingAyahIndex;

    // Auto-scroll after content is loaded.
    if (!_isLoading &&
        !_loadFailed &&
        playingIndex != null &&
        playingIndex != _lastHighlightedIndex) {
      _lastHighlightedIndex = playingIndex;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrollToAyah(playingIndex);
      });
    }

    // Derive the current Para number from the topmost visible ayah
    final ayahs = quranProvider.ayahsInSelectedSurah;
    int currentParaNumber = quranProvider.selectedSurah?.startingParaNumber ?? 1;
    if (ayahs.isNotEmpty && _currentVisibleAyahIndex < ayahs.length) {
      currentParaNumber = ayahs[_currentVisibleAyahIndex].paraNumber;
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      // ── Custom Quran-style AppBar ─────────────────────────────────────────
      appBar: _buildQuranAppBar(quranProvider, currentParaNumber, colorScheme),
      // ── Body ──────────────────────────────────────────────────────────────
      body: _isLoading
          ? _buildLoadingState(colorScheme)
          : _loadFailed
              ? _buildErrorState(colorScheme)
              : PageView(
                  controller: _pageController,
                  onPageChanged: (index) {
                    final targetIndex = _currentVisibleAyahIndex;
                    setState(() {
                      _viewMode = _ViewMode.values[index];
                    });
                    _quranProvider.saveLastReadViewModeIndex(index);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _scrollToAyah(targetIndex, animate: false);
                    });
                  },
                  children: [
                    // RepaintBoundary isolates each view so that audio-driven
                    // rebuilds (which happen many times per second during
                    // playback) only repaint the active page, not both.
                    RepaintBoundary(
                      child: _buildVerseView(quranProvider, audioProvider, playingIndex ?? _selectedAyahIndex, colorScheme),
                    ),
                    RepaintBoundary(
                      child: _buildBookView(quranProvider, playingIndex ?? _selectedAyahIndex, colorScheme),
                    ),
                  ],
                ),
      // ── Bottom bar ────────────────────────────────────────────────────────
      bottomNavigationBar: (_isLoading || _loadFailed)
          ? null
          : _buildBottomBar(audioProvider, colorScheme),
    );
  }

  // ── Quran-style AppBar ────────────────────────────────────────────────────

  PreferredSizeWidget _buildQuranAppBar(QuranProvider quranProvider, int paraNumber, ColorScheme colorScheme) {
    final surahName = quranProvider.selectedSurah?.englishName ?? 'Read';

    return PreferredSize(
      preferredSize: const Size.fromHeight(56),
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.onSurfaceVariant,
          boxShadow: const [
            BoxShadow(
              color: Color(0x44000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Row(
            children: [
              // Back button
              IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded, color: colorScheme.surface, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
              // View mode toggle
              IconButton(
                tooltip: _viewMode == _ViewMode.verse ? 'Book View' : 'Verse View',
                icon: Icon(
                  _viewMode == _ViewMode.verse
                      ? Icons.menu_book_rounded
                      : Icons.view_list_rounded,
                  color: colorScheme.surface,
                  size: 20,
                ),
                onPressed: (_isLoading || _loadFailed)
                    ? null
                    : () {
                        final targetPage = _viewMode == _ViewMode.verse ? 1 : 0;
                        _pageController.animateToPage(
                          targetPage,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
              ),
              // ── Center: Para# | Surah name ───────────────────────────────
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _AppBarChip(label: 'Para $paraNumber', colorScheme: colorScheme),
                    const SizedBox(width: 8),
                    _AppBarChip(label: surahName, colorScheme: colorScheme),
                  ],
                ),
              ),
              // ── Right: compact Urdu toggle ────────────────────────────────
              Text('Urdu', style: TextStyle(color: colorScheme.surface, fontSize: 12)),
              const SizedBox(width: 2),
              Transform.scale(
                scale: 0.75,
                child: Switch(
                  value: context.watch<QuranProvider>().urduTranslationEnabled,
                  onChanged: _isLoading ? null : _handleUrduToggle,
                  activeThumbColor: colorScheme.outlineVariant,
                  activeTrackColor: colorScheme.primary,
                  inactiveThumbColor: colorScheme.surface.withValues(alpha: 0.5),
                  inactiveTrackColor: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }

  // ── Loading state ─────────────────────────────────────────────────────────

  Widget _buildLoadingState(ColorScheme colorScheme) {
    return Container(
      color: colorScheme.surface,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
            ),
            const SizedBox(height: 16),
            Text(
              'Loading Surah...',
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Error state ──────────────────────────────────────────────────────────

  Widget _buildErrorState(ColorScheme colorScheme) {
    return Container(
      color: colorScheme.surface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Color(0xFF6B2020)),
              const SizedBox(height: 16),
              Text(
                'Could not load Surah data.',
                style: TextStyle(fontSize: 18, color: colorScheme.onSurface),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'The database may still be initialising on first launch. '
                'Please tap Retry.',
                style: TextStyle(fontSize: 14, color: colorScheme.onSurface),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.onSurfaceVariant,
                  foregroundColor: colorScheme.surface,
                ),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _loadFailed = false;
                    _retryCount = 0;
                  });
                  _scheduleLoad();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Verse view ───────────────────────────────────────────────────────────

  Widget _buildVerseView(
    QuranProvider quranProvider,
    AudioProvider audioProvider,
    int? playingIndex,
    ColorScheme colorScheme,
  ) {
    return Column(
      children: [
        // Font size slider — styled to match parchment theme
        Container(
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.08),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: FontSizeSlider(
            value: quranProvider.fontSize,
            min: quranProvider.minFontSize,
            max: quranProvider.maxFontSize,
            onChanged: quranProvider.setFontSize,
          ),
        ),
        Expanded(
          child: Container(
            color: colorScheme.surface,
            child: ScrollablePositionedList.builder(
              itemScrollController: _verseScrollController,
              itemPositionsListener: _versePositionsListener,
              initialScrollIndex: _currentVisibleAyahIndex == 0 ? 0 : _currentVisibleAyahIndex + 1, 
              itemCount: quranProvider.ayahsInSelectedSurah.length + 2, // header + ayahs + padding
              itemBuilder: (context, index) {
                if (index == 0) {
                  if (quranProvider.selectedSurah != null) {
                    return SurahHeader(surah: quranProvider.selectedSurah!);
                  }
                  return const SizedBox();
                }
                
                final ayahIndex = index - 1;
                if (ayahIndex >= quranProvider.ayahsInSelectedSurah.length) {
                  return const SizedBox(height: 100); // Bottom padding
                }
                
                final ayah = quranProvider.ayahsInSelectedSurah[ayahIndex];
                
                bool showRuku = false;
                String? hizbLabel;
                
                if (ayahIndex > 0) {
                  final prevAyah = quranProvider.ayahsInSelectedSurah[ayahIndex - 1];
                  if (ayah.rukuNumber != prevAyah.rukuNumber) {
                    showRuku = true;
                  }
                  if (ayah.hizbQuarter != prevAyah.hizbQuarter) {
                    int quarterInJuz = (ayah.hizbQuarter - 1) % 8;
                    if (quarterInJuz == 2) {
                      hizbLabel = 'ربع';
                    } else if (quarterInJuz == 4) {
                      hizbLabel = 'نصف';
                    } else if (quarterInJuz == 6) {
                      hizbLabel = 'الثلثة';
                    }
                  }
                } else {
                  showRuku = true;
                }

                return AyahTile(
                  ayah: ayah,
                  showUrdu: quranProvider.urduTranslationEnabled,
                  isHighlighted: playingIndex == ayahIndex,
                  fontSize: quranProvider.fontSize,
                  showRuku: showRuku,
                  hizbQuarterLabel: hizbLabel,
                  isLast: ayahIndex == quranProvider.ayahsInSelectedSurah.length - 1,
                  onTap: () async {
                    if (audioProvider.isSurahLoaded(widget.surahNumber) && audioProvider.playbackStatus != PlaybackStatus.stopped) {
                      await audioProvider.seekToAyah(ayahIndex);
                    } else {
                      setState(() {
                        _selectedAyahIndex = ayahIndex;
                      });
                      // Keep all position trackers in sync so that going
                      // back immediately after tapping saves the tapped verse.
                      _currentVisibleAyahIndex = ayahIndex;
                      _lastExplicitAyahIndex = ayahIndex;
                      _quranProvider.saveLastReadAyahIndex(ayahIndex);
                    }
                  },
                  onLongPress: () {
                    _showAyahOptions(ayahIndex);
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // ── Book view ────────────────────────────────────────────────────────────

  Widget _buildBookView(QuranProvider quranProvider, int? playingIndex, ColorScheme colorScheme) {
    return Column(
      children: [
        Container(
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.08),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: FontSizeSlider(
            value: quranProvider.fontSize,
            min: quranProvider.minFontSize,
            max: quranProvider.maxFontSize,
            onChanged: quranProvider.setFontSize,
          ),
        ),
        Expanded(
          child: QuranBookView(
            ayahs: quranProvider.ayahsInSelectedSurah,
            fontSize: quranProvider.fontSize,
            surahNumber: widget.surahNumber,
            highlightedIndex: playingIndex,
            scrollController: _scrollController,
            onAyahTapped: (ayahIndex) async {
              final audioProvider = context.read<AudioProvider>();
              if (audioProvider.isSurahLoaded(widget.surahNumber) && audioProvider.playbackStatus != PlaybackStatus.stopped) {
                await audioProvider.seekToAyah(ayahIndex);
              } else {
                setState(() {
                  _selectedAyahIndex = ayahIndex;
                });
                // Keep all position trackers in sync so that going
                // back immediately after tapping saves the tapped verse.
                _currentVisibleAyahIndex = ayahIndex;
                _lastExplicitAyahIndex = ayahIndex;
                _quranProvider.saveLastReadAyahIndex(ayahIndex);
              }
            },
            onAyahLongPressed: (ayahIndex) {
              _showAyahOptions(ayahIndex);
            },
          ),
        ),
      ],
    );
  }

  // ── Bottom bar ─────────────────────────────────────────────────────────────

  Widget _buildBottomBar(AudioProvider audioProvider, ColorScheme colorScheme) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.onSurfaceVariant,
        boxShadow: const [
          BoxShadow(
            color: Color(0x44000000),
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: _buildBottomControls(audioProvider, colorScheme),
        ),
      ),
    );
  }

  // ── Bottom controls ───────────────────────────────────────────────────────

  Widget _buildBottomControls(AudioProvider audioProvider, ColorScheme colorScheme) {
    if (audioProvider.isDownloading) {
      final fraction = audioProvider.downloadProgress?.fraction ?? 0;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Downloading audio (${(fraction * 100).toStringAsFixed(0)}%)',
            style: TextStyle(fontSize: 15, color: colorScheme.surface),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: fraction == 0 ? null : fraction,
            backgroundColor: colorScheme.primary.withValues(alpha: 0.3),
            valueColor: AlwaysStoppedAnimation<Color>(colorScheme.outlineVariant),
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: Icon(Icons.skip_previous_rounded, color: colorScheme.surface),
          iconSize: 36,
          onPressed: widget.surahNumber > 1
              ? () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => ReadingScreen(
                        surahNumber: widget.surahNumber - 1,
                        initialViewModeIndex: _viewMode.index,
                      ),
                    ),
                  );
                }
              : null,
        ),
        const SizedBox(width: 16),
        PlayButton(
          status: audioProvider.isSurahLoaded(widget.surahNumber)
              ? audioProvider.playbackStatus
              : PlaybackStatus.stopped,
          onPlay: _handlePlayPressed,
          onPause: audioProvider.pause,
        ),
        const SizedBox(width: 16),
        IconButton(
          icon: Icon(Icons.skip_next_rounded, color: colorScheme.surface),
          iconSize: 36,
          onPressed: widget.surahNumber < 114
              ? () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => ReadingScreen(
                        surahNumber: widget.surahNumber + 1,
                        initialViewModeIndex: _viewMode.index,
                      ),
                    ),
                  );
                }
              : null,
        ),
      ],
    );
  }
}



// ── Helper: chip label in AppBar ─────────────────────────────────────────────

class _AppBarChip extends StatelessWidget {
  final String label;
  final ColorScheme colorScheme;
  const _AppBarChip({required this.label, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6), width: 1),
        borderRadius: BorderRadius.circular(4),
        color: colorScheme.primary.withValues(alpha: 0.25),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: colorScheme.surface,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

