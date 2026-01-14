import 'package:flutter/material.dart';

class OpeningHoursSection extends StatelessWidget {
  final List<String> weekdayText;

  const OpeningHoursSection({
    super.key,
    required this.weekdayText,
  });

  @override
  Widget build(BuildContext context) {
    if (weekdayText.isEmpty) {
      return const Text(
        "Brak informacji o godzinach otwarcia",
        style: TextStyle(fontSize: 14),
      );
    }

    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Godziny otwarcia",
          style: theme.textTheme.titleMedium!.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: weekdayText.map(
                  (e) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  e,
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ).toList(),
          ),
        ),
      ],
    );
  }
}
