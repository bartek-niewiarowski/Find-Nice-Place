import 'package:flutter/material.dart';

class RatingTrendIndicator extends StatelessWidget {
  final double trendValue;

  const RatingTrendIndicator({
    super.key,
    required this.trendValue, //
  });

  @override
  Widget build(BuildContext context) {
    if (trendValue == -1) {
      return const Text(
        "Brak danych o trendzie ocen",
        style: TextStyle(color: Colors.grey),
      );
    }

    final isUp = trendValue > 0.05;
    final isDown = trendValue < -0.05;

    IconData icon;
    Color color;
    String text;

    if (isUp) {
      icon = Icons.arrow_upward;
      color = Colors.green;
      text = "Opinie ostatnio rosną o ${trendValue.toStringAsFixed(2)} ★";
    } else if (isDown) {
      icon = Icons.arrow_downward;
      color = Colors.red;
      text = "Opinie ostatnio spadają o ${trendValue.abs().toStringAsFixed(2)} ★";
    } else {
      icon = Icons.horizontal_rule;
      color = Colors.grey;
      text = "Opinie stabilne (±0.05 ★)";
    }

    return Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}