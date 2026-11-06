import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// What is sold on Google Play; [productId] is the in-app product id in the Play Console.
/// Premium unlocks voice commands and removes the free version's team and player limits.
enum PaidFeature {
  premium('premium');

  const PaidFeature(this.productId);
  final String productId;

  static PaidFeature? byProductId(String id) =>
      values.where((f) => f.productId == id).firstOrNull;
}

/// Test builds (`--dart-define=FAKE_BILLING=true`) have every paid feature on.
/// Release builds for the Play Store must not set it.
const fakeBilling = bool.fromEnvironment('FAKE_BILLING');

/// Which paid features the signed-in user has. Users can't switch them on in the app.
///
/// A feature is on when it was bought on Google Play with the phone's Play account,
/// granted in Firestore at `entitlements/{uid}` (`{premium: true}`, which only the
/// Firebase console or a server can write), or this is a test build.
class Entitlements extends ChangeNotifier {
  Entitlements(this._uid);

  /// Nothing unlocked: data kept on this device only.
  Entitlements.none() : _uid = null;

  final String? _uid;
  final _granted = <PaidFeature>{};
  final _owned = <PaidFeature>{};
  final _subscriptions = <StreamSubscription<Object?>>[];
  bool _closed = false;

  bool has(PaidFeature feature) =>
      fakeBilling || _granted.contains(feature) || _owned.contains(feature);

  Future<void> start() async {
    final uid = _uid;
    if (uid == null) return;
    _subscriptions.add(FirebaseFirestore.instance
        .collection('entitlements')
        .doc(uid)
        .snapshots()
        .listen((doc) {
      _granted
        ..clear()
        ..addAll(PaidFeature.values.where((f) => doc.data()?[f.name] == true));
      _notify();
    }, onError: (Object e) => debugPrint('Granted features unavailable: $e')));

    if (fakeBilling || kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final store = InAppPurchase.instance;
    _subscriptions.add(store.purchaseStream.listen(_onPurchases,
        onError: (Object e) => debugPrint('Google Play purchase updates failed: $e')));
    try {
      // Owned purchases arrive on purchaseStream as "restored".
      if (await store.isAvailable()) await store.restorePurchases();
    } catch (e) {
      debugPrint('Google Play billing unavailable: $e');
    }
  }

  void _onPurchases(List<PurchaseDetails> purchases) {
    for (final p in purchases) {
      final feature = PaidFeature.byProductId(p.productID);
      if (feature != null &&
          (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored)) {
        _owned.add(feature);
      }
      // Google Play refunds purchases that aren't acknowledged within three days.
      if (p.pendingCompletePurchase) unawaited(InAppPurchase.instance.completePurchase(p));
    }
    _notify();
  }

  void _notify() {
    if (!_closed) notifyListeners();
  }

  /// Stops listening; the store that owned this is being replaced.
  void close() {
    _closed = true;
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
  }
}
