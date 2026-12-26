import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import 'package:flutter_map/flutter_map.dart';

/// Tone only base tiles; reports, businesses and location keep their colors.
class MapBaseTiles extends StatelessWidget {
  final bool dark;
  const MapBaseTiles({super.key, required this.dark});

  // Map tile luminance to Harkai navy while keeping labels readable.
  static const darkPalette = ColorFilter.matrix([
    -.070,
    -.236,
    -.024,
    0,
    99,
    -.079,
    -.266,
    -.027,
    0,
    117,
    -.085,
    -.286,
    -.029,
    0,
    140,
    0,
    0,
    0,
    1,
    0,
  ]);

  @override
  Widget build(BuildContext context) {
    const tiles = RepaintBoundary(child: _StreetTiles());
    return dark ? ColorFiltered(colorFilter: darkPalette, child: tiles) : tiles;
  }
}

// Keep the HTTP client alive across marker and GPS updates.
class _StreetTiles extends StatelessWidget {
  const _StreetTiles();

  @override
  Widget build(BuildContext context) => TileLayer(
    urlTemplate: '${ApiClient.baseUrl}/v1/geo/tiles/{z}/{x}/{y}.png',
    maxNativeZoom: 19,
    userAgentPackageName: 'com.lucast.harkai',
    panBuffer: 0,
    keepBuffer: 3,
    tileDisplay: const TileDisplay.instantaneous(),
  );
}
