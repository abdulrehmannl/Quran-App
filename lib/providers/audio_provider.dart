import 'dart:async';

import 'package:flutter/foundation.dart';

import '../audio/audio_download_manager.dart';
import '../audio/audio_queue_manager.dart';
import '../data/models/ayah.dart';

/// UI-facing playback/download state for the currently open Surah.
///
/// Wraps [AudioQueueManager] (playback) and [AudioDownloadManager]
/// (downloading), converting their streams into [ChangeNotifier] state
/// that widgets can listen to via [Consumer]/[Provider].
///
/// One instance of this provider lives for the lifetime of the app
/// (registered at the top level), but its "current Surah" state is
/// reset whenever the user opens a different Surah via [loadSurah].
class AudioProvider extends ChangeNotifier {
  final AudioQueueManager _queueManager;
  final AudioDownloadManager _downloadManager;

  StreamSubscription<PlaybackStatus>? _statusSubscription;
  StreamSubscription<int?>? _ayahIndexSubscription;

  /// Public constructor. Resolves a single shared [AudioDownloadManager]
  /// instance (creating one if not supplied) and passes that same
  /// instance to the [AudioQueueManager] — this avoids ever creating two
  /// separate download managers (which would waste resources and risk
  /// one of them never being disposed).
  factory AudioProvider({
    AudioQueueManager? queueManager,
    AudioDownloadManager? downloadManager,
  }) {
    final resolvedDownloadManager = downloadManager ?? AudioDownloadManager();
    final resolvedQueueManager = queueManager ??
        AudioQueueManager(downloadManager: resolvedDownloadManager);
    return AudioProvider._internal(resolvedQueueManager, resolvedDownloadManager);
  }

  AudioProvider._internal(this._queueManager, this._downloadManager) {
    _statusSubscription = _queueManager.statusStream.listen((status) {
      _playbackStatus = status;
      notifyListeners();
    });
    _ayahIndexSubscription = _queueManager.ayahIndexStream.listen((index) {
      _currentlyPlayingAyahIndex = index;
      notifyListeners();
    });
  }

  /// Emits once (with no value) when the playlist reaches its natural end —
  /// i.e. all Ayahs have finished playing without the user stopping or seeking.
  /// The reading screen listens to this to show the completion sheet.
  Stream<void> get completionStream => _queueManager.completionStream;

  // ---- Playback state ----

  PlaybackStatus _playbackStatus = PlaybackStatus.stopped;
  PlaybackStatus get playbackStatus => _playbackStatus;

  int? _currentlyPlayingAyahIndex;
  int? get currentlyPlayingAyahIndex => _currentlyPlayingAyahIndex;

  int? _loadedSurahNumber;

  // ---- Storage state ----
  
  double _downloadedMb = 0.0;
  double get downloadedMb => _downloadedMb;

  Future<void> refreshDownloadedSize() async {
    _downloadedMb = await _downloadManager.getDownloadedSizeMb();
    notifyListeners();
  }

  Future<void> clearAllAudioData() async {
    await stopAndClear();
    await _downloadManager.clearAllAudioData();
    await refreshDownloadedSize();
  }

  // ---- Download state ----

  bool _isDownloading = false;
  bool get isDownloading => _isDownloading;

  bool _isDownloadPaused = false;
  bool get isDownloadPaused => _isDownloadPaused;

  DownloadProgress? _downloadProgress;
  DownloadProgress? get downloadProgress => _downloadProgress;

  String? _downloadError;
  String? get downloadError => _downloadError;

  /// Checks whether the given Surah's audio is fully downloaded already,
  /// for the given Urdu-included requirement.
  Future<bool> isSurahAudioReady({
    required List<Ayah> ayahs,
    required bool includeUrdu,
  }) async {
    final arabicReady = await _downloadManager.isArabicAudioDownloaded(ayahs);
    if (!includeUrdu) return arabicReady;
    final urduReady = await _downloadManager.isUrduAudioDownloaded(ayahs);
    return arabicReady && urduReady;
  }

