import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/app_constants.dart';
import '../data/models/ayah.dart';

/// Reports download progress for a Surah.
///
/// [completedFiles] / [totalFiles] count individual audio files
/// (Arabic + Urdu, if Urdu is included), not Ayahs.
class DownloadProgress {
  final int completedFiles;
  final int totalFiles;

  const DownloadProgress({
    required this.completedFiles,
    required this.totalFiles,
  });

  double get fraction => totalFiles == 0 ? 0 : completedFiles / totalFiles;
}

/// Thrown when a download is cancelled or fails partway through.
class AudioDownloadException implements Exception {
  final String message;
  AudioDownloadException(this.message);

  @override
  String toString() => 'AudioDownloadException: $message';
}

/// Handles downloading Arabic + Urdu audio files for a Surah, checking
/// whether they're already downloaded, and resolving local file paths
/// for playback.
///
/// Files are stored under the app's documents directory:
///   audio_arabic/<audioFileName>.mp3
///   audio_urdu/<audioFileName>.mp3
///
/// A flat structure (not nested per-Surah) is used because audio file
/// names already encode Surah + Ayah number (e.g. "002015.mp3"), so no
/// collisions are possible and lookups stay simple.
class AudioDownloadManager {
  final Dio _dio;

  /// Tracks in-flight cancel tokens per Surah so a download can be
  /// cancelled cleanly (e.g. user navigates away mid-download) without
  /// leaving orphaned requests running in the background.
  final Map<int, CancelToken> _activeCancelTokens = {};

  AudioDownloadManager({Dio? dio}) : _dio = dio ?? Dio();

  Future<Directory> _arabicAudioDir() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dir = Directory(
      p.join(docsDir.path, AppConstants.arabicAudioFolderName),
    );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> _urduAudioDir() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dir = Directory(
      p.join(docsDir.path, AppConstants.urduAudioFolderName),
    );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Returns the local file path for an Ayah's Arabic audio,
  /// regardless of whether it has been downloaded yet.
  Future<String> arabicAudioLocalPath(Ayah ayah) async {
    final dir = await _arabicAudioDir();
    return p.join(dir.path, ayah.arabicAudioFileName);
  }

  /// Returns the local file path for an Ayah's Urdu translation audio,
  /// regardless of whether it has been downloaded yet.
  Future<String> urduAudioLocalPath(Ayah ayah) async {
    final dir = await _urduAudioDir();
    return p.join(dir.path, ayah.urduAudioFileName);
  }

  /// Checks whether every Ayah in [ayahs] has its Arabic audio
  /// downloaded locally already.
  Future<bool> isArabicAudioDownloaded(List<Ayah> ayahs) async {
    final dir = await _arabicAudioDir();
    for (final ayah in ayahs) {
      final file = File(p.join(dir.path, ayah.arabicAudioFileName));
      if (!await file.exists()) return false;
    }
    return true;
  }

  /// Checks whether every Ayah in [ayahs] has its Urdu audio
  /// downloaded locally already.
  Future<bool> isUrduAudioDownloaded(List<Ayah> ayahs) async {
    final dir = await _urduAudioDir();
    for (final ayah in ayahs) {
      final file = File(p.join(dir.path, ayah.urduAudioFileName));
      if (!await file.exists()) return false;
    }
    return true;
  }

