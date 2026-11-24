import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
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

enum PremiumPurchaseIssue {
  storeUnavailable,
  productUnavailable,
  purchaseNotStarted,
  purchaseFailed,
  clubActivationFailed,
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
  Entitlements(this._uid, {this._clubId, String? workspaceRole})
    : _isClubOwner = workspaceRole == 'owner';

  /// Nothing unlocked: data kept on this device only.
  Entitlements.none() : _uid = null, _clubId = null, _isClubOwner = false;

  final String? _uid;
  final String? _clubId;
  final _granted = <PaidFeature>{};
  final _owned = <PaidFeature>{};
  final _subscriptions = <StreamSubscription<Object?>>[];
  bool _isClubOwner;
  bool _clubPremium = false;
  ProductDetails? _premiumProduct;
  PremiumPurchaseIssue? _purchaseIssue;
  bool _loadingProduct = false;
  bool _purchasePending = false;
  bool _closed = false;

  bool has(PaidFeature feature) =>
      fakeBilling ||
      _granted.contains(feature) ||
      _owned.contains(feature) ||
      feature == PaidFeature.premium && _clubPremium;

  bool get purchaseSupported =>
      _uid != null &&
      !fakeBilling &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;
  String? get premiumPrice => _premiumProduct?.price;
  bool get loadingProduct => _loadingProduct;
  bool get purchasePending => _purchasePending;
  PremiumPurchaseIssue? get purchaseIssue => _purchaseIssue;
  bool get canBuyPremium =>
      canOfferPurchase && _premiumProduct != null && !has(PaidFeature.premium);
  bool get canOfferPurchase =>
      purchaseSupported && (_clubId == null || _isClubOwner);
  bool get clubPremium => _clubPremium;

  Future<void> start() async {
    final uid = _uid;
    if (uid == null) return;
    _subscriptions.add(
      FirebaseFirestore.instance
          .collection('entitlements')
          .doc(uid)
          .snapshots()
          .listen(
            (doc) {
              _granted
                ..clear()
                ..addAll(
                  PaidFeature.values.where((f) => doc.data()?[f.name] == true),
                );
              if (_isClubOwner &&
                  !_clubPremium &&
                  _granted.contains(PaidFeature.premium)) {
                unawaited(_activateClubFromEntitlement());
              }
              _notify();
            },
            onError: (Object e) =>
                debugPrint('Granted features unavailable: $e'),
          ),
    );

    final clubId = _clubId;
    if (clubId != null) {
      _subscriptions.add(
        FirebaseFirestore.instance
            .collection('clubs')
            .doc(clubId)
            .snapshots()
            .listen(
              (doc) {
                _clubPremium = doc.data()?['premium'] == true;
                _notify();
              },
              onError: (Object e) =>
                  debugPrint('Club Premium status unavailable: $e'),
            ),
      );
    }

    if (!purchaseSupported) return;
    final store = InAppPurchase.instance;
    _subscriptions.add(
      store.purchaseStream.listen(
        _onPurchases,
        onError: (Object e) {
          debugPrint('Google Play purchase updates failed: $e');
          _purchasePending = false;
          _purchaseIssue = PremiumPurchaseIssue.purchaseFailed;
          _notify();
        },
      ),
    );
    await _loadPremiumProduct(store);
    try {
      // Owned purchases arrive on purchaseStream as "restored".
      await store.restorePurchases();
    } catch (e) {
      debugPrint('Could not restore Google Play purchases: $e');
      _purchaseIssue = PremiumPurchaseIssue.purchaseFailed;
      _notify();
    }
  }

  Future<void> retryProductLookup() async {
    if (!purchaseSupported || _loadingProduct) return;
    final store = InAppPurchase.instance;
    await _loadPremiumProduct(store);
  }

  void updateWorkspaceRole(String? role) {
    final isOwner = role == 'owner';
    if (_isClubOwner == isOwner) return;
    _isClubOwner = isOwner;
    if (isOwner && !_clubPremium && _granted.contains(PaidFeature.premium)) {
      unawaited(_activateClubFromEntitlement());
    }
  }

