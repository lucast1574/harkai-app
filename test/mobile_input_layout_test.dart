import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harkai/core/theme.dart';
import 'package:harkai/shared/widgets.dart';
import 'package:harkai/shared/keyboard_exit.dart';
import 'package:harkai/features/business/business_editor.dart';
import 'package:harkai/features/business/business_point.dart';
import 'package:harkai/features/community/district_chat_composer.dart';

void main() {
  testWidgets('Listo and tapping outside preserve ordinary and search text', (
    tester,
  ) async {
    final name = TextEditingController();
    addTearDown(name.dispose);
    var search = '';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const Text('Fuera del campo'),
              AppField(label: 'Nombre', controller: name),
              AppSearchField(
                hint: 'Buscar',
                onChanged: (value) => search = value,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextFormField), 'Valeria');
    await tester.pump();
    await tester.tap(find.byTooltip('Listo'));
    await tester.pump();
    expect(tester.testTextInput.isVisible, false);
    expect(name.text, 'Valeria');

    final searchField = find.widgetWithText(TextField, 'Buscar');
    await tester.enterText(searchField, 'San Borja');
    await tester.tap(find.text('Fuera del campo'));
    await tester.pump();
    expect(tester.testTextInput.isVisible, false);
    expect(search, 'San Borja');
    expect(find.text('San Borja'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'small-screen inputs remain reachable with large text: $brightness',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        final text = TextEditingController();
        final focus = FocusNode();
        Widget app(Widget home) => MaterialApp(
          theme: appTheme(brightness),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: home,
        );
        await tester.pumpWidget(
          app(
            Scaffold(
              appBar: AppBar(title: const Text('Conversación')),
              body: Column(
                children: [
                  const Expanded(
                    child: SingleChildScrollView(
                      child: Text('Mensaje original'),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: DistrictChatComposer(
                      controller: text,
                      focusNode: focus,
                      sending: false,
                      onSend: () {},
                      onChanged: () {},
                      inThread: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.enterText(
          find.byType(TextField),
          'Primera línea\nSegunda línea\nTercera línea\nCuarta línea',
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Listo'));
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isFalse);
        await tester.pumpWidget(
          app(
            BusinessEditor(
              point: const BusinessPoint({
                'id': '123456789012345678901234',
                'name': '',
                'description': '',
                'kind': 'restaurant',
                'latitude': -12.0,
                'longitude': -77.0,
                'payment_mode': 'one_time',
                'billing_status': 'active',
                'paid_at': '2026-11-01T00:00:00Z',
              }),
            ),
          ),
        );
        await tester.enterText(
          find.byKey(const ValueKey('business-name')),
          'Mi negocio',
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Listo'));
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isFalse);
        await tester.pumpWidget(const SizedBox.shrink());
        text.dispose();
        focus.dispose();
      },
    );
  }
}
