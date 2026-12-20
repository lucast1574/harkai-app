import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

Future<Position> currentLocation({bool interactive = true}) async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw Exception(
      'Activa la ubicación del dispositivo o elige el punto manualmente.',
    );
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied && interactive) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw Exception(
      'Sin permiso de ubicación. Puedes elegir el punto manualmente.',
    );
  }
  return Geolocator.getCurrentPosition(
    locationSettings:
        !interactive && defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(
            forceLocationManager: true,
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 12),
          )
        : const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 12),
          ),
  );
}
