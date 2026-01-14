import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class LocationHeader extends StatefulWidget {
  final void Function(Position position)? onLocationChanged;

  const LocationHeader({super.key, this.onLocationChanged});

  @override
  State<LocationHeader> createState() => _LocationHeaderState();
}

class _LocationHeaderState extends State<LocationHeader> {
  String _address = 'Pobieranie lokalizacji...'; // str lokalizacji
  Position? _currentPosition; // współrzędne GPS

  final TextEditingController _addressController = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _busy = true);
    try {
      bool serviceEnabled;
      LocationPermission permission;

      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _address = 'Usługa lokalizacji wyłączona';
        });
        return;
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _address = 'Brak uprawnień do lokalizacji';
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _address = 'Uprawnienia do lokalizacji odrzucone na stałe';
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _currentPosition = position;
      });

      if (widget.onLocationChanged != null) {
        widget.onLocationChanged!(position);
      }

      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      final place = placemarks.first;
      setState(() {
        _address =
        '${place.locality}, ${place.street} ${place.subThoroughfare ?? ''}';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _useTypedAddress(String address) async {
    if (address.trim().isEmpty) return;

    setState(() => _busy = true);
    try {
      final locations = await locationFromAddress(address);
      if (locations.isEmpty) {
        setState(() {
          _address = 'Nie znaleziono adresu';
          _busy = false;
        });
        return;
      }
      final loc = locations.first;

      final position = Position(
        latitude: loc.latitude,
        longitude: loc.longitude,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        heading: 0,
        speed: 0,
        speedAccuracy: 0,
        headingAccuracy: 0,
        altitudeAccuracy: 0,
      );

      setState(() {
        _currentPosition = position;
      });

      if (widget.onLocationChanged != null) {
        widget.onLocationChanged!(position);
      }

      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      final place = placemarks.first;
      setState(() {
        _address = '${place.locality}, ${place.street} ${place.subThoroughfare ?? ''}';
        _busy = false;
      });
    }
    catch (e) {
      setState(() {
        _address = 'Nie udało się przetworzyć adresu';
        _busy = false;
      });
      debugPrint('Błąd geokodowania: $e');
    }
  }

  void _openLocationPickerSheet() {
    _addressController.text = '';
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            top: 12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.my_location, color: theme.colorScheme.primary,),
                title: const Text('Użyj bieżącej lokalizacji'),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await _getCurrentLocation();
                },
              ),
              const Divider(height: 8),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Lub wpisz adres',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _addressController,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  hintText: 'np. Rynek Główny 1, Kraków',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onSubmitted: (v) {
                  Navigator.of(ctx).pop();
                  _useTypedAddress(v);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.check),
                      label: const Text('Ustaw adres'),
                      onPressed: () {
                        final v = _addressController.text.trim();
                        Navigator.of(ctx).pop();
                        _useTypedAddress(v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),

      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),

      child: Row(
        children: [
          Icon(
            Icons.location_on,
            color: theme.colorScheme.primary,
            size: 22,
          ),
          const SizedBox(width: 8),

          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                _busy ? 'Aktualizuję lokalizację...' : _address,
                key: ValueKey('${_busy}_$_address'),
                style: theme.textTheme.bodyMedium!.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),

          const SizedBox(width: 8),

          TextButton.icon(
            onPressed: _busy ? null : _openLocationPickerSheet,
            icon: Icon(
              Icons.edit_location_alt,
              size: 18,
              color: theme.colorScheme.primary,
            ),
            label: Text(
              'Zmień',
              style: TextStyle(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              foregroundColor: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}