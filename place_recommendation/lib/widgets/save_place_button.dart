import 'package:flutter/material.dart';
import '../services/hive_service.dart';

class SavePlaceButton extends StatefulWidget {
  final Map<dynamic, dynamic> place;

  const SavePlaceButton({super.key, required this.place});

  @override
  State<SavePlaceButton> createState() => _SavePlaceButtonState();
}

class _SavePlaceButtonState extends State<SavePlaceButton> {
  bool _isSaved = false;

  static const List<String> _categories = <String>[
    'Ulubione',
    'Do odwiedzenia',
    'Jedzenie',
    'Inne',
  ];

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  void _loadState() async {
    final saved = await SavedPlacesService.isSaved(widget.place['place_id']);
    if (mounted) {
      setState(() => _isSaved = saved);
    }
  }

  Future<String?> _pickCategory() async {
    return showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return AlertDialog(
          title: const Text(
            'Zapisz do kategorii',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const Divider(height: 8),
              itemBuilder: (context, index) {
                final cat = _categories[index];
                return ListTile(
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: Text(
                    cat,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  dense: true,
                  onTap: () => Navigator.of(ctx).pop(cat),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: const Text('Anuluj'),
            ),
          ],
        );
      },
    );
  }

  void _toggle() async {
    final placeId = widget.place['place_id'];

    if (_isSaved) {
      // usuwanie
      await SavedPlacesService.removePlace(placeId);

      if (!mounted) return;
      setState(() => _isSaved = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 1),
          content: Text("Usunięto z zapisanych"),
        ),
      );
      return;
    }

    final category = await _pickCategory();
    if (category == null) return; //

    final placeToSave = Map<dynamic, dynamic>.from(widget.place);
    placeToSave['category'] = category;
    placeToSave['saved_at'] = DateTime.now().toIso8601String();

    await SavedPlacesService.savePlace(placeToSave);

    if (!mounted) return;
    setState(() => _isSaved = true);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 1),
        content: Text('Dodano do zapisanych: $category'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return IconButton(
      icon: Icon(
        _isSaved ? Icons.bookmark : Icons.bookmark_border,
        color: _isSaved ? theme.colorScheme.primary : Colors.grey,
      ),
      onPressed: _toggle,
    );
  }
}
