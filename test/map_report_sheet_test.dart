import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harkai/features/reports/map_report_sheet.dart';

void main() {
  testWidgets(
    'report shortcuts fit a short screen and return the selected type',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 340);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? selection;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  selection = await showModalBottomSheet<String>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => const MapReportSheet(),
                  );
                },
                child: const Text('Reportar'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Reportar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Mascota'));
      await tester.tap(find.text('Mascota'));
      await tester.pumpAndSettle();
      expect(selection, 'pet');
      expect(find.byType(MapReportSheet), findsNothing);
    },
  );
}
