import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../services/hive_service.dart';
import '../models/mcp_recommendation.dart';

enum BestPlacePreference { rating, distance, price }

extension BestPlacePreferenceLabel on BestPlacePreference {
  String get label => switch (this) {
    BestPlacePreference.rating => 'Ocena',
    BestPlacePreference.distance => 'Odległość',
    BestPlacePreference.price => 'Cena',
  };

  String get mcpValue => switch (this) {
    BestPlacePreference.rating => 'rating',
    BestPlacePreference.distance => 'distance',
    BestPlacePreference.price => 'price',
  };
}

class BestPlaceDialog extends StatefulWidget {
  final List<Map<String, dynamic>> displayedPlaces;

  /// Adres backendu Rekomendacji
  final String mcpUrl;

  final BestPlacePreference initialPreference;

  const BestPlaceDialog({
    super.key,
    required this.displayedPlaces,
    required this.mcpUrl,
    this.initialPreference = BestPlacePreference.rating,
  });

  static Future<McpRecommendation?> show(
      BuildContext context, {
        required List<Map<String, dynamic>> displayedPlaces,
        required String mcpUrl,
        BestPlacePreference initialPreference = BestPlacePreference.rating,
      }) {
    return showDialog<McpRecommendation>(
      context: context,
      barrierDismissible: true,
      builder: (_) => BestPlaceDialog(
        displayedPlaces: displayedPlaces,
        mcpUrl: mcpUrl,
        initialPreference: initialPreference,
      ),
    );
  }

  @override
  State<BestPlaceDialog> createState() => _BestPlaceDialogState();
}

class _BestPlaceDialogState extends State<BestPlaceDialog> {
  late BestPlacePreference _preference;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _preference = widget.initialPreference;
  }

  InputDecoration _decoration(ThemeData theme) => InputDecoration(
    filled: true,
    fillColor: theme.colorScheme.surfaceVariant,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
    ),
  );

  double? _parseRating(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final s = v.toString().trim();
    if (s.isEmpty) return null;
    if (s.toLowerCase().contains('brak')) return null;
    return double.tryParse(s.replaceAll(',', '.'));
  }

  List<Map<String, dynamic>> _toMcpSearchedPlaces(List<Map<String, dynamic>> places) {
    return places.map((p) {
      return {
        "place_id": p["place_id"],
        "name": p["name"] ?? "Nieznane miejsce",
        "rating": _parseRating(p["rating"]),
        "distance_m": (p["distance"] is num) ? (p["distance"] as num).toDouble() : double.tryParse("${p["distance"]}"),
        "price_level": p["price_level"] ?? p["price"],
        "open_now": p["openNow"] == true,
        "categories": [
          if (p["category"] != null) p["category"].toString(),
        ],
        "address": p["desc"]?.toString(),
      };
    }).toList();
  }

  List<Map<String, dynamic>> _toMcpSavedPlaces(List<Map<dynamic, dynamic>> saved) {
    return saved.map((p) {
      return {
        "place_id": p["place_id"],
        "name": p["name"] ?? "Nieznane miejsce",
        "category": (p["category"] ?? "Ulubione").toString(),
        "rating": _parseRating(p["rating"]),
        "distance_m": (p["distance"] is num) ? (p["distance"] as num).toDouble() : double.tryParse("${p["distance"]}"),
        "price_level": p["priceLevel"],
        "open_now": p["openNow"] == true,
        "categories": [
          if (p["category"] != null) p["category"].toString(),
        ],
        "address": p["desc"]?.toString(),
      };
    }).toList();
  }

  List<String> _sortByFromPreference(BestPlacePreference pref) {
    switch (pref) {
      case BestPlacePreference.distance:
        return ["distance", "rating"];
      case BestPlacePreference.price:
        return ["price", "distance"];
      case BestPlacePreference.rating:
        return ["rating", "distance"];
    }
  }

  Future<void> _submit() async {
    if (widget.displayedPlaces.isEmpty) {
      setState(() => _error = "Brak miejsc do wyboru.");
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // pobiera zapisane
      final saved = await SavedPlacesService.getAllSaved();

      // buduje payload
      final payload = {
        "searched_places": _toMcpSearchedPlaces(widget.displayedPlaces),
        "saved_places": _toMcpSavedPlaces(saved),
        "sort_by": _sortByFromPreference(_preference),
        "preference": _preference.mcpValue,
        "user_query": "Wybierz najlepsze miejsce dla mnie",
      };

      // call backend
      final resp = await http.post(
        Uri.parse(widget.mcpUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(payload),
      );

      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw Exception("HTTP ${resp.statusCode}: ${resp.body}");
      }

      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final recommendation = McpRecommendation.fromJson(data);

      if (!mounted) return;
      Navigator.pop(context, recommendation);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = "Nie udało się pobrać rekomendacji: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text("Wybierz najlepsze miejsce"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "Najważniejsze:",
              style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<BestPlacePreference>(
            value: _preference,
            isExpanded: true,
            decoration: _decoration(theme),
            items: BestPlacePreference.values
                .map(
                  (p) => DropdownMenuItem(
                value: p,
                child: Text(p.label),
              ),
            )
                .toList(),
            onChanged: _loading ? null : (v) => setState(() => _preference = v!),
          ),
          const SizedBox(height: 12),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.pop(context, null),
          child: const Text("Anuluj"),
        ),
        FilledButton.icon(
          onPressed: _loading ? null : _submit,
          icon: _loading
              ? const SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : const Icon(Icons.auto_awesome),
          label: const Text("Potwierdź"),
        ),
      ],
    );
  }
}
