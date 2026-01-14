import 'package:flutter/material.dart';

class CuisineFilter extends StatelessWidget {
  final List<String> cuisines;
  final List<String> selectedCuisines;
  final ValueChanged<List<String>> onCuisineChanged;

  const CuisineFilter({
    super.key,
    required this.cuisines,
    required this.selectedCuisines,
    required this.onCuisineChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text(
            'Rodzaj kuchni',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            scrollDirection: Axis.horizontal,
            itemBuilder: (_, i) {
              final c = cuisines[i];
              final isSelected = selectedCuisines.contains(c);
              return ChoiceChip(
                label: Text(c),
                selected: isSelected,
                onSelected: (_) {
                  final updated = List<String>.from(selectedCuisines);
                  if (isSelected) {
                  updated.remove(c);
                  } else {
                  updated.add(c);
                  }
                  onCuisineChanged(updated);
                },
                labelStyle: TextStyle(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              );
            },
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemCount: cuisines.length,
          ),
        ),
      ],
    );
  }
}