  /// Downloads whatever audio is missing for [ayahs]. Safe to call
  /// even if some/all files are already downloaded (those are skipped).
  Future<void> downloadSurahAudio({
    required int surahNumber,
    required List<Ayah> ayahs,
    required bool includeUrdu,
  }) async {
    _isDownloading = true;
    _downloadError = null;
    _downloadProgress = null;
    notifyListeners();

    try {
      await _downloadManager.downloadSurahAudio(
        surahNumber: surahNumber,
        ayahs: ayahs,
        includeUrdu: includeUrdu,
        onProgress: (progress) {
          _downloadProgress = progress;
          notifyListeners();
        },
      );
    } on AudioDownloadException catch (e) {
      _downloadError = e.message;
    } finally {
      _isDownloading = false;
      notifyListeners();
      refreshDownloadedSize(); // Update size when done
    }
  }

  /// Downloads the entire Quran audio. 
  /// Pass allAyahs (6236 ayahs) obtained from QuranProvider.
  Future<void> downloadFullQuran({
    required List<Ayah> allAyahs,
    required bool includeUrdu,
  }) async {
    _isDownloading = true;
    _isDownloadPaused = false;
    _downloadError = null;
    // We intentionally do not null out _downloadProgress here so that if 
    // it's resuming, the UI doesn't momentarily flash to 0%.
    notifyListeners();

    try {
      await _downloadManager.downloadSurahAudio(
        surahNumber: -1, // Use -1 as the global token key
        ayahs: allAyahs,
        includeUrdu: includeUrdu,
        onProgress: (progress) {
          _downloadProgress = progress;
          notifyListeners();
        },
      );
    } on AudioDownloadException catch (e) {
      if (!_isDownloadPaused) {
        _downloadError = e.message;
      }
    } finally {
      _isDownloading = false;
      notifyListeners();
      refreshDownloadedSize();
    }
  }

  void cancelDownload(int surahNumber) {
    if (surahNumber == -1) {
      _isDownloadPaused = true;
    }
    _downloadManager.cancelDownload(surahNumber);
    notifyListeners();
  }

  // ---- Playback controls ----

  /// Starts playing [ayahs] (assumed already downloaded) from [startIndex].
  Future<void> play({
    required int surahNumber,
    required List<Ayah> ayahs,
    required bool includeUrdu,
    int startIndex = 0,
  }) async {
    _loadedSurahNumber = surahNumber;
    await _queueManager.playAyahs(
      ayahs: ayahs,
      includeUrdu: includeUrdu,
      startIndex: startIndex,
    );
  }

  /// Toggles Urdu translation audio on/off mid-playback for the Surah
  /// currently loaded, preserving position.
  Future<void> toggleUrduAudio(bool includeUrdu) async {
    await _queueManager.toggleUrdu(includeUrdu);
  }

  Future<void> pause() => _queueManager.pause();

  Future<void> resume() => _queueManager.resume();

  Future<void> stop() => _queueManager.stop();

  Future<void> seekToAyah(int ayahIndex) => _queueManager.seekToAyah(ayahIndex);

  bool isSurahLoaded(int surahNumber) => _loadedSurahNumber == surahNumber;

  /// Stops playback and clears playback state. Call when the user leaves
  /// the reading screen, so audio doesn't keep playing in the background
  /// unexpectedly and stale highlight state doesn't linger.
  Future<void> stopAndClear() async {
    await _queueManager.stop();
    _loadedSurahNumber = null;
    _currentlyPlayingAyahIndex = null;
    _playbackStatus = PlaybackStatus.stopped;
    notifyListeners();
  }

  @override
  void dispose() {
    _statusSubscription?.cancel();
    _ayahIndexSubscription?.cancel();
    // _queueManager.dispose() is async (releases native AudioPlayer resources).
    // dispose() must stay synchronous per Flutter's contract, so we use
    // unawaited() — this still propagates unhandled errors to the zone,
    // unlike a bare fire-and-forget call.
    unawaited(_queueManager.dispose());
    _downloadManager.dispose();
    super.dispose();
  }
}
