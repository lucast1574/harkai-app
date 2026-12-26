import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/app_scope.dart';
import '../location/location_service.dart';
import 'device_permissions.dart';
import 'alert_location.dart';

class NotificationPermissions extends StatefulWidget {
  const NotificationPermissions({super.key});
  @override
  State<NotificationPermissions> createState() =>
      _NotificationPermissionsState();
}

class _NotificationPermissionsState extends State<NotificationPermissions>
    with WidgetsBindingObserver {
  DevicePermissions? permissions;
  bool busy = false, initialized = false;
  String? error;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!initialized) {
      initialized = true;
      load();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !busy) load();
  }

  Future<void> load({bool activate = false}) async {
    try {
      final status = await DevicePermissions.read();
      if (!mounted) return;
      permissions = status;
      error = null;
      final app = AppScope.of(context);
      if (!status.ready || app.account == null) return;
      final alerts = app.notifications;
      if (alerts.enabled) {
        if (!activate) {
          await alerts.tracking.start();
          return;
        }
        if (!await alerts.restore()) throw StateError('registration failed');
        return;
      }
      if (status.whileInUse && !activate) return;
      final owner = app.account?.id;
      final position = await currentLocation(interactive: false);
      if (!mounted || app.account?.id != owner) return;
      if (!await alerts.activate(position.latitude, position.longitude)) {
        throw StateError('registration failed');
      }
    } catch (_) {
      error =
          'No se pudo confirmar el registro de alertas. Revisa tu conexión y vuelve a intentarlo.';
    } finally {
      if (mounted) setState(() {});
    }
  }

  Future<void> configure() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      var status = await DevicePermissions.read();
      if (!status.notifications) {
        await FirebaseMessaging.instance.requestPermission();
      }
      var location = await Geolocator.checkPermission();
      if (location == LocationPermission.denied) {
        location = await Geolocator.requestPermission();
      }
      status = await DevicePermissions.read();
      if (!status.gps) {
        await DevicePermissions.open('locationSettings');
      } else if (!status.locationAllowed) {
        await DevicePermissions.open('appSettings');
      } else if (!status.notifications) {
        await DevicePermissions.open('notificationSettings');
      } else {
        await load(activate: true);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Abre los ajustes del teléfono y revisa los permisos de Harkai.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String alertStatus(
    bool signedIn,
    bool ios,
    bool registered,
    AlertLocation tracking,
  ) {
    if (!signedIn) return 'Inicia sesión para recibir avisos por proximidad.';
    if (ios && !registered) {
      return 'Toca «Activar alertas» para registrar este iPhone.';
    }
    if (tracking.error != null) return tracking.error!;
    final sync = tracking.lastSync;
    if (tracking.running &&
        sync != null &&
        DateTime.now().difference(sync) < const Duration(minutes: 3)) {
      return 'Tu ubicación se está actualizando para recibir avisos cercanos.';
    }
    return 'Esperando una ubicación precisa para actualizar tu zona.';
  }

  Widget setting(
    IconData icon,
    String title,
    String description,
    bool enabled,
    String destination,
  ) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(
      icon,
      color: enabled
          ? Theme.of(context).colorScheme.primary
          : Theme.of(context).colorScheme.onSurfaceVariant,
    ),
    title: Text(
      title,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    ),
    subtitle: Text(
      enabled ? 'Configurado' : description,
      style: const TextStyle(fontSize: 12),
    ),
    trailing: Icon(
      enabled
          ? Icons.check_circle_outline_rounded
          : Icons.chevron_right_rounded,
      size: 21,
    ),
    onTap: busy
        ? null
        : () async {
            setState(() => busy = true);
            try {
              await DevicePermissions.open(destination);
              await load();
            } catch (_) {
              if (mounted) setState(() => error = 'No se pudo abrir Ajustes.');
            } finally {
              if (mounted) setState(() => busy = false);
            }
          },
  );
  @override
  Widget build(BuildContext context) {
    final p = permissions;
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final registered = AppScope.of(context).notifications.enabled;
    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        MediaQuery.paddingOf(context).bottom + 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Tu zona, también en segundo plano',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Text(
            ios
                ? 'Harkai envía tu ubicación precisa para avisarte de reportes y promociones cercanas. Con «Al usar la app» recibirás alertas de tu última zona. Elige «Siempre» si quieres actualizarla también en segundo plano.'
                : 'Harkai recopila tu ubicación precisa y la envía a sus servidores para avisarte de riesgos y eventos cercanos, y mostrarte promociones de negocios según tu cercanía. Esto funciona también en segundo plano, cuando no estás usando la app o tienes la pantalla bloqueada. Android mostrará un aviso mientras se actualiza tu zona. Puedes desactivar estos permisos en los ajustes del teléfono.',
            style: const TextStyle(fontSize: 13, height: 1.45),
          ),
          const SizedBox(height: 10),
          Text(
            ios
                ? 'En Ajustes → Apps → Harkai, permite las notificaciones y la ubicación exacta.'
                : 'En Ajustes → Permisos → Ubicación, elige «Permitir siempre» y activa «Usar ubicación precisa».',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          AnimatedBuilder(
            animation: AppScope.of(context).notifications.tracking,
            builder: (context, _) {
              final app = AppScope.of(context);
              final tracking = app.notifications.tracking;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  alertStatus(app.account != null, ios, registered, tracking),
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              );
            },
          ),
          if (p == null)
            const Padding(
              padding: EdgeInsets.all(20),
              child: LinearProgressIndicator(),
            )
          else ...[
            setting(
              Icons.location_on_outlined,
              'Ubicación precisa',
              'Necesaria para avisarte al acercarte',
              p.precise,
              'appSettings',
            ),
            setting(
              Icons.route_outlined,
              'Ubicación todo el tiempo',
              ios
                  ? 'Opcional para actualizar tu zona con la app cerrada'
                  : 'Elige «Permitir siempre» en Android',
              p.background,
              'appSettings',
            ),
            setting(
              Icons.notifications_active_outlined,
              'Notificaciones',
              'Permite los avisos de Harkai',
              p.notifications,
              'notificationSettings',
            ),
            if (!p.gps)
              setting(
                Icons.gps_off_rounded,
                'Ubicación del teléfono',
                'Activa el GPS',
                false,
                'locationSettings',
              ),
            setting(
              Icons.photo_camera_outlined,
              'Cámara',
              'Se solicita al tomar la foto de un reporte',
              p.camera,
              'requestCamera',
            ),
            setting(
              Icons.mic_none_rounded,
              'Micrófono',
              'Se solicita al describir un reporte con tu voz',
              p.microphone,
              'requestMicrophone',
            ),
            if (!ios)
              setting(
                Icons.battery_saver_outlined,
                'Uso de batería en segundo plano',
                'Recomendado: permite Harkai sin restricciones',
                p.batteryUnrestricted,
                'batterySettings',
              ),
          ],
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: busy ? null : configure,
              child: Text(
                busy
                    ? 'Comprobando…'
                    : ios && !registered
                    ? 'Activar alertas'
                    : p?.ready == true
                    ? 'Comprobar seguimiento'
                    : 'Configurar permisos',
              ),
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Permisos del teléfono')),
      body: content,
    );
  }
}
