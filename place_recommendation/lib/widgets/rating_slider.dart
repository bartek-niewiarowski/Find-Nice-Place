import 'package:flutter/material.dart';

class RatingSlider extends StatelessWidget {
  final double minRating;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  const RatingSlider({
    super.key,
    required this.minRating,
    required this.onChanged,
    this.onChangeEnd,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Minimalna ocena: ${minRating.toStringAsFixed(1)} ★',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
          Slider(
            value: minRating,
            min: 0,
            max: 5,
            divisions: 10,
            label: minRating.toStringAsFixed(1),
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
            activeColor: theme.colorScheme.primary,
            inactiveColor: theme.colorScheme.primary.withOpacity(0.2),
          ),
        ],
      ),
    );
  }
}
