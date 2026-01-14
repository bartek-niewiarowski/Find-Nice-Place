import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'widgets/location_header.dart';
import 'config.dart';

void main() {
  runApp(const NearbyApp());
}

class NearbyApp extends StatelessWidget {
  const NearbyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nearby Recommender',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const PlacesHomePage(title: 'Polecane miejsca',),
    );
  }
}

class PlacesHomePage extends StatefulWidget {
  const PlacesHomePage({super.key, required this.title});

  final String title;

  @override
  State<PlacesHomePage> createState() => _PlacesHomePage();
}

class _PlacesHomePage extends State<PlacesHomePage> {
  Position? _userPosition;
  List<Map<String, dynamic>> _places = [];
  String _selectedCategory = 'Kawiarnia';
  bool _loading = false;

  final Map<String, String> _categoryToType = {
    'Kawiarnia': 'cafe',
    'Restauracja': 'restaurant',
  };

  void _onLocationUpdated(Position position) {
    setState(() {
      _userPosition = position;
    });
    _fetchPlaces();
  }

  Future<void> _fetchPlaces() async {
    if (_userPosition == null) return;

    setState(() => _loading = true);

    final type =
        _categoryToType[_selectedCategory] ?? ''; // pusty = wszystkie typy

    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
          '?location=${_userPosition!.latitude},${_userPosition!.longitude}'
          '&radius=500' // w metrach
          '&rankby=prominence'
          '${type.isNotEmpty ? '&type=$type' : ''}'
          '&key=$googleApiKey',
    );

    final response = await http.get(url);
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final results = List<Map<String, dynamic>>.from(data['results'] ?? []);

      setState(() {
        _places = results.take(10).map((place) {
          final lat = (place['geometry']?['location']?['lat'] ?? 0).toDouble();
          final lng = (place['geometry']?['location']?['lng'] ?? 0).toDouble();
          double distanceMeters = 0;
          if (_userPosition != null) {
            distanceMeters = Geolocator.distanceBetween(
              _userPosition!.latitude,
              _userPosition!.longitude,
              lat,
              lng,
            );
          }
          return {
            'name': place['name'] ?? 'Nieznane miejsce',
            'category': type.isNotEmpty
                ? _selectedCategory
                : (place['types'] != null && place['types'].isNotEmpty
                ? place['types'][0]
                : 'Miejsce'),
            'desc': place['vicinity'] ?? '',
            'rating': (place['rating']?.toString() ?? 'Brak oceny'),
            'userRatings': (place['user_ratings_total']?.toString() ?? '0'),
            'openNow': place['opening_hours']?['open_now'] == true,
            'distance': distanceMeters, // 🔹 w metrach
          };
        }).toList();
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
      debugPrint('Błąd pobierania: ${response.body}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Polecane miejsca w pobliżu'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: Column(
        children: [
          LocationHeader(onLocationChanged: _onLocationUpdated),
          Padding(
            padding: const EdgeInsets.all(8),
            child: DropdownButton<String>(
              value: _selectedCategory,
              isExpanded: true,
              items: const [
                DropdownMenuItem(value: 'Kawiarnia', child: Text('Kawiarnie')),
                DropdownMenuItem(value: 'Restauracja', child: Text('Restauracje')),
              ],
              onChanged: (value) {
                setState(() => _selectedCategory = value!);
                _fetchPlaces();
              },
            ),
          ),
          if(_loading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          if (!_loading)
            Expanded(
              child: ListView.builder(
                itemCount: _places.length,
                itemBuilder: (context, index) {
                  final place = _places[index];
                  return Card(
                    margin:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      leading: const Icon(Icons.place, color: Colors.teal),
                      title: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              place['name'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (place['rating'] != 'Brak oceny')
                            Row(
                              children: [
                                const Icon(Icons.star, size: 18, color: Colors.amber),
                                Text(place['rating'] ?? '—'),
                              ],
                            ),
                        ],
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${place['category']} • ${place['desc']}',
                            style: const TextStyle(color: Colors.black87),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                size: 16,
                                color: Colors.grey[600],
                              ),
                              Text(
                                place['distance'] != null
                                    ? (place['distance'] as double) >= 1000
                                    ? '${((place['distance'] as double) / 1000).toStringAsFixed(1)} km od Ciebie'
                                    : '${(place['distance'] as double).toStringAsFixed(0)} m od Ciebie'
                                    : '',
                                style: const TextStyle(fontSize: 13, color: Colors.black54),
                              ),
                              const SizedBox(width: 10),
                              Icon(
                                place['openNow'] == true ? Icons.check_circle : Icons.cancel,
                                size: 16,
                                color: place['openNow'] == true ? Colors.green : Colors.red,
                              ),
                              Text(
                                place['openNow'] == true ? ' Otwarte' : ' Zamknięte',
                                style: TextStyle(
                                  color: place['openNow'] == true ? Colors.green : Colors.red,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      isThreeLine: true,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
