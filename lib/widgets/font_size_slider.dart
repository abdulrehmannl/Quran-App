import 'package:flutter/material.dart';

/// A simple slider for adjusting reading text size, as an easier
/// alternative to pinch-zoom for users who find pinch gestures difficult.
class FontSizeSlider extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  const FontSizeSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.text_decrease, size: 20),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        const Icon(Icons.text_increase, size: 22),
      ],
    );
  }
}
