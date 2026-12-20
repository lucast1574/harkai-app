import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/theme.dart';
import '../../shared/harkai_wordmark.dart';
import '../../shared/widgets.dart';
import 'apple_login.dart';
import 'google_login.dart';

enum _LoginMethod { email, google, apple }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  bool register = false;
  _LoginMethod? pending;
  String? error;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  void switchMode() {
    FocusScope.of(context).unfocus();
    setState(() {
      register = !register;
      error = null;
    });
    form.currentState?.clearError();
  }

  Future<void> submit(_LoginMethod method) async {
    if (pending != null) return;
    FocusScope.of(context).unfocus();
    if (method == _LoginMethod.email && !form.currentState!.validate()) return;

    setState(() {
      pending = method;
      error = null;
    });
    final app = AppScope.of(context);
    try {
      switch (method) {
        case _LoginMethod.google:
          String? photo;
          final token = await googleIdentityToken(
            onPhoto: (value) => photo = value,
          );
          await app.exchangeGoogle(token, photoUrl: photo);
        case _LoginMethod.apple:
          final credential = await appleSignIn(app.api);
          if (!mounted) return;
          if (credential == null) {
            setState(() => pending = null);
            return;
          }
          await app.exchangeApple(credential.ticket, credential.verifier);
        case _LoginMethod.email:
          await app.login(
            email: email.text.trim(),
            password: password.text,
            name: register ? name.text.trim() : null,
          );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          pending = null;
          error = e.toString();
        });
      }
      return;
    }

    if (!mounted) return;
    setState(() => pending = null);
    // Allow PopScope to register that the completed route can close.
    await WidgetsBinding.instance.endOfFrame;
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context, true);
    }
  }

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Escribe tu contraseña.';
    if (register) {
      final bytes = utf8.encode(value).length;
      if (bytes < 12 || bytes > 72) {
        return 'Usa una contraseña de 12 a 72 bytes.';
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final busy = pending != null;
    final googleAvailable =
        AppScope.of(context).capabilities['google_auth'] == true;
    final appleAvailable =
        AppScope.of(context).capabilities['apple_auth'] == true;
    final socialButtonStyle = OutlinedButton.styleFrom(
      foregroundColor: colors.onSurface,
      side: BorderSide(color: colors.onSurfaceVariant.withValues(alpha: 0.4)),
    );

    return PopScope(
      canPop: !busy,
      child: Scaffold(
        backgroundColor: theme.brightness == Brightness.dark
            ? navy
            : colors.surface,
        appBar: AppBar(
          backgroundColor: navy,
          scrolledUnderElevation: 0,
          foregroundColor: brandText,
          automaticallyImplyLeading: false,
          excludeHeaderSemantics: true,
          title: TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: brandText),
            onPressed: busy ? null : () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
            label: const Text('Volver'),
          ),
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 24),
              child: Row(
                children: [
                  Image.asset('assets/images/logo.png', width: 28, height: 28),
                  const SizedBox(width: 8),
                  const HarkaiWordmark(size: 24),
                ],
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 416),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        register ? 'Crea tu cuenta' : 'Inicia sesión',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Para publicar reportes y conversar con tus vecinos.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (googleAvailable)
                      OutlinedButton.icon(
                        style: socialButtonStyle,
                        onPressed: busy
                            ? null
                            : () => submit(_LoginMethod.google),
                        icon: Image.asset(
                          'assets/images/google_logo.png',
                          width: 20,
                          height: 20,
                        ),
                        label: Text(
                          pending == _LoginMethod.google
                              ? 'Conectando con Google…'
                              : 'Continuar con Google',
                        ),
                      ),
                    if (googleAvailable && appleAvailable)
                      const SizedBox(height: 12),
                    if (appleAvailable)
                      OutlinedButton.icon(
                        style: socialButtonStyle,
                        onPressed: busy
                            ? null
                            : () => submit(_LoginMethod.apple),
                        icon: const Icon(Icons.apple, size: 22),
                        label: Text(
                          pending == _LoginMethod.apple
                              ? 'Conectando con Apple…'
                              : 'Continuar con Apple',
                        ),
                      ),
                    if (googleAvailable || appleAvailable)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'O continúa con correo',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    Form(
                      key: form,
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (register)
                              AppField(
                                key: const ValueKey('name'),
                                label: 'Tu nombre',
                                controller: name,
                                enabled: !busy,
                                capitalization: TextCapitalization.words,
                                autofillHints: const [AutofillHints.name],
                                maxLength: 80,
                                validator: (value) =>
                                    (value?.trim().length ?? 0) < 2
                                    ? 'Escribe al menos dos caracteres.'
                                    : null,
                              ),
                            AppField(
                              key: const ValueKey('email'),
                              label: 'Correo electrónico',
                              controller: email,
                              enabled: !busy,
                              keyboard: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              validator: (value) =>
                                  RegExp(
                                    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                  ).hasMatch(value?.trim() ?? '')
                                  ? null
                                  : 'Revisa tu correo.',
                            ),
                            AppField(
                              key: const ValueKey('password'),
                              label: 'Contraseña',
                              controller: password,
                              enabled: !busy,
                              obscure: true,
                              autofillHints: [
                                register
                                    ? AutofillHints.newPassword
                                    : AutofillHints.password,
                              ],
                              validator: validatePassword,
                            ),
                            if (error case final message?)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    message,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colors.error,
                                    ),
                                  ),
                                ),
                              ),
                            FilledButton(
                              onPressed: busy
                                  ? null
                                  : () => submit(_LoginMethod.email),
                              child: Text(
                                pending == _LoginMethod.email
                                    ? (register
                                          ? 'Creando cuenta…'
                                          : 'Ingresando…')
                                    : (register ? 'Crear cuenta' : 'Ingresar'),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: TextButton(
                        onPressed: busy ? null : switchMode,
                        child: Text(
                          register ? 'Ya tengo una cuenta' : 'Crear una cuenta',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
