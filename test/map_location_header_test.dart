import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harkai/core/theme.dart';
import 'package:harkai/features/map/map_location_header.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('compact map header keeps brand and shortcuts in $brightness', (
      tester,
    ) async {
      final visits = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(brightness),
          home: Scaffold(
            body: SizedBox(
              width: 320,
              child: MapLocationHeader(
                hasPosition: true,
                district: 'San Borja',
                province: 'Lima',
                onExplore: () => visits.add('district'),
                onHelp: () => visits.add('help'),
                onProfile: () => visits.add('profile'),
              ),
            ),
          ),
        ),
      );
      expect(find.text('San Borja, Lima'), findsOneWidget);
      expect(find.text('harkai.', findRichText: true), findsOneWidget);
      await tester.tap(find.text('San Borja, Lima'));
      await tester.tap(find.byTooltip('Ayuda'));
      await tester.tap(find.byTooltip('Mi cuenta'));
      expect(visits, ['district', 'help', 'profile']);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('unresolved GPS never invents a district', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MapLocationHeader(hasPosition: false)),
      ),
    );
    expect(find.text('Explorar zona'), findsOneWidget);
    expect(find.text('Lima'), findsNothing);
  });
}
