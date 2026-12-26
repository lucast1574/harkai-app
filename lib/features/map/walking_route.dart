import 'package:latlong2/latlong.dart';
import '../../core/api_client.dart';

class WalkingRoute {
  final List<LatLng> points;
  final double meters;
  final int minutes;

  WalkingRoute.fromJson(Map<String, dynamic> data)
    : points = [
        for (final pair in data['geometry']['coordinates'] as List)
          LatLng((pair[1] as num).toDouble(), (pair[0] as num).toDouble()),
      ],
      meters = (data['distanceMeters'] as num).toDouble(),
      minutes = ((data['durationSeconds'] as num) / 60).ceil();

  String get label {
    final length = meters < 1000
        ? '${meters.round()} m'
        : '${(meters / 1000).toStringAsFixed(1)} km';
    return '$length · ${minutes < 1 ? '<1' : minutes} min a pie';
  }

  static Future<WalkingRoute> load(
    ApiClient api,
    LatLng origin,
    LatLng target,
  ) async {
    final data = await api.request(
      'POST',
      'geo/walk',
      body: {
        'locations': [
          for (final p in [origin, target])
            {'latitude': p.latitude, 'longitude': p.longitude},
        ],
      },
    );
    return WalkingRoute.fromJson(data);
  }
}
