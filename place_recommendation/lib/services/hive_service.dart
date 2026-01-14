import 'package:hive_flutter/hive_flutter.dart';

class SavedPlacesService {
  static const String boxName = 'saved_places';

  static Future<Box> _getBox() async {
    if (!Hive.isBoxOpen(boxName)) {
      return await Hive.openBox(boxName);
    }
    return Hive.box(boxName);
  }

  static Future<void> savePlace(Map<dynamic, dynamic> place) async {
    final box = await _getBox();
    await box.put(place['place_id'], Map<dynamic, dynamic>.from(place));
  }

  static Future<void> removePlace(String placeId) async {
    final box = await _getBox();
    await box.delete(placeId);
  }

  static Future<bool> isSaved(String placeId) async {
    final box = await _getBox();
    return box.containsKey(placeId);
  }

  static Future<List<Map<dynamic, dynamic>>> getAllSaved() async {
    final box = await _getBox();
    return box.values.cast<Map<dynamic, dynamic>>().toList();
  }
}
