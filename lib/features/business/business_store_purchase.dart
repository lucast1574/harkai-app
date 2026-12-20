import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../core/api_client.dart';
import '../../core/api_error.dart';

const businessListingProduct = 'harkai_map_listing_once';

String? get businessStorePlatform => switch (defaultTargetPlatform) {
  TargetPlatform.iOS => 'apple',
  TargetPlatform.android => 'google',
  _ => null,
};

class BusinessStorePurchase extends ChangeNotifier {
  BusinessStorePurchase({
    required this.api,
    required this.platform,
    required this.onDelivered,
  });

  final ApiClient api;
  final String platform;
  final Future<void> Function() onDelivered;
  final store = InAppPurchase.instance;
  StreamSubscription<void>? _subscription;
  ProductDetails? product;
  PurchaseDetails? _unconfirmed;
  String? message;
  bool busy = false;
  bool _disposed = false;

  Future<void> connect() async {
    _subscription ??= store.purchaseStream
        .asyncMap(_receive)
        .listen(
          (_) {},
          onError: (Object error) {
            _update('No pudimos recibir la confirmación de la tienda.');
          },
        );
    try {
      if (!await store.isAvailable()) {
        _update('La tienda no está disponible en este dispositivo.');
        return;
      }
      final response = await store.queryProductDetails({
        businessListingProduct,
      });
      product = response.productDetails.firstOrNull;
      if (product == null) {
        _update('El precio no está disponible por ahora.');
      } else {
        _update(null, processing: busy);
      }
      // On Android this queries owned purchases. On iOS StoreKit replays
      // unfinished transactions on the purchase stream.
      if (!_disposed && platform == 'google') await store.restorePurchases();
    } catch (_) {
      _update('No pudimos consultar el precio de la tienda.');
    }
  }

  Future<void> buy(String businessID) async {
    final listing = product;
    if (listing == null || busy || _unconfirmed != null) return;
    _update('Abriendo la tienda…', processing: true);
    try {
      final checkout = await api.request(
        'POST',
        'me/businesses/$businessID/store-checkout',
        body: {'platform': platform},
      );
      if (_disposed) return;
      final started = await store.buyConsumable(
        purchaseParam: PurchaseParam(
          productDetails: listing,
          applicationUserName: checkout['checkout_token'] as String,
        ),
        // Play consumption is done by the backend after it grants access.
        autoConsume: platform == 'apple',
      );
      if (!started) _update('No pudimos abrir la compra. Intenta de nuevo.');
    } on ApiException catch (e) {
      _update(
        e.status == 409
            ? 'Actualiza el negocio o retoma el pago en el canal donde lo iniciaste.'
            : 'No pudimos preparar la compra. Intenta de nuevo.',
      );
    } catch (_) {
      _update('No pudimos abrir la compra. Intenta de nuevo.');
    }
  }

  bool get canRetry => _unconfirmed != null && !busy;
  bool get canBuy => product != null && !busy && _unconfirmed == null;

  Future<void> retry() async {
    final purchase = _unconfirmed;
    if (purchase != null && !busy) await _deliver(purchase);
  }

  Future<void> _receive(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (_disposed || purchase.productID != businessListingProduct) continue;
      switch (purchase.status) {
        case PurchaseStatus.pending:
          _update('La tienda está confirmando el pago.', processing: true);
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _deliver(purchase);
        case PurchaseStatus.canceled:
          _update('Compra cancelada.');
        case PurchaseStatus.error:
          _update('La tienda no pudo completar la compra.');
      }
    }
  }

  Future<void> _deliver(PurchaseDetails purchase) async {
    final proof = platform == 'apple'
        ? purchase.purchaseID
        : purchase.verificationData.serverVerificationData;
    _unconfirmed = purchase;
    _update('Verificando el pago…', processing: true);
    try {
      final point = await api.request(
        'POST',
        'me/business-purchases/finish',
        body: {'platform': platform, 'proof': proof},
      );
      if (platform == 'apple' && purchase.pendingCompletePurchase) {
        await store.completePurchase(purchase);
      }
      _unconfirmed = null;
      if (!_disposed) await onDelivered();
      _update(
        point['billing_status'] == 'active'
            ? 'Pago confirmado.'
            : 'La tienda reembolsó este pago.',
      );
    } catch (_) {
      _update('El pago sigue por confirmar. Reintenta la verificación.');
    }
  }

  void _update(String? status, {bool processing = false}) {
    if (_disposed) return;
    busy = processing;
    message = status;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
