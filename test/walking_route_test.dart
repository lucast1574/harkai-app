import 'package:flutter_test/flutter_test.dart';
import 'package:harkai/features/map/walking_route.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('keeps street bends and converts longitude first GeoJSON to LatLng', () {
    final route = WalkingRoute.fromJson({
      'geometry': {
        'coordinates': [
          [-77, -12],
          [-77.001, -12.002],
          [-77.002, -12.002],
        ],
      },
      'distanceMeters': 352.2,
      'durationSeconds': 241,
    });
    expect(route.points, hasLength(3));
    expect(route.points[1], const LatLng(-12.002, -77.001));
    expect(route.label, '352 m · 5 min a pie');
  });
}