  Future<void> _loadPremiumProduct(InAppPurchase store) async {
    _loadingProduct = true;
    if (_purchaseIssue != PremiumPurchaseIssue.clubActivationFailed) {
      _purchaseIssue = null;
    }
    _notify();
    try {
      try {
        if (!await store.isAvailable()) {
          _purchaseIssue = PremiumPurchaseIssue.storeUnavailable;
          return;
        }
      } catch (e) {
        debugPrint('Google Play billing unavailable: $e');
        _purchaseIssue = PremiumPurchaseIssue.storeUnavailable;
        return;
      }

      try {
        final response = await store.queryProductDetails({
          PaidFeature.premium.productId,
        });
        if (response.error != null) {
          debugPrint('Google Play product lookup failed: ${response.error}');
          _purchaseIssue = PremiumPurchaseIssue.productUnavailable;
        } else {
          _premiumProduct = response.productDetails
              .where((product) => product.id == PaidFeature.premium.productId)
              .firstOrNull;
          if (_premiumProduct == null) {
            debugPrint(
              'Google Play product not found: ${PaidFeature.premium.productId}',
            );
            _purchaseIssue = PremiumPurchaseIssue.productUnavailable;
          }
        }
      } catch (e) {
        debugPrint('Google Play product lookup failed: $e');
        _purchaseIssue = PremiumPurchaseIssue.productUnavailable;
      }
    } finally {
      _loadingProduct = false;
      _notify();
    }
  }

  Future<void> buyPremium() async {
    final product = _premiumProduct;
    if (!canBuyPremium || product == null || _purchasePending) return;
    _purchaseIssue = null;
    _purchasePending = true;
    _notify();
    try {
      final started = await InAppPurchase.instance.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
      if (!started) {
        _purchasePending = false;
        _purchaseIssue = PremiumPurchaseIssue.purchaseNotStarted;
        _notify();
      }
    } catch (e) {
      debugPrint('Could not start Google Play purchase: $e');
      _purchasePending = false;
      _purchaseIssue = PremiumPurchaseIssue.purchaseNotStarted;
      _notify();
    }
  }

  void _onPurchases(List<PurchaseDetails> purchases) {
    for (final p in purchases) {
      final feature = PaidFeature.byProductId(p.productID);
      if (feature != null &&
          (p.status == PurchaseStatus.purchased ||
              p.status == PurchaseStatus.restored)) {
        if (feature == PaidFeature.premium && _clubId != null && _isClubOwner) {
          if (_clubPremium) {
            _owned.add(feature);
          } else {
            unawaited(_activateClubFromPurchase(p));
          }
        } else {
          _owned.add(feature);
        }
        _purchasePending = false;
        _purchaseIssue = null;
      } else if (p.status == PurchaseStatus.pending) {
        _purchasePending = true;
      } else if (p.status == PurchaseStatus.error) {
        debugPrint('Google Play purchase failed: ${p.error}');
        _purchasePending = false;
        _purchaseIssue = PremiumPurchaseIssue.purchaseFailed;
      } else if (p.status == PurchaseStatus.canceled) {
        _purchasePending = false;
      }
      // Google Play refunds purchases that aren't acknowledged within three days.
      if (p.pendingCompletePurchase) {
        unawaited(_completePurchase(p));
      }
    }
    _notify();
  }

  Future<void> _activateClubFromPurchase(PurchaseDetails purchase) async {
    final clubId = _clubId;
    if (clubId == null || !_isClubOwner) return;
    try {
      final token = purchase.verificationData.serverVerificationData;
      if (token.isEmpty) {
        throw StateError('Google Play did not provide a purchase token.');
      }
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('activateClubPremium')
          .call<void>({'clubId': clubId, 'purchaseToken': token});
      _clubPremium = true;
      _owned.add(PaidFeature.premium);
      _purchaseIssue = null;
    } on FirebaseFunctionsException catch (e) {
      debugPrint('Could not activate club Premium: ${e.code} ${e.message}');
      _purchaseIssue = PremiumPurchaseIssue.clubActivationFailed;
    } catch (e) {
      debugPrint('Could not activate club Premium: $e');
      _purchaseIssue = PremiumPurchaseIssue.clubActivationFailed;
    }
    _notify();
  }

  Future<void> _activateClubFromEntitlement() async {
    final clubId = _clubId;
    if (clubId == null || !_isClubOwner) return;
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('activateClubPremiumFromEntitlement')
          .call<void>({'clubId': clubId});
      _clubPremium = true;
      _notify();
    } on FirebaseFunctionsException catch (e) {
      debugPrint(
        'Could not share owner Premium with club: ${e.code} ${e.message}',
      );
      _purchaseIssue = PremiumPurchaseIssue.clubActivationFailed;
      _notify();
    } catch (e) {
      debugPrint('Could not share owner Premium with club: $e');
      _purchaseIssue = PremiumPurchaseIssue.clubActivationFailed;
      _notify();
    }
  }

  Future<void> _completePurchase(PurchaseDetails purchase) async {
    try {
      await InAppPurchase.instance.completePurchase(purchase);
    } catch (e) {
      debugPrint('Could not acknowledge Google Play purchase: $e');
    }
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
