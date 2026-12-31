import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:tubes_mobile_rongawi/data/dummy_restaurants.dart';
import 'package:tubes_mobile_rongawi/features/maps/directions.dart';
import 'package:tubes_mobile_rongawi/features/maps/map_catalog.dart';

void main() {
  test('Setiap restoran punya pin dan tautan Google Maps', () {
    for (final place in dummyRestaurants) {
      expect(pins[place.name], isNotNull);
      for (final mode in Travel.values) {
        final uri = googleDirections(place, mode, null);
        final point = pins[place.name]!;
        expect(
          uri.queryParameters['destination'],
          approximatePins.contains(place.name)
              ? contains(place.address)
              : '${point.latitude},${point.longitude}',
        );
        expect(uri.queryParameters['travelmode'], mode.google);
        expect(uri.queryParameters.containsKey('origin'), false);
      }
    }
  });
  test('Titik manual dan satuan jarak', () {
    const a = LatLng(-6.91, 107.61);
    expect(
      googleDirections(
        dummyRestaurants.first,
        Travel.walk,
        a,
      ).queryParameters['origin'],
      '-6.91,107.61',
    );
    expect(distanceText(meters(a, a)), '0 m');
    expect(distanceText(1523), '1,5 km');
    expect(distanceText(450), '450 m');
  });
  test('Progres mengikuti segmen jalan dan mengenali keluar jalur', () {
    final path = Directions(
      [
        const LatLng(-6.9, 107.6),
        const LatLng(-6.9, 107.61),
        const LatLng(-6.91, 107.61),
      ],
      [(index: 0, text: 'Lurus'), (index: 1, text: 'Kanan')],
      2200,
      5,
    );
    expect(path.progress(const LatLng(-6.9, 107.605)), (
      step: 0,
      offRoute: false,
    ));
    expect(path.progress(const LatLng(-6.905, 107.61)), (
      step: 1,
      offRoute: false,
    ));
    expect(path.progress(const LatLng(-6.905, 107.605)).offRoute, isTrue);
  });
  test('Polyline6 termasuk koordinat negatif', () {
    final p = decodeShape('|_eeLmvpglEUxA');
    expect(p.first.latitude, -6.917135);
    expect(p.first.longitude, 107.619191);
    expect(p.length, 2);
    expect(() => decodeShape('~'), throwsFormatException);
  });
  if (const bool.fromEnvironment('LIVE_ROUTES')) {
    test('Rute Bandung dari Valhalla untuk ketiga mode', () async {
      final client = http.Client();
      addTearDown(client.close);
      const start = LatLng(-6.9175, 107.6191);
      final end = pins['Kopi Toko Djawa']!;
      for (final mode in Travel.values) {
        final estimates = await nearbyEstimates(client, start, mode);
        expect(estimates.length, pins.length);
        expect(estimates['Kopi Toko Djawa']!.minutes, greaterThan(0));
        expect(estimates['Kopi Toko Djawa']!.meters, greaterThan(900));
        await Future<void>.delayed(const Duration(seconds: 1));
        final path = await getDirections(client, start, end, mode);
        expect(meters(start, path.points.first), lessThan(100));
        expect(meters(end, path.points.last), lessThan(100));
        expect(path.minutes, greaterThan(0));
        expect(path.length, greaterThan(900));
        expect(path.steps.last.index, lessThan(path.points.length));
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    });
  }
}
