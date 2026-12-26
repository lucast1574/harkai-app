import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:harkai/core/api_client.dart';
import 'package:harkai/core/models.dart';
import 'package:harkai/core/app_controller.dart';
import 'package:harkai/core/app_scope.dart';
import 'package:harkai/core/theme.dart';
import 'package:harkai/features/navigation/app_shell.dart';
import 'package:harkai/features/navigation/app_navigation_bar.dart';
import 'package:harkai/features/map/map_target_preview.dart';
import 'package:harkai/features/reports/map_report_sheet.dart';
import 'package:harkai/features/map/community_map.dart';
import 'package:harkai/features/map/map_target.dart';
import 'package:harkai/features/map/map_target_sheet.dart';
import 'package:harkai/features/community/district_chat.dart';
import 'package:harkai/features/help/support_directory.dart';
import 'package:harkai/features/help/support_place.dart';
import 'package:harkai/features/pets/pets_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  testWidgets('Android back returns to map and root stays open', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = AppController(
      ApiClient(
        transport: MockClient(
          (_) async => http.Response(
            jsonEncode({'items': [], 'categories': [], 'capabilities': {}}),
            200,
          ),
        ),
      ),
    );
    controller.loading = false;
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: MaterialApp(
          theme: appTheme(Brightness.dark),
          home: const AppShell(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(Drawer), findsNothing);
    expect(find.text('Alertas'), findsNothing);
    expect(find.text('Negocios'), findsOneWidget);
    expect(find.text('Chat'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(AppNavigationBar),
        matching: find.text('Mascotas'),
      ),
      findsOneWidget,
    );
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.text('Cuenta'), findsNothing);
    expect(find.byType(MapReportSheet), findsNothing);
    expect(
      tester.getSize(find.byType(CommunityMap)).height / 844,
      greaterThan(.85),
    );
    await tester.tap(find.text('Reportar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(MapReportSheet), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.tap(find.text('Comunidad').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(CommunityMap), findsNothing);
    await tester.tap(find.text('Chat del distrito'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(DistrictChat), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(CommunityMap), findsOneWidget);
    await tester.tap(find.text('Mascotas').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(PetsScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.tap(find.byTooltip('Ayuda'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.tap(find.text('Centros de ayuda cercanos'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(SupportDirectory), findsOneWidget);
    expect(find.byType(CommunityMap), findsNothing);
    const place = SupportPlace(
      id: 'test-center',
      name: 'Centro vecino',
      kind: 'health_center',
      address: 'Dirección',
      district: 'Jesús María',
      source: '',
      locationSource: '',
      reviewed: '',
      latitude: -12.04,
      longitude: -77.04,
    );
    tester
        .widget<SupportDirectory>(find.byType(SupportDirectory))
        .onMap(MapTarget.place(place));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(MapTargetPreview), findsOneWidget);
    expect(find.byType(MapTargetSheet), findsNothing);
    await tester.tap(find.text('Ver detalle'));
    await tester.pump();
    expect(find.byType(MapTargetSheet), findsOneWidget);
    expect(
      tester
          .widget<CommunityMap>(find.byType(CommunityMap))
          .supportPlaces
          .any((p) => p.id == place.id),
      true,
    );
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(AppShell), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('map requests every category and follows public result pages', (
    tester,
  ) async {
    final queries = <Uri>[];
    final controller = AppController(
      ApiClient(
        transport: MockClient((request) async {
          final uri = request.url;
          final next = uri.queryParameters['cursor'] == 'next-page';
          if (uri.path.endsWith('/incidents')) queries.add(uri);
          return http.Response(
            jsonEncode({
              'covered': true,
              'items': uri.path.endsWith('/incidents')
                  ? [
                      {
                        'id': next ? 'fire' : 'pet',
                        'type': next ? 'fire' : 'pet',
                        'description': 'Reporte de ejemplo',
                        'status': 'active',
                        'latitude': -12.0464,
                        'longitude': -77.0428,
                        'created_at': DateTime.now().toUtc().toIso8601String(),
                        'verified': false,
                      },
                    ]
                  : [],
              if (uri.path.endsWith('/incidents') && !next)
                'next_cursor': 'next-page',
            }),
            200,
          );
        }),
      ),
    )..loading = false;
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: const MaterialApp(home: AppShell()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    final map = tester.widget<CommunityMap>(find.byType(CommunityMap));
    expect(map.incidents.map((incident) => incident.type), ['pet', 'fire']);
    expect(queries.map((uri) => uri.queryParameters['cursor']), [
      null,
      'next-page',
    ]);
    expect(
      queries.every((uri) => !uri.queryParameters.containsKey('type')),
      true,
    );
    expect(find.text('Reporte de ejemplo'), findsNothing);
    map.onReport!(map.incidents.last);
    await tester.pump();
    expect(find.byType(MapTargetPreview), findsOneWidget);
    tester.widget<CommunityMap>(find.byType(CommunityMap)).onBackgroundTap!();
    await tester.pump();
    expect(find.byType(MapTargetPreview), findsNothing);
    final camera = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!
        .camera;
    const explored = LatLng(-8.1116, -79.0287);
    tester.widget<CommunityMap>(find.byType(CommunityMap)).onViewportChanged!(
      camera.withPosition(center: explored),
      true,
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(queries.last.queryParameters['lat'], '${explored.latitude}');
    expect(queries.last.queryParameters['lng'], '${explored.longitude}');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'the primary map draws every street vertex for a directory destination',
    (tester) async {
      const user = LatLng(-12.04, -77.04), target = LatLng(-12.041, -77.041);
      final api = ApiClient(
        transport: MockClient((request) async {
          expect(request.url.path, '/v1/geo/walk');
          return http.Response(
            jsonEncode({
              'geometry': {
                'coordinates': [
                  [-77.04, -12.04],
                  [-77.041, -12.04],
                  [-77.041, -12.041],
                ],
              },
              'distanceMeters': 220,
              'durationSeconds': 168,
            }),
            200,
          );
        }),
      );
      await tester.pumpWidget(
        AppScope(
          controller: AppController(api),
          child: const MaterialApp(
            home: CommunityMap(
              center: user,
              userPosition: user,
              target: target,
              initialZoom: 16,
              fullScreen: true,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      final layer = tester.widget<PolylineLayer>(find.byType(PolylineLayer));
      expect(layer.polylines, hasLength(2));
      for (final line in layer.polylines) {
        expect(line.points, [user, const LatLng(-12.04, -77.041), target]);
      }
      final tiles = tester.widgetList<TileLayer>(find.byType(TileLayer));
      expect(tiles.map((t) => t.maxNativeZoom), [12, 19]);
      expect(tiles.last.minZoom, 13);
      expect(find.text('220 m · 3 min a pie'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('background tap deselects while marker tap selects the point', (
    tester,
  ) async {
    int selected = 0, cleared = 0;
    final incident = Incident(
      id: '0123456789abcdef01234567',
      type: 'fire',
      description: 'Prueba',
      status: 'active',
      latitude: -12.04,
      longitude: -77.04,
      verified: false,
      createdAt: DateTime.now(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CommunityMap(
            center: const LatLng(-12.04, -77.04),
            incidents: [incident],
            onReport: (_) => selected++,
            onBackgroundTap: () => cleared++,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Incendio · No verificado'));
    await tester.pump();
    expect(selected, 1);
    expect(cleared, 0);
    await tester.tapAt(const Offset(30, 100));
    await tester.pump(const Duration(milliseconds: 350));
    expect(cleared, 1);
    await tester.pumpWidget(const SizedBox());
  });
  test('dark sheets and focused inputs stay in the navy palette', () {
    final theme = appTheme(Brightness.dark);
    expect(theme.bottomSheetTheme.backgroundColor, theme.colorScheme.surface);
    expect(theme.colorScheme.surfaceContainerLow, theme.colorScheme.surface);
    expect(
      theme.inputDecorationTheme.focusedBorder!.borderSide,
      BorderSide.none,
    );
  });
  testWidgets('initial GPS focus is applied when the map first becomes ready', (
    tester,
  ) async {
    const point = LatLng(-12.0464, -77.0428);
    await tester.pumpWidget(
      const MaterialApp(
        home: CommunityMap(center: point, userPosition: point, focusRequest: 1),
      ),
    );
    await tester.pump();
    final camera = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!
        .camera;
    expect(camera.zoom, 16.5);
    expect(camera.center.latitude, closeTo(point.latitude, .00001));
    expect(camera.center.longitude, closeTo(point.longitude, .00001));
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('location focus accounts for map overlays', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const point = LatLng(-12.0464, -77.0428);
    Widget map(int request) => MaterialApp(
      home: CommunityMap(
        center: point,
        userPosition: point,
        focusRequest: request,
        bottomObstruction: 350,
        topObstruction: 130,
      ),
    );
    await tester.pumpWidget(map(0));
    await tester.pump();
    await tester.pumpWidget(map(1));
    await tester.pump();
    final camera = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!
        .camera;
    expect(camera.zoom, 16.5);
    expect(camera.latLngToScreenOffset(point).dy, closeTo(290, 1));
    await tester.pumpWidget(const SizedBox());
  });
}
