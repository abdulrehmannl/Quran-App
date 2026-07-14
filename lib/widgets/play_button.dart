import 'package:flutter/material.dart';

import '../audio/audio_queue_manager.dart';

/// A single large, clearly-labeled Play/Pause button.
///
/// Uses short plain English text ("Play" / "Pause") per the app's rule
/// of avoiding icon-only or technical-sounding controls, so it reads
/// clearly for elderly, less tech-familiar users.
class PlayButton extends StatelessWidget {
  final PlaybackStatus status;
  final VoidCallback onPlay;
  final VoidCallback onPause;

  const PlayButton({
    super.key,
    required this.status,
    required this.onPlay,
    required this.onPause,
  });

  @override
  Widget build(BuildContext context) {
    final isPlaying = status == PlaybackStatus.playing;
    final isLoading = status == PlaybackStatus.loading;

    return FilledButton.icon(
      onPressed: isLoading ? null : (isPlaying ? onPause : onPlay),
      icon: isLoading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFFD8F3DC),
              ),
            )
          : Icon(isPlaying ? Icons.pause : Icons.play_arrow),
      label: Text(
        isLoading ? 'Loading' : (isPlaying ? 'Pause' : 'Play'),
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF2D6A4F),
        foregroundColor: const Color(0xFFD8F3DC),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
    );
  }
}
