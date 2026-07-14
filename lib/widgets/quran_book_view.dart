import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../data/models/ayah.dart';
import '../providers/quran_provider.dart';
import '../providers/settings_provider.dart';
import 'surah_header.dart';



/// Displays all [ayahs] as one continuous RTL flowing Arabic text,
/// resembling a physical Quran page.
///
/// Each verse is inline, followed by a small circular verse-number badge.
/// The currently playing verse (identified by [highlightedIndex]) is
/// highlighted perfectly with a solid background via CustomPainter.
class QuranBookView extends StatefulWidget {
  final List<Ayah> ayahs;
  final int? highlightedIndex;
  final double fontSize;
  final ScrollController? scrollController;
  final int surahNumber;
  final ValueChanged<int>? onAyahTapped;
  final ValueChanged<int>? onAyahLongPressed;

  const QuranBookView({
    super.key,
    required this.ayahs,
    required this.fontSize,
    required this.surahNumber,
    this.highlightedIndex,
    this.scrollController,
    this.onAyahTapped,
    this.onAyahLongPressed,
  });

  @override
  State<QuranBookView> createState() => _QuranBookViewState();
}

class _QuranBookViewState extends State<QuranBookView> {
  final GlobalKey _textKey = GlobalKey();

  // We keep track of the start and end character offsets for each Ayah
  // so we can accurately resolve taps and long-presses based on where
  // the user physically touched the paragraph.
  final List<Map<String, int>> _ayahOffsets = [];

  // ── Span cache ──────────────────────────────────────────────────────────
  // The span list is expensive to build (loops all ayahs). We cache it and
  // only rebuild when something relevant actually changes.
  List<InlineSpan>? _cachedSpans;
  int? _cachedHighlightedIndex;
  double? _cachedFontSize;
  bool? _cachedIsBold;
  int _cachedAyahCount = 0;

  // Cached highlight offsets derived from spans (so painter doesn't need to
  // recompute them from scratch on each paint call).
  int? _highlightStart;
  int? _highlightEnd;

