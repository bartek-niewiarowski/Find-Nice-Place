import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../widgets/location_header.dart';
import '../widgets/place_title.dart';
import '../widgets/distance_slider.dart';
import '../widgets/open_now_switch.dart';
import '../widgets/rating_slider.dart';
import '../services/places_service.dart';
import '../widgets/cuisine_filter.dart';
import './saved_places_page.dart';
import '../widgets/best_place_dialog.dart';
import '../models/mcp_recommendation.dart';
import '../widgets/recommendation_result.dart';

class PlacesHomePage extends StatefulWidget {
  const PlacesHomePage({super.key, required this.title});
  final String title;

  @override
  State<PlacesHomePage> createState() => _PlacesHomePageState();
}

class _PlacesHomePageState extends State<PlacesHomePage> {
  Position? _userPosition;
  List<Map<String, dynamic>> _places = [];
  String _selectedCategory = 'Kawiarnia';
  bool _loading = false;
  double _radius = 500;
  double _minRating = 0;
  bool _onlyOpenNow = false;
  bool _showFilters = false;
  String _sortBy = 'Ocena';
  List<String> _selectedCuisine = ['Dowolna'];
  int _limit = 10;

  final List<int> _limitOptions = [10, 20, 30, 40];

  final Map<String, String> _categoryToType = {
    'Kawiarnia': 'cafe',
    'Restauracja': 'restaurant',
  };


  final List<String> _cuisines = const [
    'Włoska',
    'Japońska',
    'Polska',
    'Amerykańska',
    'Tajska',
    'Indyjska',
    'Chińska',
    'Burgery',
    'Pizza',
  ];

  final Map<String, String> _cuisineToKeyword = const {
    'Włoska': 'italian',
    'Japońska': 'japanese',
    'Polska': 'polish',
    'Amerykańska': 'american',
    'Wegetariańska': 'vegetarian',
    'Wegańska': 'vegan',
    'Tajska': 'thai',
    'Indyjska': 'indian',
    'Chińska': 'chinese',
    'Burgery': 'burger',
    'Pizza': 'pizza',
    'Owoce morza': 'seafood',
  };

  final List<String> _sortOptions = ['Ocena', 'Odległość'];

  void _onLocationUpdated(Position position) {
    setState(() => _userPosition = position);
    _fetchPlaces();
  }

  Future<void> _fetchPlaces() async {
    if (_userPosition == null) return;

    setState(() => _loading = true);
    final type = _categoryToType[_selectedCategory] ?? '';
    final cuisineKeyword = _selectedCategory == 'Restauracja'
        ? (() {
      final list = _selectedCuisine
          .map((c) => _cuisineToKeyword[c])
          .whereType<String>()
          .toList();
      return list.isEmpty ? [''] : list;
    })() : [''];
    final results = await PlacesService.fetchPlaces(
      position: _userPosition!,
      type: type,
      categoryLabel: _selectedCategory,
      radius: _radius,
      minRating: _minRating,
      onlyOpenNow: _onlyOpenNow,
      sortBy: _sortBy,
      cuisineKeyword: cuisineKeyword,
    );

    setState(() {
      _places = results;
      _loading = false;
    });
  }

  Future<void> _onPickBestPlacePressed() async {
    final displayedPlaces = _places.take(_limit).toList();

    // Android emulator -> backend na PC:
    // http://10.0.2.2:8000/recommend_place
    const mcpUrl = "http://10.0.2.2:8000/recommend_place";

    final McpRecommendation? rec = await BestPlaceDialog.show(
      context,
      displayedPlaces: displayedPlaces,
      mcpUrl: mcpUrl,
    );

    if (rec == null || !mounted) return;

    final idx = _places.indexWhere((p) => p["place_id"] == rec.placeId);
    if (idx < 0) return;

    final place = Map<String, dynamic>.from(_places[idx]);

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => BestPlaceRecommendationDialog(
        place: place,
        recommendation: rec,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        elevation: 1,
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Theme.of(context).colorScheme.surfaceTint,
        title: Text(
          widget.title,
          style: Theme.of(context).textTheme.titleLarge!.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.bookmarks_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
            tooltip: "Zapisane miejsca",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SavedPlacesPage(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          LocationHeader(onLocationChanged: _onLocationUpdated),
          Padding(
            padding: const EdgeInsets.all(8),
            child: DropdownButtonFormField<String>(
              value: _selectedCategory,
              isExpanded: true,
              decoration: InputDecoration(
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
              ),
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _showFilters = !_showFilters),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Filtry',
                      style: theme.textTheme.titleMedium!.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    AnimatedRotation(
                      turns: _showFilters ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        Icons.keyboard_arrow_down,
                        size: 28,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            crossFadeState: _showFilters
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            duration: const Duration(milliseconds: 250),
            firstChild: Column(
              children: [
                DistanceSlider(
                  radius: _radius,
                  onChanged: (value) => setState(() => _radius = value),
                  onChangeEnd: (_) => _fetchPlaces(),
                ),
                RatingSlider(
                  minRating: _minRating,
                  onChanged: (value) => setState(() => _minRating = value),
                  onChangeEnd: (_) => _fetchPlaces(),
                ),
                OpenNowSwitch(
                  onlyOpenNow: _onlyOpenNow,
                  onChanged: (value) {
                    setState(() => _onlyOpenNow = value);
                    _fetchPlaces();
                  },
                ),
                if (_selectedCategory == 'Restauracja')
                  CuisineFilter(
                    cuisines: _cuisines,
                    selectedCuisines: _selectedCuisine,
                    onCuisineChanged: (c) {
                      setState(() => _selectedCuisine = c);
                      _fetchPlaces();
                    },
                  ),
              ],
            ),
            secondChild: const SizedBox.shrink(),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Sortuj według:',
                  style: theme.textTheme.titleSmall!.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _sortBy,

                      isDense: true,
                      icon: Icon(
                        Icons.arrow_drop_down,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      items: _sortOptions
                          .map(
                            (option) => DropdownMenuItem(
                          value: option,
                          child: Text(
                            option,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      )
                          .toList(),
                      onChanged: (value) {
                        setState(() => _sortBy = value!);
                        _fetchPlaces();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Pokaż:',
                  style: theme.textTheme.titleSmall!.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      isDense: true,
                      value: _limit,
                      icon: Icon(
                        Icons.arrow_drop_down,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      items: _limitOptions
                          .map(
                            (value) => DropdownMenuItem(
                          value: value,
                          child: Text(
                            value.toString(),
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      )
                          .toList(),
                      onChanged: (value) {
                        setState(() => _limit = value!);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          if (!_loading)
            Builder(
              builder: (context) {
                final visibleEntries = _places.asMap().entries.take(_limit).toList();
                return Expanded(
                  child: ListView.builder(
                    itemCount: visibleEntries.length,
                    itemBuilder: (context, index) {
                      final entry = visibleEntries[index];
                      final realIndex = entry.key;
                      final place = entry.value;

                      return Dismissible(
                        key: UniqueKey(),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) {
                          setState(() {
                            _places.removeAt(index);
                          });
                        },
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          color: Colors.red,
                          child: const Icon(Icons.delete, color: Colors.white, size: 28),
                        ),
                        child: PlaceTile(place: place),
                      );
                    },
                  ),
                );
              },
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _loading || _places.isEmpty ? null : _onPickBestPlacePressed,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Wybierz najlepsze miejsce dla mnie'),
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
