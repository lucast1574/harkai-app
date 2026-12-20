import 'package:flutter/material.dart';
import '../../core/app_scope.dart';
import '../../shared/widgets.dart';
import '../location/location_service.dart';
import '../auth/login_screen.dart';
import '../map/map_target.dart';
import 'business_point.dart';
import 'business_editor.dart';
import 'business_promotion.dart';
import 'business_store_purchase.dart';

class BusinessDirectory extends StatefulWidget {
  final bool own;
  final ValueChanged<MapTarget>? onMap;
  const BusinessDirectory({super.key, this.own = false, this.onMap});
  @override
  State<BusinessDirectory> createState() => _BusinessDirectoryState();
}

class _BusinessDirectoryState extends State<BusinessDirectory> {
  List<BusinessPoint> items = [];
  String? error, cursor;
  bool busy = false, started = false;
  String? loadedOwner;
  BusinessStorePurchase? purchase;

  void syncPurchase(String? owner) {
    final app = AppScope.of(context);
    final platform = businessStorePlatform;
    final available =
        widget.own &&
        owner != null &&
        platform != null &&
        app.capabilities['business_${platform}_payments'] == true;
    if (!available || loadedOwner != owner) {
      purchase?.dispose();
      purchase = null;
    }
    if (available && purchase == null) {
      purchase = BusinessStorePurchase(
        api: app.api,
        platform: platform,
        onDelivered: load,
      )..addListener(purchaseChanged);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) purchase?.connect();
      });
    }
  }

  void purchaseChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    purchase?.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final owner = AppScope.of(context).account?.id;
    final hadPurchase = purchase != null;
    syncPurchase(owner);
    if (!started ||
        (widget.own &&
            (loadedOwner != owner || hadPurchase != (purchase != null)))) {
      started = true;
      loadedOwner = owner;
      items = [];
      cursor = null;
      Future.microtask(load);
    }
  }

  Future<void> load({bool more = false}) async {
    if (widget.own && AppScope.of(context).account == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final api = AppScope.of(context).api;
      String path = 'me/businesses?limit=50';
      if (!widget.own) {
        final p = await currentLocation();
        path =
            'businesses?lat=${p.latitude}&lng=${p.longitude}&radius_meters=10000&limit=50';
      }
      if (more && cursor != null) path += '&cursor=$cursor';
      final page = await api.request('GET', path, authenticated: widget.own);
      if (mounted) {
        setState(() {
          final next = (page['items'] as List)
              .map((p) => BusinessPoint(p as Map<String, dynamic>))
              .where((p) => !widget.own || purchase != null || p.hasAccess)
              .toList();
          items = more ? [...items, ...next] : next;
          cursor = page['next_cursor'] as String?;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit([BusinessPoint? point]) async {
    if (purchase == null && point?.hasAccess != true) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BusinessEditor(point: point)),
    );
    if (mounted) await load();
  }

  Future<void> manageBusiness() async {
    final app = AppScope.of(context);
    if (app.account == null) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
    if (!mounted || app.account == null) return;
    if (widget.own) {
      await load();
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Mis negocios')),
          body: const BusinessDirectory(own: true),
        ),
      ),
    );
    if (mounted) await load();
  }

  Future<void> toggle(BusinessPoint p) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await AppScope.of(context).api.request(
        'PATCH',
        'me/businesses/${p.id}/enabled',
        body: {'enabled': !p.enabled},
      );
      if (mounted) await load();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.own && AppScope.of(context).account == null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 24),
          const Align(
            alignment: Alignment.centerLeft,
            child: Icon(Icons.storefront_outlined, size: 48),
          ),
          const SizedBox(height: 24),
          Text(
            'Tu negocio, cerca de los vecinos',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          const Text(
            'Ingresa para ver y administrar los negocios asociados a tu cuenta.',
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: manageBusiness,
            child: const Text('Ingresar a mis negocios'),
          ),
        ],
      );
    }
    final checkout = purchase;
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            widget.own ? 'Mis negocios' : 'Negocios del barrio',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            widget.own
                ? checkout == null
                      ? 'Administra tus negocios con acceso vigente: actualiza sus datos, ofertas y disponibilidad.'
                      : 'Envía un negocio a revisión y publícalo en el mapa con un pago único.'
                : 'Descubre negocios de tu zona y consulta los tuyos.',
          ),
          const SizedBox(height: 16),
          if (checkout != null) ...[
            FilledButton.icon(
              onPressed: busy || checkout.busy ? null : () => edit(),
              icon: const Icon(Icons.add_business_outlined),
              label: const Text('Añadir negocio'),
            ),
            const SizedBox(height: 16),
            if (checkout.message case final message?) MessageCard(message),
            if (checkout.canRetry)
              TextButton(
                onPressed: checkout.retry,
                child: const Text('Reintentar verificación'),
              ),
          ],
          if (!widget.own)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: const Icon(Icons.add_business_outlined),
                  title: const Text('Mis negocios'),
                  subtitle: const Text('Consulta y administra tus negocios'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: manageBusiness,
                ),
              ),
            ),
          if (error != null) MessageCard(error!, error: true, onRetry: load),
          if (busy) const LinearProgressIndicator(),
          for (final p in items)
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.storefront_outlined),
                    title: Text(p.name),
                    subtitle: Text(
                      widget.own
                          ? '${businessStates[p.data['moderation']] ?? p.data['moderation']} · ${p.accessLabel}'
                          : '${businessKinds[p.data['kind']] ?? 'Negocio'} · Promocionado',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => widget.own
                        ? edit(p)
                        : widget.onMap?.call(MapTarget.business(p)),
                  ),
                  if (checkout != null && p.canPurchase)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: checkout.product == null
                          ? TextButton(
                              onPressed: checkout.busy
                                  ? null
                                  : checkout.connect,
                              child: const Text('Consultar precio'),
                            )
                          : FilledButton(
                              onPressed: checkout.canBuy && !busy
                                  ? () => checkout.buy(p.id)
                                  : null,
                              child: Text(
                                'Publicar · ${checkout.product!.price}',
                              ),
                            ),
                    ),
                  if (widget.own && p.hasAccess)
                    TextButton.icon(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BusinessPromotion(point: p),
                          ),
                        );
                        if (mounted) await load();
                      },
                      icon: const Icon(Icons.local_offer_outlined),
                      label: const Text('Oferta y código de descuento'),
                    ),
                  if (widget.own && p.hasAccess)
                    SwitchListTile(
                      title: Text(
                        p.enabled ? 'Punto habilitado' : 'Punto pausado',
                      ),
                      subtitle: const Text(
                        'Los cambios se revisan antes de mostrarse en el mapa. Puedes pausar tu negocio cuando quieras.',
                      ),
                      value: p.enabled,
                      onChanged: busy ? null : (_) => toggle(p),
                    ),
                ],
              ),
            ),
          if (!busy && items.isEmpty && error == null)
            MessageCard(
              widget.own
                  ? checkout == null
                        ? 'No tienes negocios con acceso vigente asociados a esta cuenta.'
                        : 'Todavía no tienes negocios registrados.'
                  : 'No hay negocios promocionados en esta zona.',
            ),
          if (cursor != null)
            TextButton(
              onPressed: busy ? null : () => load(more: true),
              child: const Text('Ver más'),
            ),
        ],
      ),
    );
  }
}
