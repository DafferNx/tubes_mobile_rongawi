import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:tubes_mobile_rongawi/data/dummy_restaurants.dart';
import 'package:tubes_mobile_rongawi/features/maps/directions.dart';
import 'package:tubes_mobile_rongawi/features/maps/map_catalog.dart';
import 'package:tubes_mobile_rongawi/services/app_storage_service.dart';

void main() {
  const point = LatLng(-6.901, 107.614);
  final original = dummyRestaurants.first;
  final branch = original.copyWith(address: 'Jl. Cabang No. 3');

  test(
    'Koordinat katalog mengungguli pin perkiraan dan dipakai Google Maps',
    () {
      final item = Restaurant.fromJson({
        ...original.toJson(),
        'latitude': '-6.901',
        'longitude': 107.614,
      });
      expect(item.mapPoint, point);
      expect(item.isApproximate, isFalse);
      expect(
        Restaurant.fromJson(item.copyWith(rating: 4.1).toJson()).mapPoint,
        point,
      );
      expect(
        googleDirections(
          item,
          Travel.motor,
          null,
        ).queryParameters['destination'],
        '-6.901,107.614',
      );
    },
  );
  test('Tidak memakai posisi kamera atau tautan pendek sebagai titik tujuan', () {
    expect(pointFromLink('https://maps.app.goo.gl/short'), isNull);
    expect(pointFromLink('https://google.com/maps/@-6.8,107.1,14z'), isNull);
    expect(
      pointFromLink(
        'https://google.com/maps/@-6.8,107.1,14z/data=!3d-6.901!4d107.614',
      ),
      point,
    );
    expect(
      pointFromLink(
        'https://google.com/maps/dir/?origin=1,2&destination=-6.901%2C107.614',
      ),
      point,
    );
    expect(pointFromLink('https://maps.google.com/?q=Dago+Bandung'), isNull);
  });
  test('Tolak titik rusak dan cabang lain tidak mewarisi pin lama', () {
    expect(branch.mapPoint, isNull);
    expect(branch.copyWith(latitude: 0, longitude: 0).mapPoint, isNull);
    expect(
      branch.copyWith(latitude: double.nan, longitude: 107).mapPoint,
      isNull,
    );
    expect(branch.copyWith(latitude: -6, longitude: 187).mapPoint, isNull);
    expect(
      googleDirections(
        branch,
        Travel.walk,
        null,
      ).queryParameters['destination'],
      contains(branch.address),
    );
  });
  test('Gabungkan tempat yang sama dan pertahankan dua cabang', () {
    final items = mapCatalog(
      [original, branch],
      [branch.copyWith(mapsUrl: '-6.901,107.614')],
    );
    expect(items.length, 2);
    expect(items.last.mapPoint, point);
    expect(items.first.mapKey, isNot(items.last.mapKey));
  });
  test('Pengajuan menyertakan tautan peta dalam data restoran', () {
    final entry = PlaceSubmission.fromJson({
      'id': 'local',
      'name': 'Tempat Uji',
      'status': 'approved',
      'mapsUrl': 'https://maps.google.com/?q=-6.901,107.614',
    });
    expect(entry.toRestaurant().mapPoint, point);
  });
  test('Matriks mengirim tujuan baru dan membaca urutan to_index', () async {
    final client = MockClient((req) async {
      final body = jsonDecode(req.url.queryParameters['json']!);
      expect(body['targets'], [
        {'lat': -6.901, 'lon': 107.614},
        {'lat': -6.9, 'lon': 107.62},
      ]);
      return http.Response(
        jsonEncode({
          'sources_to_targets': [
            [
              {'to_index': 1, 'distance': 0.4, 'time': 121},
              {'to_index': 0, 'time': null, 'distance': null},
            ],
          ],
        }),
        200,
      );
    });
    addTearDown(client.close);
    final result = await nearbyEstimates(
      client,
      const LatLng(-6.91, 107.6),
      Travel.motor,
      targets: {
        branch.mapKey: point,
        original.mapKey: const LatLng(-6.9, 107.62),
      },
    );
    expect(result, {original.mapKey: (minutes: 3, meters: 400.0)});
  });
}
