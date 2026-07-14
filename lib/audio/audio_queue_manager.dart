import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '../data/models/ayah.dart';
import 'audio_download_manager.dart';

/// Playback state exposed to the UI.
enum PlaybackStatus { stopped, playing, paused, loading }

/// Builds and controls a sequential playback queue for a Surah's Ayahs.
///
/// Each Ayah becomes either:
///   - 1 playlist item (Arabic only), if Urdu translation is OFF, or
///   - 2 playlist items (Arabic, then Urdu), if Urdu translation is ON.
///
/// This class tracks that mapping so callers can be told "Ayah index N is
/// currently playing" regardless of whether Urdu is included, which is
/// exactly what the reading screen needs to highlight the correct verse.
///
/// All audio files played here MUST already be downloaded locally —
/// this class does not perform any network access itself; that is the
/// responsibility of [AudioDownloadManager]. Keeping these concerns
/// separate keeps this class simple and focused purely on playback.
class AudioQueueManager {
  final AudioPlayer _player = AudioPlayer();
  final AudioDownloadManager _downloadManager;

  List<Ayah> _currentAyahs = [];
  bool _urduIncluded = false;

  AudioQueueManager({AudioDownloadManager? downloadManager})
      : _downloadManager = downloadManager ?? AudioDownloadManager() {
    _player.setLoopMode(LoopMode.off);
  }

  /// Emits the current playback status.
  Stream<PlaybackStatus> get statusStream => _player.playerStateStream.map(
        (state) {
          if (state.processingState == ProcessingState.loading ||
              state.processingState == ProcessingState.buffering) {
            return PlaybackStatus.loading;
          }
          if (state.playing) return PlaybackStatus.playing;
          if (state.processingState == ProcessingState.completed) {
            return PlaybackStatus.stopped;
          }
          return PlaybackStatus.paused;
        },
      );

  /// Emits once (with no value) when the playlist reaches its natural end —
  /// i.e. all Ayahs have finished playing without the user stopping or seeking.
  /// The reading screen listens to this to show the "Repeat / Next / Previous"
  /// completion sheet.
  Stream<void> get completionStream => _player.playerStateStream
      .where(
        (s) =>
            s.processingState == ProcessingState.completed && !s.playing,
      )
      .cast<void>();

  /// Emits the Ayah index (within the currently loaded list) that is
  /// playing right now, or null if nothing is loaded/playing.
  ///
  /// The reading screen listens to this to highlight the correct verse
  /// and auto-scroll to it.
  Stream<int?> get ayahIndexStream => _player.currentIndexStream.map(
        (playlistIndex) {
          if (playlistIndex == null) return null;
          if (_currentAyahs.isEmpty) return null;
          final ayahIndex = _playlistIndexToAyahIndex(playlistIndex);
          if (ayahIndex < 0 || ayahIndex >= _currentAyahs.length) return null;
          return ayahIndex;
        },
      );

  /// Loads and starts playing [ayahs] starting at [startIndex] (default 0),
  /// including Urdu translation audio interleaved after each Ayah's Arabic
  /// audio if [includeUrdu] is true.
  ///
  /// Rebuilds the playlist from scratch — this is intentionally simple
  /// rather than trying to splice a running playlist, since Quran Ayah
  /// lists are short enough (max 286 Ayahs for the longest Surah) that
  /// rebuilding is fast and avoids subtle state bugs.
  Future<void> playAyahs({
    required List<Ayah> ayahs,
    required bool includeUrdu,
    int startIndex = 0,
  }) async {
    _currentAyahs = ayahs;
    _urduIncluded = includeUrdu;

    final children = <AudioSource>[];
    for (final ayah in ayahs) {
      final arabicPath = await _downloadManager.arabicAudioLocalPath(ayah);
      children.add(AudioSource.uri(Uri.file(arabicPath)));

      if (includeUrdu) {
        final urduPath = await _downloadManager.urduAudioLocalPath(ayah);
        children.add(AudioSource.uri(Uri.file(urduPath)));
      }
    }

    final playlist = ConcatenatingAudioSource(children: children);
    final startPlaylistIndex = _ayahIndexToPlaylistIndex(startIndex);

    await _player.setAudioSource(playlist, initialIndex: startPlaylistIndex);
    _player.play(); // Do not await so it doesn't block toggleUrdu
  }

  /// Switches Urdu translation on/off for the Surah currently loaded,
  /// preserving the current playback position (resumes from the same
  /// Ayah that was playing before the switch).
  Future<void> toggleUrdu(bool includeUrdu) async {
    if (_currentAyahs.isEmpty) return;
    if (includeUrdu == _urduIncluded) return;

    final wasPlaying = _player.playing;
    final currentAyah = currentAyahIndexOrZero();

    await playAyahs(
      ayahs: _currentAyahs,
      includeUrdu: includeUrdu,
      startIndex: currentAyah,
    );

    if (!wasPlaying) {
      await _player.pause();
    }
  }

  /// Best-effort synchronous read of the currently playing Ayah index.
  /// Returns 0 if nothing is playing yet (safe default for resuming).
  int currentAyahIndexOrZero() {
    final playlistIndex = _player.currentIndex;
    if (playlistIndex == null) return 0;
    final ayahIndex = _playlistIndexToAyahIndex(playlistIndex);
    if (ayahIndex < 0 || ayahIndex >= _currentAyahs.length) return 0;
    return ayahIndex;
  }

  /// Converts an Ayah index (position within [_currentAyahs]) into the
  /// corresponding index within the flattened playlist.
  int _ayahIndexToPlaylistIndex(int ayahIndex) {
    return _urduIncluded ? ayahIndex * 2 : ayahIndex;
  }

  /// Converts a raw playlist item index back into the Ayah index it
  /// belongs to. Used by [ayahIndexStream].
  int _playlistIndexToAyahIndex(int playlistIndex) {
    return _urduIncluded ? playlistIndex ~/ 2 : playlistIndex;
  }

  Future<void> pause() => _player.pause();

  Future<void> resume() => _player.play();

  Future<void> stop() => _player.stop();

  /// Seeks playback to the start of the given Ayah index (e.g. when the
  /// user taps a specific verse to jump to it).
  Future<void> seekToAyah(int ayahIndex) async {
    final playlistIndex = _ayahIndexToPlaylistIndex(ayahIndex);
    await _player.seek(Duration.zero, index: playlistIndex);
  }

  bool get isPlaying => _player.playing;

  /// Releases all resources held by the underlying player.
  ///
  /// MUST be called when the owning provider/screen is disposed, or the
  /// native audio session and platform resources will leak.
  Future<void> dispose() async {
    await _player.dispose();
  }
}
