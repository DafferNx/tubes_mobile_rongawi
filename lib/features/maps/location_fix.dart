import 'package:geolocator/geolocator.dart';

import 'map_catalog.dart';

bool usableFix(Position p) {
  final age = DateTime.now().difference(p.timestamp);
  return validPoint(p.latitude, p.longitude) != null &&
      p.accuracy > 0 &&
      p.accuracy <= 50 &&
      age.inSeconds >= -5 &&
      age.inSeconds <= 20;
}

bool fastFix(Position p) =>
    usableFix(p) &&
    p.accuracy <= 12 &&
    DateTime.now().difference(p.timestamp) <= const Duration(seconds: 5);
