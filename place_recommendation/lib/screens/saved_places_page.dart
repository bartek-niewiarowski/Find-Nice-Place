import 'package:flutter/material.dart';
import '../services/hive_service.dart';
import '../widgets/place_title.dart';

class SavedPlacesPage extends StatefulWidget {
  const SavedPlacesPage({super.key});

  @override
  State<SavedPlacesPage> createState() => _SavedPlacesPageState();
}

class _SavedPlacesPageState extends State<SavedPlacesPage> {
  List<Map<dynamic, dynamic>> saved = [];
  final Set<String> _expanded = {};

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final list = await SavedPlacesService.getAllSaved();

    final hasFavorites = list.any((p) => (p['category'] ?? 'Ulubione') == 'Ulubione');
    if (hasFavorites) {
      _expanded.add('Ulubione');
    }

    if (!mounted) return;
    setState(() => saved = list);
  }

  Future<void> _remove(String id) async {
    await SavedPlacesService.removePlace(id);
    _loadSaved();
  }

  Map<String, List<Map<dynamic, dynamic>>> _groupByCategory(List<Map<dynamic, dynamic>> places) {
    final Map<String, List<Map<dynamic, dynamic>>> grouped = {};

    for (final p in places) {
      final String category = (p['category'] ?? 'Ulubione').toString().trim();
      grouped.putIfAbsent(category, () => []);
      grouped[category]!.add(p);
    }

    for (final entry in grouped.entries) {
      entry.value.sort((a, b) {
        final an = (a['name'] ?? a['title'] ?? '').toString();
        final bn = (b['name'] ?? b['title'] ?? '').toString();
        return an.toLowerCase().compareTo(bn.toLowerCase());
      });
    }

    return grouped;
  }

  List<String> _sortedCategories(Map<String, List<Map<dynamic, dynamic>>> grouped) {
    final cats = grouped.keys.toList();

    cats.sort((a, b) {
      if (a == 'Ulubione') return -1;
      if (b == 'Ulubione') return 1;
      return a.toLowerCase().compareTo(b.toLowerCase());
    });

    return cats;
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _groupByCategory(saved);
    final categories = _sortedCategories(grouped);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Zapisane miejsca"),
      ),
      body: saved.isEmpty
          ? const Center(
        child: Text(
          "Brak zapisanych miejsc",
          style: TextStyle(fontSize: 16, color: Colors.black54),
        ),
      )
          : ListView.builder(
        itemCount: categories.length,
        itemBuilder: (context, i) {
          final category = categories[i];
          final places = grouped[category] ?? [];

          // sekcja kategorii (pokazuje się tylko jeśli są miejsca)
          if (places.isEmpty) return const SizedBox.shrink();

          final isInitiallyExpanded = _expanded.contains(category);

          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: ExpansionTile(
              key: ValueKey('exp_$category'),
              initiallyExpanded: isInitiallyExpanded,
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      category,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: Colors.black12,
                    ),
                    child: Text(
                      places.length.toString(),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              onExpansionChanged: (expanded) {
                setState(() {
                  if (expanded) {
                    _expanded.add(category);
                  } else {
                    _expanded.remove(category);
                  }
                });
              },
              children: [
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: places.length,
                  itemBuilder: (_, index) {
                    final place = places[index];

                    return Stack(
                      children: [
                        PlaceTile(place: place),
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
