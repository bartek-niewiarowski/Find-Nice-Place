import 'package:flutter/material.dart';

class PlaceTypesTags extends StatelessWidget {
  final List<String> types;

  const PlaceTypesTags({
    super.key,
    required this.types,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (types.isEmpty) {
      return const SizedBox.shrink();
    }

    final display = types.take(6).map(
          (t) => t.replaceAll('_', ' '),
    );

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: display
          .map(
            (t) => Chip(
          label: Text(t),
          backgroundColor: theme.colorScheme.outlineVariant,
        ),
      )
          .toList(),
    );
  }
}