  /// Downloads Arabic audio (and Urdu audio, if [includeUrdu] is true)
  /// for every Ayah in [ayahs] that isn't already downloaded.
  ///
  /// [surahNumber] is used only as a key to track/cancel this download.
  /// [onProgress] is called after each individual file completes.
  ///
  /// Files already present locally are skipped (not re-downloaded),
  /// so calling this again after a partial/interrupted download safely
  /// resumes rather than restarting from scratch.
  Future<void> downloadSurahAudio({
    required int surahNumber,
    required List<Ayah> ayahs,
    required bool includeUrdu,
    void Function(DownloadProgress progress)? onProgress,
  }) async {
    final cancelToken = CancelToken();
    _activeCancelTokens[surahNumber] = cancelToken;

    try {
      final arabicDir = await _arabicAudioDir();
      final urduDir = await _urduAudioDir();

      // Build the full list of (url, localPath) pairs to download.
      final downloadJobs = <({String url, String localPath})>[];
      int alreadyDownloaded = 0;

      for (final ayah in ayahs) {
        final arabicLocalPath = p.join(
          arabicDir.path,
          ayah.arabicAudioFileName,
        );
        if (!await File(arabicLocalPath).exists()) {
          downloadJobs.add((
            url:
                '${AppConstants.arabicAudioBaseUrl}/${ayah.arabicAudioFileName}',
            localPath: arabicLocalPath,
          ));
        } else {
          alreadyDownloaded++;
        }

        if (includeUrdu) {
          final urduLocalPath = p.join(urduDir.path, ayah.urduAudioFileName);
          if (!await File(urduLocalPath).exists()) {
            downloadJobs.add((
              url: '${AppConstants.urduAudioBaseUrl}/${ayah.urduAudioFileName}',
              localPath: urduLocalPath,
            ));
          } else {
            alreadyDownloaded++;
          }
        }
      }

      final totalFiles = downloadJobs.length + alreadyDownloaded;
      var completedFiles = alreadyDownloaded;

      onProgress?.call(
        DownloadProgress(completedFiles: completedFiles, totalFiles: totalFiles),
      );

      // Download sequentially rather than all-at-once: this keeps memory
      // and connection usage predictable on older/low-end phones, and
      // makes progress reporting straightforward and accurate.
      for (final job in downloadJobs) {
        if (cancelToken.isCancelled) {
          throw AudioDownloadException('Download cancelled.');
        }

        // Download to a temporary ".part" file first, then rename.
        // This avoids ever leaving a corrupt/partial file at the final
        // path if the download is interrupted mid-write.
        final tempPath = '${job.localPath}.part';
        try {
          await _dio.download(
            job.url,
            tempPath,
            cancelToken: cancelToken,
          );
          final tempFile = File(tempPath);
          if (await tempFile.exists()) {
            await tempFile.rename(job.localPath);
          }
        } on DioException catch (e) {
          // Clean up any partial temp file before propagating the error.
          final tempFile = File(tempPath);
          if (await tempFile.exists()) {
            await tempFile.delete();
          }
          if (CancelToken.isCancel(e)) {
            throw AudioDownloadException('Download cancelled.');
          }
          throw AudioDownloadException(
            'Failed to download audio: ${e.message}',
          );
        }

        completedFiles++;
        onProgress?.call(
          DownloadProgress(
            completedFiles: completedFiles,
            totalFiles: totalFiles,
          ),
        );
      }
    } finally {
      _activeCancelTokens.remove(surahNumber);
    }
  }

  /// Cancels an in-progress download for the given Surah, if any.
  /// Pass -1 to cancel the global full download.
  void cancelDownload(int surahNumber) {
    final token = _activeCancelTokens[surahNumber];
    if (token != null && !token.isCancelled) {
      token.cancel();
    }
  }

  /// Calculates the total size of downloaded audio in Megabytes.
  Future<double> getDownloadedSizeMb() async {
    final arabicDir = await _arabicAudioDir();
    final urduDir = await _urduAudioDir();
    
    int totalBytes = 0;
    
    if (await arabicDir.exists()) {
      await for (final file in arabicDir.list(recursive: false)) {
        if (file is File) totalBytes += await file.length();
      }
    }
    
    if (await urduDir.exists()) {
      await for (final file in urduDir.list(recursive: false)) {
        if (file is File) totalBytes += await file.length();
      }
    }
    
    return totalBytes / (1024 * 1024);
  }

  /// Deletes all downloaded audio folders.
  Future<void> clearAllAudioData() async {
    final arabicDir = await _arabicAudioDir();
    final urduDir = await _urduAudioDir();
    
    if (await arabicDir.exists()) {
      await arabicDir.delete(recursive: true);
    }
    if (await urduDir.exists()) {
      await urduDir.delete(recursive: true);
    }
  }

  /// Releases the underlying HTTP client's resources.
  /// Call this when the manager itself is no longer needed
  /// (typically once, when the app's root widget tree is disposed).
  void dispose() {
    for (final token in _activeCancelTokens.values) {
      if (!token.isCancelled) token.cancel();
    }
    _activeCancelTokens.clear();
    _dio.close();
  }
}
