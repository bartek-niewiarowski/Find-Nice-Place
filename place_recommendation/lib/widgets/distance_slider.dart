import 'package:flutter/material.dart';

class DistanceSlider extends StatelessWidget {
  final double radius;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  const DistanceSlider({
    super.key,
    required this.radius,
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
            'Maksymalna odległość: ${radius.toInt()} m',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
          Slider(
            value: radius,
            min: 100,
            max: 2000,
            divisions: 49,
            label: '${radius.toInt()} m',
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
