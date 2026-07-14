import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../data/models/ayah.dart';
import '../providers/quran_provider.dart';
import '../providers/settings_provider.dart';



/// Displays a single Ayah: its Arabic text, and (if [showUrdu] is true)
/// its Urdu translation directly beneath it.
///
/// When [isHighlighted] is true (this Ayah is the one currently playing),
/// the tile gets a soft green background highlight.
class AyahTile extends StatelessWidget {
  final Ayah ayah;
  final bool showUrdu;
  final bool isHighlighted;
  final double fontSize;
  final bool showRuku;
  final String? hizbQuarterLabel;
  final bool isLast;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const AyahTile({
    super.key,
    required this.ayah,
    required this.showUrdu,
    required this.isHighlighted,
    required this.fontSize,
    this.showRuku = false,
    this.hizbQuarterLabel,
    this.isLast = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isBold = context.watch<SettingsProvider>().isBoldText;
    final colorScheme = Theme.of(context).colorScheme;

    // Bug 9 fix: previously, AnimatedContainer used a solid `color` property
    // which painted directly over InkWell's ink layer, making tap ripples
    // invisible. The fix: use `Material` with a transparent type as the
    // InkWell's parent (so ink renders on top), and apply the highlight color
    // via `AnimatedContainer` underneath the Material as a background only.
    //
    // The top+bottom border lines frame each verse above and below with
    // equal spacing, like ruled paper in a traditional Quran.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: isHighlighted ? colorScheme.surfaceContainerHighest : colorScheme.surface,
        border: isLast ? null : Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant,
            width: 1.5,
          ),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          splashColor: colorScheme.primary.withValues(alpha: 0.2),
          highlightColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          child: Padding(
            // Equalize visual spacing — the Indopak font has large top spacing (ascent)
            // and very short descenders. Asymmetrical padding visually centers the
            // text between the top and bottom borders.
            padding: const EdgeInsets.only(left: 14, right: 14, top: 4, bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showRuku || hizbQuarterLabel != null)
                  Align(
                    alignment: Alignment.center,
                    child: _AyahMarkerBanner(
                      showRuku: showRuku,
                      hizbQuarterLabel: hizbQuarterLabel,
                      ayah: ayah,
                    ),
                  ),
                // ── Arabic text row with inline badge ─────────────────────
                // Badge sits on the LEFT (= logical END of RTL Arabic text).
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Verse number badge and Bookmark — left side for RTL end-of-verse
                    Padding(
                      padding: EdgeInsets.only(top: fontSize * 0.6), // Visual alignment with first line
                      child: Column(
                        children: [
                          _AyahNumberBadge(number: ayah.ayahNumberInSurah),
                          const SizedBox(height: 12),
                          _BookmarkButton(ayah: ayah),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Arabic text fills remaining width
                    Expanded(
                      child: Text(
                        ayah.arabicText,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.justify,
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontFamily: 'Indopak',
                          fontSize: fontSize,
                          fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                          color: colorScheme.onSurface,
                          height: 2.2,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                ),
                // ── Urdu translation ──────────────────────────────────────
                if (showUrdu) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border(
                        right: BorderSide(
                          color: colorScheme.primary.withValues(alpha: 0.5),
                          width: 3,
                        ),
                      ),
                    ),
                    child: Text(
                      ayah.urduText,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: fontSize * 0.75,
                        fontWeight: FontWeight.w400,
                        color: colorScheme.onSurfaceVariant,
                        height: 1.8,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Decorative ayah-number badge ──────────────────────────────────────────────

class _AyahNumberBadge extends StatelessWidget {
  final int number;
  const _AyahNumberBadge({required this.number});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colorScheme.secondary,
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.6), width: 0.8),
      ),
      alignment: Alignment.center,
      child: Text(
        '$number',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: colorScheme.onSecondary,
        ),
      ),
    );
  }
}

class _AyahMarkerBanner extends StatelessWidget {
  final bool showRuku;
  final String? hizbQuarterLabel;
  final Ayah ayah;

  const _AyahMarkerBanner({
    required this.showRuku,
    required this.hizbQuarterLabel,
    required this.ayah,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (showRuku)
            Row(
              children: [
                Icon(Icons.format_quote_rounded, size: 14, color: colorScheme.primary),
                const SizedBox(width: 4),
                Text(
                  'Ruku ${ayah.rukuNumber}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
          if (showRuku && hizbQuarterLabel != null)
            const SizedBox(width: 16),
          if (hizbQuarterLabel != null)
            Row(
              children: [
                Text(
                  hizbQuarterLabel!,
                  style: TextStyle(
                    fontFamily: 'Indopak',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.bookmark_border_rounded, size: 14, color: colorScheme.primary),
              ],
            )
          else
            const SizedBox.shrink(),
        ],
      ),
    );
  }
}

class _BookmarkButton extends StatelessWidget {
  final Ayah ayah;
  const _BookmarkButton({required this.ayah});

  @override
  Widget build(BuildContext context) {
    final isBookmarked = context.select<QuranProvider, bool>(
      (p) => p.bookmarkedAyahs.contains(ayah.globalAyahNumber),
    );
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: () {
        context.read<QuranProvider>().toggleBookmark(ayah.globalAyahNumber);
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isBookmarked ? 'Bookmark removed' : 'Bookmark added'),
            duration: const Duration(seconds: 1),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      child: Icon(
        isBookmarked ? Icons.bookmark : Icons.bookmark_border,
        size: 20,
        color: isBookmarked ? colorScheme.primary : colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
      ),
    );
  }
}
