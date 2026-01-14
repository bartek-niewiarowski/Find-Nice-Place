import 'package:flutter/material.dart';

class OpenNowSwitch extends StatelessWidget {
  final bool onlyOpenNow;
  final ValueChanged<bool> onChanged;

  const OpenNowSwitch({
    super.key,
    required this.onlyOpenNow,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SwitchListTile(
      title: const Text(
        'Tylko otwarte teraz',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      value: onlyOpenNow,
      activeColor: theme.colorScheme.onPrimary,
      activeTrackColor: theme.colorScheme.primary,
      onChanged: onChanged,
    );
  }
}
