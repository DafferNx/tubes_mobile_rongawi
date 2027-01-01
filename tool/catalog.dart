import 'dart:io';
import 'dart:convert';

import 'package:tubes_mobile_rongawi/data/dummy_restaurants.dart';
import 'package:tubes_mobile_rongawi/features/maps/map_catalog.dart';

void main() {
  stdout.write(
    jsonEncode([
      for (final place in dummyRestaurants)
        if (place.mapPoint case final point?)
          {
            ...place.toJson(),
            'latitude': point.latitude,
            'longitude': point.longitude,
            'approximate': place.isApproximate,
          },
    ]),
  );
}
