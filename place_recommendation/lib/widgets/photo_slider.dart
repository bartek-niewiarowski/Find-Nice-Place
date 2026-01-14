import 'package:flutter/material.dart';
import '../config.dart'; // googleApiKey

class PhotoSlider extends StatelessWidget {
  final List<dynamic> photos;

  const PhotoSlider({
    super.key,
    required this.photos,
  });

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 200,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final photo = photos[index];
          final ref = photo['photo_reference'];

          if (ref == null) {
            return const SizedBox.shrink();
          }

          final url =
              "https://maps.googleapis.com/maps/api/place/photo"
              "?maxwidth=800&photo_reference=$ref&key=$googleApiKey";

          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              url,
              width: 300,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
            ),
          );
        },
      ),
    );
  }
}

