import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:harkai/core/api_client.dart';
import 'package:harkai/core/app_controller.dart';
import 'package:harkai/core/app_scope.dart';
import 'package:harkai/core/models.dart';
import 'package:harkai/core/theme.dart';
import 'package:harkai/features/account/profile_screen.dart';
import 'package:harkai/features/auth/login_screen.dart';

const user = {
  'id': 'user',
  'name': 'Lucas Santillan',
  'email': 'lucas@example.com',
  'role': 'neighbor',
  'preferences': {
    'notifications': 'all',
    'radius_meters': 500,
    'language': 'es',
    'theme': 'dark',
  },
};
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  test(
    'relaunch restores cached identity even when metadata and network fail',
    () async {
      final saved = ApiClient();
      await saved.save({
        'access_token': 'old',
        'refresh_token': 'initial',
        'user': user,
      });
      final api = ApiClient(
        transport: MockClient(
          (_) async => throw http.ClientException('offline'),
        ),
      );
      final app = AppController(api);
      await app.restoreSession();
      expect(app.account?.id, 'user');
      expect(await app.initialize(), false);
      expect(app.account?.id, 'user');
      expect(api.hasSession, true);
    },
  );
  test('successful account lookup persists the latest profile', () async {
    final api = ApiClient(
      transport: MockClient(
        (request) async => http.Response(jsonEncode(user), 200),
      ),
    );
    await api.save({'access_token': 'token', 'refresh_token': 'refresh'});
    await AppController(api).reloadAccount();
    final reopened = ApiClient();
    await reopened.restore();
    expect(reopened.savedAccount?['name'], 'Lucas Santillan');
  });
  testWidgets('successful login closes without pressing back', (tester) async {
    final app = AppController(
      ApiClient(
        transport: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'access_token': 'token',
              'refresh_token': 'refresh',
              'user': user,
            }),
            200,
          ),
        ),
      ),
    );
    bool? result;
    await tester.pumpWidget(
      AppScope(
        controller: app,
        child: MaterialApp(
          theme: appTheme(Brightness.dark),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
                child: const Text('Abrir login'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir login'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'lucas@example.com',
    );
    await tester.enterText(find.byType(TextFormField).last, 'password');
    await tester.ensureVisible(find.text('Ingresar'));
    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsNothing);
    expect(result, true);
    expect(app.account?.id, 'user');
    expect(tester.takeException(), isNull);
  });
  testWidgets('login keeps the form and restores access after an error', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    final app = AppController(
      ApiClient(transport: MockClient((_) => pending.future)),
    );
    await tester.pumpWidget(
      AppScope(
        controller: app,
        child: MaterialApp(
          theme: appTheme(Brightness.dark),
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.enterText(
      find.byType(TextFormField).first,
      'lucas@example.com',
    );
    await tester.enterText(find.byType(TextFormField).last, 'password');
    await tester.ensureVisible(find.text('Ingresar'));
    await tester.tap(find.text('Ingresar'));
    await tester.pump();
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('Ingresando…'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField).first).enabled,
      isFalse,
    );
    pending.complete(http.Response('{"error":{"code":"unauthorized"}}', 401));
    await tester.pumpAndSettle();
    final emailField = tester.widget<TextFormField>(
      find.byType(TextFormField).first,
    );
    expect(emailField.enabled, isTrue);
    expect(emailField.controller?.text, 'lucas@example.com');
    expect(tester.takeException(), isNull);
  });
  testWidgets('Google is listed before Apple and email', (tester) async {
    final app = AppController(ApiClient());
    app.capabilities.addAll({'google_auth': true, 'apple_auth': true});
    await tester.pumpWidget(
      AppScope(
        controller: app,
        child: MaterialApp(
          theme: appTheme(Brightness.dark),
          home: const LoginScreen(),
        ),
      ),
    );
    final google = tester.getTopLeft(find.text('Continuar con Google'));
    final apple = tester.getTopLeft(find.text('Continuar con Apple'));
    final email = tester.getTopLeft(find.byType(TextFormField).first);
    expect(google.dy, lessThan(apple.dy));
    expect(apple.dy, lessThan(email.dy));
  });
  testWidgets(
    'registration keeps the keyboard exit reachable on a small phone',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        AppScope(
          controller: AppController(ApiClient()),
          child: MaterialApp(
            theme: appTheme(Brightness.light),
            home: const LoginScreen(),
          ),
        ),
      );
      final createAccount = find.text('Crear una cuenta');
      await tester.ensureVisible(createAccount);
      await tester.tap(createAccount);
      await tester.pumpAndSettle();
      final password = find.byType(TextFormField).last;
      await tester.enterText(password, 'una frase larga');
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final done = find.byTooltip('Listo');
      await tester.ensureVisible(done);
      await tester.tap(done);
      await tester.pumpAndSettle();
      expect(done, findsNothing);
      expect(
        tester.widget<TextFormField>(password).controller?.text,
        'una frase larga',
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'profile keeps personal details collapsed and compact settings visible',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = AppController(ApiClient())..account = Account.fromJson(user);
      await tester.pumpWidget(
        AppScope(
          controller: app,
          child: MaterialApp(
            theme: appTheme(Brightness.dark),
            home: RepaintBoundary(
              child: Scaffold(
                appBar: AppBar(title: const Text('Mi cuenta')),
                body: const ProfileScreen(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Apariencia'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Radio personalizado (100 a 10000 m)'), findsNothing);
      await tester.tap(find.text('Datos personales'));
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
