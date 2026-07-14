import 'package:flutter/material.dart';

import '../data/constants/quran_metadata.dart';
import '../data/models/surah.dart';



/// A beautifully designed, traditional banner displaying the Surah's name,
/// revelation type, and Ayah count. Replaces the redundant Bismillah header.
class SurahHeader extends StatelessWidget {
  final Surah surah;

  const SurahHeader({super.key, required this.surah});

  @override
  Widget build(BuildContext context) {
    final revelationType = QuranMetadata.getRevelationType(surah.surahNumber);
    final ayahCount = surah.totalAyahs;

    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: colorScheme.onSurfaceVariant,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
        border: Border.all(color: colorScheme.primary, width: 2),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background decorative patterns (simulated with opacity)
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Opacity(
                opacity: 0.05,
                child: CustomPaint(
                  painter: _OrnamentalPainter(color: colorScheme.surface),
                ),
              ),
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Arabic Surah Name
                Text(
                  surah.arabicName,
                  style: TextStyle(
                    fontFamily: 'Indopak',
                    fontSize: 36,
                    color: colorScheme.surface,
                    height: 1.2,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                
                // English Name with ornamental lines
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLine(colorScheme.primary),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        surah.englishName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.surface,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                    _buildLine(colorScheme.primary),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // Metadata (Makki/Madani • Ayahs)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _MetadataChip(label: revelationType, colorScheme: colorScheme),
                    const SizedBox(width: 8),
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _MetadataChip(label: '$ayahCount Ayahs', colorScheme: colorScheme),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLine(Color color) {
    return Container(
      width: 40,
      height: 1.5,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _MetadataChip extends StatelessWidget {
  final String label;
  final ColorScheme colorScheme;

  const _MetadataChip({required this.label, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.5), width: 1),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: colorScheme.surface,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}

class _OrnamentalPainter extends CustomPainter {
  final Color color;

  _OrnamentalPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    const double radius = 28.0;
    const double step = radius * 1.5;
    
    // Draw a rich interlaced Islamic geometric pattern (Flower of Life + Rub el Hizb)
    for (double y = -radius; y <= size.height + radius; y += step * 0.866) { 
      // 0.866 is approx sqrt(3)/2 for hexagonal staggered tiling
      int row = (y / (step * 0.866)).round();
      double offsetX = (row % 2 == 0) ? 0 : step / 2;
      
      for (double x = -radius; x <= size.width + radius; x += step) {
        final center = Offset(x + offsetX, y);
        
        // Draw overlapping circles to create the classic arabesque arcs
        canvas.drawCircle(center, radius, paint);
        
        // Draw 8-point Islamic star inside the intersections
        _drawEightPointStar(canvas, paint, center, radius * 0.55);
      }
    }
  }

  void _drawEightPointStar(Canvas canvas, Paint paint, Offset center, double radius) {
    final path = Path();
    
    // First square (diamond)
    path.moveTo(center.dx, center.dy - radius);
    path.lineTo(center.dx + radius, center.dy);
    path.lineTo(center.dx, center.dy + radius);
    path.lineTo(center.dx - radius, center.dy);
    path.close();

    // Second square (straight)
    // 0.707 is approx sin(45) and cos(45)
    final d = radius * 0.707;
    path.moveTo(center.dx - d, center.dy - d);
    path.lineTo(center.dx + d, center.dy - d);
    path.lineTo(center.dx + d, center.dy + d);
    path.lineTo(center.dx - d, center.dy + d);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