  List<InlineSpan> _buildSpans(
      ColorScheme colorScheme, bool isBold, int? highlighted) {
    _ayahOffsets.clear();
    _highlightStart = null;
    _highlightEnd = null;

    final spans = <InlineSpan>[];
    int currentOffset = 0;

    for (int i = 0; i < widget.ayahs.length; i++) {
      final ayah = widget.ayahs[i];
      final isHighlighted = i == highlighted;

      bool showRuku = false;
      String? hizbLabel;

      if (i > 0) {
        final prevAyah = widget.ayahs[i - 1];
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

      if (showRuku || hizbLabel != null) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: _BookMarker(
                showRuku: showRuku,
                rukuNumber: ayah.rukuNumber,
                hizbLabel: hizbLabel,
                colorScheme: colorScheme,
              ),
            ),
          ),
        );
        currentOffset += 1;
      }

      final text = '${ayah.arabicText.trim()} ';

      if (isHighlighted) {
        _highlightStart = currentOffset;
      }

      final startOffset = currentOffset;

      // Verse text
      spans.add(
        TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'Indopak',
            fontSize: widget.fontSize,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: colorScheme.onSurface,
            height: 2.2,
          ),
        ),
      );
      currentOffset += text.length;

      // Inline verse-number badge
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: isHighlighted ? colorScheme.primary : colorScheme.secondary,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isHighlighted
                      ? colorScheme.onSecondary.withValues(alpha: 0.5)
                      : colorScheme.primary.withValues(alpha: 0.5),
                  width: 0.8,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                '${ayah.ayahNumberInSurah}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSecondary,
                ),
              ),
            ),
          ),
        ),
      );
      // WidgetSpan takes up exactly 1 placeholder character in the text offset
      currentOffset += 1;

      if (isHighlighted) {
        _highlightEnd = currentOffset;
      }

      // Add a space AFTER the badge so it doesn't glue to the next verse's text
      spans.add(
        TextSpan(
          text: ' ',
          style: TextStyle(
            fontSize: widget.fontSize,
            height: 2.2,
          ),
        ),
      );
      currentOffset += 1;

      _ayahOffsets.add({'start': startOffset, 'end': currentOffset});
    }

    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final isBold = context.watch<SettingsProvider>().isBoldText;
    final colorScheme = Theme.of(context).colorScheme;

    // Rebuild spans only when something that actually affects them changes.
    // This avoids iterating all ayahs on every audio tick / scroll event.
    final highlightChanged = _cachedHighlightedIndex != widget.highlightedIndex;
    final fontChanged = _cachedFontSize != widget.fontSize;
    final boldChanged = _cachedIsBold != isBold;
    final ayahsChanged = _cachedAyahCount != widget.ayahs.length;

    if (_cachedSpans == null || highlightChanged || fontChanged || boldChanged || ayahsChanged) {
      _cachedSpans = _buildSpans(colorScheme, isBold, widget.highlightedIndex);
      _cachedHighlightedIndex = widget.highlightedIndex;
      _cachedFontSize = widget.fontSize;
      _cachedIsBold = isBold;
      _cachedAyahCount = widget.ayahs.length;
    }

    return Container(
      color: colorScheme.surface,
      margin: const EdgeInsets.all(12),
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border.all(color: colorScheme.primary, width: 2),
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: colorScheme.primary.withValues(alpha: 0.2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Container(
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.35), width: 1),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Scrollbar(
            controller: widget.scrollController,
            child: SingleChildScrollView(
              controller: widget.scrollController,
              // No horizontal padding here — lines must touch left & right edges.
              // Vertical padding only for breathing room at top/bottom of scroll.
              padding: const EdgeInsets.symmetric(vertical: 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (context.read<QuranProvider>().selectedSurah != null)
                    SurahHeader(surah: context.read<QuranProvider>().selectedSurah!),
                  // RepaintBoundary isolates the heavy text painting from the
                  // rest of the widget tree. Scrolling and audio events that
                  // don't change the highlight won't trigger a repaint here.
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _BookPainter(
                        textKey: _textKey,
                        fallbackLineHeight: widget.fontSize * 2.2,
                        lineColor: colorScheme.outlineVariant,
                        highlightColor: colorScheme.surfaceContainerHighest,
                        highlightStart: _highlightStart,
                        highlightEnd: _highlightEnd,
                      ),
                      // Wrap only the text in horizontal padding so the painter
                      // draws lines from x=0 to x=size.width (full container width)
                      // while text stays neatly inset from the edges.
                      child: Padding(
                        // Add bottom padding so the shifted background grid isn't clipped
                        padding: EdgeInsets.only(left: 14, right: 14, bottom: widget.fontSize * 0.4),
                        child: GestureDetector(
                          onTapUp: (details) => _handleGesture(details.localPosition, false),
                          onLongPressStart: (details) => _handleGesture(details.localPosition, true),
                          child: RichText(
                            key: _textKey,
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.justify,
                            textScaler: TextScaler.noScaling,
                            strutStyle: StrutStyle(
                              fontFamily: 'Indopak',
                              fontSize: widget.fontSize,
                              height: 2.2,
                              forceStrutHeight: true,
                            ),
                            text: TextSpan(children: _cachedSpans),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _handleGesture(Offset localPosition, bool isLongPress) {
    final RenderParagraph? renderObj = _textKey.currentContext?.findRenderObject() as RenderParagraph?;
    if (renderObj == null) return;

    // Get the exact string offset where the user physically tapped
    final position = renderObj.getPositionForOffset(localPosition);

    // Find which Ayah this string offset belongs to
    for (int i = 0; i < _ayahOffsets.length; i++) {
      final start = _ayahOffsets[i]['start']!;
      final end = _ayahOffsets[i]['end']!;

      if (position.offset >= start && position.offset < end) {
        if (isLongPress) {
          widget.onAyahLongPressed?.call(i);
        } else {
          widget.onAyahTapped?.call(i);
        }
        return;
      }
    }
  }
}

class _BookPainter extends CustomPainter {
  final GlobalKey textKey;
  final double fallbackLineHeight;
  final Color lineColor;
  final Color highlightColor;
  final int? highlightStart;
  final int? highlightEnd;

  // ── Per-instance layout cache ────────────────────────────────────────────
  // These are mutated inside paint() and survive across paint calls because
  // CustomPainter instances are reused by Flutter when shouldRepaint() returns
  // false. When the layout changes (new text, font size change) shouldRepaint
  // returns true and a new instance is created — so the cache is naturally
  // invalidated. When only the highlight changes, shouldRepaint also returns
  // true (new instance) but we still cache the line grid because it is the
  // same text layout.
  //
  // To correctly detect "same instance, layout changed" we compare against
  // the RenderParagraph's layout revision which increments on every relayout.
  int? _cachedLayoutRevision;
  List<double> _cachedLineTops = [];
  List<double> _cachedLineBottoms = [];
  double _cachedYOffset = 0;

  _BookPainter({
    required this.textKey,
    required this.fallbackLineHeight,
    required this.lineColor,
    required this.highlightColor,
    this.highlightStart,
    this.highlightEnd,
  });

  // Returns a revision number that increments every time the RenderParagraph
  // re-lays out its text. We use this to know when to recompute line positions.
  int _getLayoutRevision(RenderParagraph rp) {
    // RenderParagraph exposes no public revision field, but its text's
    // hashCode changes when content changes, and the object itself changes
    // pointer when the widget is rebuilt with different text.
    return identityHashCode(rp) ^ rp.text.hashCode;
  }

  void _rebuildLineCache(RenderParagraph renderObj) {
    final int textLength = renderObj.text.toPlainText().length;
    if (textLength == 0) {
      _cachedLineTops = [];
      _cachedLineBottoms = [];
      return;
    }

    final List<TextBox> allBoxes = renderObj.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: textLength),
    );

    if (allBoxes.isEmpty) {
      _cachedLineTops = [];
      _cachedLineBottoms = [];
      return;
    }

    final List<double> lineTops = [];
    final List<double> lineBottoms = [];
    double currentLineTop = -1;
    double currentLineBottom = -1;

    for (final box in allBoxes) {
      // If the top differs by more than half the font height, it's a new line
      if (currentLineTop == -1 || (box.top - currentLineTop).abs() > fallbackLineHeight * 0.5) {
        if (currentLineTop != -1) {
          lineTops.add(currentLineTop);
          lineBottoms.add(currentLineBottom);
        }
        currentLineTop = box.top;
        currentLineBottom = box.bottom;
      } else {
        if (box.bottom > currentLineBottom) currentLineBottom = box.bottom;
        if (box.top < currentLineTop) currentLineTop = box.top;
      }
    }
    if (currentLineTop != -1) {
      lineTops.add(currentLineTop);
      lineBottoms.add(currentLineBottom);
    }

    _cachedLineTops = lineTops;
    _cachedLineBottoms = lineBottoms;

    if (lineBottoms.isNotEmpty && lineTops.isNotEmpty) {
      final double actualLineHeight = lineBottoms.first - lineTops.first;
      _cachedYOffset = actualLineHeight * 0.15;
    } else {
      _cachedYOffset = 0;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (textKey.currentContext == null) return;
    final renderObj = textKey.currentContext!.findRenderObject();
    if (renderObj is! RenderParagraph) return;

    // ── 1. Rebuild line grid only when layout actually changed ─────────────
    final revision = _getLayoutRevision(renderObj);
    if (revision != _cachedLayoutRevision) {
      _rebuildLineCache(renderObj);
      _cachedLayoutRevision = revision;
    }

    final lineTops = _cachedLineTops;
    final lineBottoms = _cachedLineBottoms;
    final yOffset = _cachedYOffset;

    if (lineBottoms.isEmpty) return;

    // ── 2. Draw ruled lines ────────────────────────────────────────────────
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.square;

    // We skip drawing the first line (top of the first row)
    // and the last line (bottom of the last row) for a cleaner UI.
    for (int i = 0; i < lineBottoms.length - 1; i++) {
      final bottom = lineBottoms[i];
      canvas.drawLine(Offset(0, bottom + yOffset), Offset(size.width, bottom + yOffset), linePaint);
    }

    // ── 3. Draw highlight boxes ────────────────────────────────────────────
    if (highlightStart != null && highlightEnd != null) {
      final boxes = renderObj.getBoxesForSelection(
        TextSelection(baseOffset: highlightStart!, extentOffset: highlightEnd!),
      );

      final paint = Paint()
        ..color = highlightColor
        ..style = PaintingStyle.fill;

      final Map<int, Rect> highlightRects = {};

      for (final box in boxes) {
        // Find which physical line this box belongs to
        int lineIndex = 0;
        double minDiff = double.infinity;
        for (int i = 0; i < lineTops.length; i++) {
          final diff = (box.top - lineTops[i]).abs();
          if (diff < minDiff) {
            minDiff = diff;
            lineIndex = i;
          }
        }

        double top;
        if (lineIndex == 0) {
          // For the first line, extend upwards slightly to look balanced
          top = lineTops[lineIndex] + yOffset - (lineBottoms[lineIndex] - lineTops[lineIndex]) * 0.15;
        } else {
          // Perfectly touch the divider of the previous line
          top = lineBottoms[lineIndex - 1] + yOffset;
        }
        final bottom = lineBottoms[lineIndex] + yOffset;

        // The RichText is wrapped in Padding(left: 14, right: 14) inside the CustomPaint.
        // Therefore, the text coordinates must be shifted by 14 to match the canvas.
        const double xOffset = 14.0;
        final currentRect = Rect.fromLTRB(box.left + xOffset, top, box.right + xOffset, bottom);

        if (highlightRects.containsKey(lineIndex)) {
          final existing = highlightRects[lineIndex]!;
          highlightRects[lineIndex] = Rect.fromLTRB(
            math.min(existing.left, currentRect.left),
            top,
            math.max(existing.right, currentRect.right),
            bottom,
          );
        } else {
          highlightRects[lineIndex] = currentRect;
        }
      }

      // Draw the beautifully unified rectangles!
      for (final rect in highlightRects.values) {
        // Expand horizontally by a few pixels for a softer, premium edge padding
        double drawLeft = rect.left - 4;
        double drawRight = rect.right + 4;

        // If the highlight touches the padded text margins (14px),
        // snap it all the way to the physical container boundaries!
        if (drawLeft <= 18) drawLeft = 0;
        if (drawRight >= size.width - 18) drawRight = size.width;

        final expandedRect = Rect.fromLTRB(drawLeft, rect.top, drawRight, rect.bottom);
        canvas.drawRRect(
          // Only use rounded corners if it's not touching the edge
          RRect.fromRectAndRadius(expandedRect, const Radius.circular(4)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BookPainter oldDelegate) {
    return oldDelegate.highlightStart != highlightStart ||
           oldDelegate.highlightEnd != highlightEnd ||
           oldDelegate.fallbackLineHeight != fallbackLineHeight ||
           oldDelegate.lineColor != lineColor ||
           oldDelegate.highlightColor != highlightColor;
  }
}

class _BookMarker extends StatelessWidget {
  final bool showRuku;
  final int rukuNumber;
  final String? hizbLabel;
  final ColorScheme colorScheme;

  const _BookMarker({
    required this.showRuku,
    required this.rukuNumber,
    this.hizbLabel,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showRuku)
            Text(
              'ع', // Traditional Ain marker for Ruku
              style: TextStyle(
                fontFamily: 'Indopak',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
                height: 1.5,
              ),
            ),
          if (showRuku && hizbLabel != null)
            const SizedBox(width: 4),
          if (hizbLabel != null)
            Text(
              hizbLabel!,
              style: TextStyle(
                fontFamily: 'Indopak',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
                height: 1.5,
              ),
            ),
        ],
      ),
    );
  }
}
