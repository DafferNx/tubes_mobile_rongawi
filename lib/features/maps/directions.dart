import 'dart:convert';

import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;

import '../../data/dummy_restaurants.dart';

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

enum Travel {
  motor('Motor', 'motor_scooter', 'two-wheeler'),
  car('Mobil', 'auto', 'driving'),
  walk('Jalan kaki', 'pedestrian', 'walking');

  const Travel(this.label, this.costing, this.google);
  final String label, costing, google;
}

Uri googleDirections(Restaurant place, Travel mode, LatLng? origin) {
  final point = pins[place.name];
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': point == null || approximatePins.contains(place.name)
        ? '${place.name}, ${place.address}'
        : '${point.latitude},${point.longitude}',
    'travelmode': mode.google,
    if (origin != null) 'origin': '${origin.latitude},${origin.longitude}',
  });
}

double meters(LatLng a, LatLng b) => const Distance(roundResult: false)(a, b);
String distanceText(double m) => m.round() < 1000
    ? '${m.round()} m'
    : "${(m / 1000).toStringAsFixed(1).replaceAll('.', ',')} km";

typedef Estimate = ({int minutes, double meters});

// A single matrix request covers the catalogue, including filtered-out places.
Future<Map<String, Estimate>> nearbyEstimates(
  http.Client client,
  LatLng start,
  Travel mode,
) async {
  final names = pins.keys.toList();
  final url = Uri.https('valhalla1.openstreetmap.de', '/sources_to_targets', {
    'json': jsonEncode({
      'sources': [
        {'lat': start.latitude, 'lon': start.longitude},
      ],
      'targets': [
        for (final p in pins.values) {'lat': p.latitude, 'lon': p.longitude},
      ],
      'costing': mode.costing,
      'units': 'kilometers',
    }),
  });
  final response = await client
      .get(url, headers: {'X-Client-Id': 'Rongawi-Bandung-Foodies'})
      .timeout(const Duration(seconds: 15));
  if (response.statusCode != 200) throw const FormatException();
  final rows =
      jsonDecode(utf8.decode(response.bodyBytes))['sources_to_targets'][0]
          as List;
  final result = <String, Estimate>{};
  for (final row in rows) {
    final seconds = row['time'], km = row['distance'], index = row['to_index'];
    if (seconds is! num ||
        km is! num ||
        index is! int ||
        index < 0 ||
        index >= names.length) {
      continue;
    }
    result[names[index]] = (
      minutes: (seconds / 60).ceil(),
      meters: km * 1000.0,
    );
  }
  return result;
}

class Directions {
  final List<LatLng> points;
  final List<({int index, String text})> steps;
  final double length;
  final int minutes;
  Directions(this.points, this.steps, this.length, this.minutes);

  // Project onto segments so a long straight road doesn't look like a detour.
  ({int step, bool offRoute}) progress(LatLng here) {
    double best = double.infinity;
    int nearest = 0;
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i], b = points[i + 1];
      final x = b.longitude - a.longitude, y = b.latitude - a.latitude;
      final squared = x * x + y * y;
      final t = squared == 0
          ? 0.0
          : (((here.longitude - a.longitude) * x +
                        (here.latitude - a.latitude) * y) /
                    squared)
                .clamp(0.0, 1.0);
      final d = meters(here, LatLng(a.latitude + t * y, a.longitude + t * x));
      if (d < best) {
        best = d;
        nearest = i;
      }
    }
    return (
      step: steps
          .lastIndexWhere((s) => s.index <= nearest)
          .clamp(0, steps.length - 1),
      offRoute: best > 75,
    );
  }

  factory Directions.parse(Map<String, dynamic> data) {
    final trip = data['trip'];
    final leg = trip['legs'][0];
    final points = decodeShape(leg['shape']);
    final steps = [
      for (final step in leg['maneuvers'])
        (
          index: step['begin_shape_index'] as int,
          text: step['instruction'] as String,
        ),
    ];
    if (points.length < 2 || steps.isEmpty) throw const FormatException();
    return Directions(
      points,
      steps,
      (trip['summary']['length'] as num) * 1000.0,
      (trip['summary']['time'] / 60).ceil(),
    );
  }
}

// Valhalla's default route geometry is a delta-encoded polyline, precision 6.
List<LatLng> decodeShape(String shape) {
  var i = 0, lat = 0, lon = 0;
  int delta() {
    var value = 0, shift = 0;
    while (i < shape.length && shift <= 30) {
      final n = shape.codeUnitAt(i++) - 63;
      value |= (n & 31) << shift;
      if (n < 32) return value.isOdd ? ~(value >> 1) : value >> 1;
      shift += 5;
    }
    throw const FormatException();
  }

  final points = <LatLng>[];
  while (i < shape.length) {
    lat += delta();
    lon += delta();
    points.add(LatLng(lat / 1e6, lon / 1e6));
  }
  return points;
}

Future<Directions> getDirections(
  http.Client client,
  LatLng start,
  LatLng end,
  Travel mode,
) async {
  final url = Uri.https('valhalla1.openstreetmap.de', '/route', {
    'json': jsonEncode({
      'locations': [
        for (final p in [start, end]) {'lat': p.latitude, 'lon': p.longitude},
      ],
      'costing': mode.costing,
      'language': 'id-ID',
      'units': 'kilometers',
    }),
  });
  final response = await client
      .get(url, headers: {'X-Client-Id': 'Rongawi-Bandung-Foodies'})
      .timeout(const Duration(seconds: 15));
  if (response.statusCode != 200) throw const FormatException();
  return Directions.parse(jsonDecode(utf8.decode(response.bodyBytes)));
}
