import 'package:latlong2/latlong.dart';

import '../../data/dummy_restaurants.dart';

LatLng? validPoint(double? lat, double? lon) {
  if (lat == null ||
      lon == null ||
      !lat.isFinite ||
      !lon.isFinite ||
      lat.abs() > 90 ||
      lon.abs() > 180 ||
      (lat == 0 && lon == 0)) {
    return null;
  }
  return LatLng(lat, lon);
}

String mapsLink(LatLng point) => Uri.https('www.google.com', '/maps/search/', {
  'api': '1',
  'query':
      '${point.latitude.toStringAsFixed(6)},${point.longitude.toStringAsFixed(6)}',
}).toString();

// @lat,lon in Google Maps URLs describes the camera, not the destination.
LatLng? pointFromLink(String value) {
  final text = value.trim();
  if (text.isEmpty) return null;
  final query = Uri.tryParse(text)?.queryParameters;
  final data = RegExp(r'!3d(-?[\d.]+)!4d(-?[\d.]+)').firstMatch(text);
  final pair =
      query?['destination'] ??
      query?['query'] ??
      query?['q'] ??
      (data != null ? '${data[1]},${data[2]}' : text);
  final parts = pair.split(',');
  if (parts.length != 2) return null;
  return validPoint(double.tryParse(parts[0]), double.tryParse(parts[1]));
}

extension RestaurantLocation on Restaurant {
  String get mapKey => '${name.trim()}|${address.trim()}'.toLowerCase();
  LatLng? get suppliedPoint =>
      validPoint(latitude, longitude) ?? pointFromLink(mapsUrl);
  LatLng? get mapPoint {
    final point = suppliedPoint;
    if (point != null) return point;
    if (pins.containsKey(name) && legacyAddresses[name] == address.trim()) {
      return pins[name];
    }
    return null;
  }

  bool get isApproximate =>
      approximatePins.contains(name) &&
      suppliedPoint == null &&
      mapPoint != null;
}

List<Restaurant> mapCatalog(
  Iterable<Restaurant> restaurants,
  Iterable<Restaurant> approved,
) {
  final catalog = <String, Restaurant>{};
  for (final place in [...restaurants, ...approved]) {
    if (place.name.trim().isEmpty) continue;
    final previous = catalog[place.mapKey];
    if (previous == null ||
        (previous.suppliedPoint == null && place.suppliedPoint != null)) {
      catalog[place.mapKey] = place;
    }
  }
  return catalog.values.toList();
}

// OSM nodes 4368837989, 12843721485 and 11991064803 respectively for
// Cuanki, Kopi and Bu Imas. Two catalogue entries only have street-level pins.
const approximatePins = {'Seblak Mercon Bandung', 'Mie Ayam Cipaganti'};
const pins = {
  'Seblak Mercon Bandung': LatLng(-6.8921, 107.6135),
  'Bakso Cuanki Serayu': LatLng(-6.9090714, 107.6257541),
  'Kopi Toko Djawa': LatLng(-6.9174913, 107.6092602),
  'Mie Ayam Cipaganti': LatLng(-6.8948316, 107.6024421),
  'Warung Nasi Ibu Imas': LatLng(-6.925889, 107.6072538),
  'Sejiwa Coffee': LatLng(-6.90437, 107.61858),
};

final legacyAddresses = {
  for (final r in dummyRestaurants)
    if (pins.containsKey(r.name)) r.name: r.address.trim(),
};
