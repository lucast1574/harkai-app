import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';

import '../../core/api_client.dart';

const _scheme = 'com.lucast.harkai.auth';

Future<({String ticket, String verifier})?> appleSignIn(ApiClient api) async {
  final random = Random.secure();
  final verifier = base64Url
      .encode(List.generate(32, (_) => random.nextInt(256)))
      .replaceAll('=', '');
  final challenge = base64Url
      .encode(sha256.convert(utf8.encode(verifier)).bytes)
      .replaceAll('=', '');
  final start = await api.request(
    'POST',
    'auth/apple/start',
    body: {'client': 'mobile', 'challenge': challenge},
    authenticated: false,
  );
  final target = Uri.tryParse(start['url'] as String? ?? '');
  if (target?.scheme != 'https' || target?.host != 'appleid.apple.com') {
    throw StateError('No se pudo iniciar sesión con Apple.');
  }
  try {
    final result = Uri.parse(
      await FlutterWebAuth2.authenticate(
        url: target.toString(),
        callbackUrlScheme: _scheme,
        options: const FlutterWebAuth2Options(preferEphemeral: true),
      ),
    );
    if (result.scheme != _scheme || result.host != 'apple') {
      throw StateError('Apple devolvió una respuesta inválida.');
    }
    if (result.queryParameters['apple_error'] == 'cancelled') return null;
    final ticket = result.queryParameters['apple_ticket'];
    if (ticket == null) {
      throw StateError('No se pudo iniciar sesión con Apple.');
    }
    return (ticket: ticket, verifier: verifier);
  } on PlatformException catch (error) {
    if (error.code == 'CANCELED') return null;
    rethrow;
  }
}
