import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/quran_provider.dart';

class FavoriteSurahButton extends StatelessWidget {
  final int surahNumber;
  const FavoriteSurahButton({super.key, required this.surahNumber});

  @override
  Widget build(BuildContext context) {
    final isFavorite = context.select<QuranProvider, bool>(
      (p) => p.favoriteSurahs.contains(surahNumber),
    );
    final colorScheme = Theme.of(context).colorScheme;

    return IconButton(
      icon: Icon(
        isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
        color: isFavorite ? Colors.amber.shade600 : colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
      ),
      onPressed: () {
        context.read<QuranProvider>().toggleFavoriteSurah(surahNumber);
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isFavorite ? 'Removed from favorites' : 'Added to favorites'),
            duration: const Duration(seconds: 1),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
    );
  }
}
