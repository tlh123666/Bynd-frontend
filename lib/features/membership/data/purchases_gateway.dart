import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:purchases_flutter/purchases_flutter.dart';

/// Store-independent result of a purchase / restore attempt.
enum PurchaseStatus { success, cancelled, pending, failed }

class PurchaseOutcome {
  const PurchaseOutcome(
    this.status, {
    this.message,
    this.productId,
    this.expiresAt,
    this.managementUrl,
  });

  const PurchaseOutcome.success({
    String? productId,
    DateTime? expiresAt,
    String? managementUrl,
  }) : this(
         PurchaseStatus.success,
         productId: productId,
         expiresAt: expiresAt,
         managementUrl: managementUrl,
       );

  const PurchaseOutcome.cancelled() : this(PurchaseStatus.cancelled);

  const PurchaseOutcome.pending() : this(PurchaseStatus.pending);

  const PurchaseOutcome.failed(String message)
    : this(PurchaseStatus.failed, message: message);

  final PurchaseStatus status;
  final String? message;
  final String? productId;
  final DateTime? expiresAt;
  final String? managementUrl;

  bool get success => status == PurchaseStatus.success;
  bool get cancelled => status == PurchaseStatus.cancelled;
  bool get pending => status == PurchaseStatus.pending;
}

class EntitlementSnapshot {
  const EntitlementSnapshot({
    required this.active,
    this.productId,
    this.expiresAt,
    this.managementUrl,
  });

  final bool active;
  final String? productId;
  final DateTime? expiresAt;
  final String? managementUrl;
}

/// Boundary between our code and the RevenueCat SDK.
///
/// Keeping SDK types out of the interface lets widget/unit tests inject a fake
/// gateway without constructing `CustomerInfo` / `Package` objects.
abstract interface class PurchasesGateway {
  Future<void> configure(String apiKey, {required bool debugLogs});
  Future<void> identify(String userId);
  Future<void> reset();
  Future<Map<String, String>> prices();
  Future<EntitlementSnapshot> entitlement(String entitlementId);
  Future<PurchaseOutcome> purchase(String productId, String entitlementId);
  Future<PurchaseOutcome> restore(String entitlementId);
}

/// RevenueCat implementation backed by `purchases_flutter`.
///
/// Product identifiers are identical on both stores:
///   byndhealth_monthly / byndhealth_6month / byndhealth_yearly
/// The `main` offering binds them to $rc_monthly / $rc_six_month / $rc_annual.
/// Play's old "Model B" intro-offer selection is intentionally not used: the
/// live catalog has no intro offers, and StoreKit has no equivalent option
/// object, so the package's default option is correct on both platforms.
class RevenueCatPurchasesGateway implements PurchasesGateway {
  bool _configured = false;

  static const _packageByProduct = <String, String>{
    'byndhealth_monthly': r'$rc_monthly',
    'byndhealth_6month': r'$rc_six_month',
    'byndhealth_yearly': r'$rc_annual',
  };

  @override
  Future<Map<String, String>> prices() async {
    if (!_configured) return {};
    final offerings = await Purchases.getOfferings();
    final packages = packagesForOfferings(offerings);
    return {
      for (final sku in _packageByProduct.keys)
        if (selectPackage(packages, sku) case final package?)
          sku: package.storeProduct.priceString,
    };
  }

  static Package? selectPackage(List<Package> packages, String productId) {
    final matching = packages.where(
      (package) =>
          package.storeProduct.identifier == productId ||
          package.storeProduct.identifier.startsWith('$productId:'),
    );
    for (final package in matching) {
      if (package.identifier == _packageByProduct[productId]) return package;
    }
    return matching.firstOrNull;
  }

  /// Price loading and checkout must use the same catalog. An empty current
  /// offering must not hide products that are available in another offering.
  static List<Package> packagesForOfferings(Offerings offerings) {
    final current = offerings.current?.availablePackages;
    if (current != null && current.isNotEmpty) return current;
    return [
      for (final offering in offerings.all.values)
        ...offering.availablePackages,
    ];
  }

  @override
  Future<void> configure(String apiKey, {required bool debugLogs}) async {
    if (_configured) return;
    await Purchases.setLogLevel(debugLogs ? LogLevel.debug : LogLevel.warn);
    await Purchases.configure(PurchasesConfiguration(apiKey));
    _configured = true;
  }

  @override
  Future<void> identify(String userId) async {
    if (!_configured) return;
    await Purchases.logIn(userId);
  }

  @override
  Future<void> reset() async {
    if (!_configured) return;
    await Purchases.logOut();
  }

  @override
  Future<EntitlementSnapshot> entitlement(String entitlementId) async {
    if (!_configured) return const EntitlementSnapshot(active: false);
    final info = await Purchases.getCustomerInfo();
    return _snapshot(info, entitlementId);
  }

  @override
  Future<PurchaseOutcome> purchase(
    String productId,
    String entitlementId,
  ) async {
    if (!_configured) {
      return const PurchaseOutcome.failed('Purchases are not configured.');
    }
    try {
      final offerings = await Purchases.getOfferings();
      final packages = packagesForOfferings(offerings);
      final target = selectPackage(packages, productId);
      if (target == null) {
        return const PurchaseOutcome.failed('Product not found in offerings.');
      }

      final result = await Purchases.purchase(PurchaseParams.package(target));
      var info = result.customerInfo;
      var active = info.entitlements.all[entitlementId]?.isActive ?? false;
      // RevenueCat posts the purchase asynchronously: customerInfo can still
      // be the pre-purchase snapshot for a few seconds after a successful
      // StoreKit / Play charge. Invalidate the cache and poll briefly.
      for (final seconds in const <int>[1, 1, 2]) {
        if (active) break;
        await Future<void>.delayed(Duration(seconds: seconds));
        await Purchases.invalidateCustomerInfoCache();
        info = await Purchases.getCustomerInfo();
        active = info.entitlements.all[entitlementId]?.isActive ?? false;
      }
      final snapshot = _snapshot(info, entitlementId);
      if (!snapshot.active) {
        return const PurchaseOutcome.pending();
      }
      return PurchaseOutcome.success(
        productId: snapshot.productId ?? productId,
        expiresAt: snapshot.expiresAt,
        managementUrl: snapshot.managementUrl,
      );
    } on PlatformException catch (error) {
      if (PurchasesErrorHelper.getErrorCode(error) ==
          PurchasesErrorCode.paymentPendingError) {
        return const PurchaseOutcome.pending();
      }
      if (PurchasesErrorHelper.getErrorCode(error) ==
          PurchasesErrorCode.purchaseCancelledError) {
        return const PurchaseOutcome.cancelled();
      }
      return PurchaseOutcome.failed(error.message ?? error.code);
    } catch (error) {
      return PurchaseOutcome.failed('$error');
    }
  }

  @override
  Future<PurchaseOutcome> restore(String entitlementId) async {
    if (!_configured) {
      return const PurchaseOutcome.failed('Purchases are not configured.');
    }
    try {
      final info = await Purchases.restorePurchases();
      final snapshot = _snapshot(info, entitlementId);
      if (!snapshot.active) {
        return const PurchaseOutcome.failed('No previous purchases found.');
      }
      return PurchaseOutcome.success(
        productId: snapshot.productId,
        expiresAt: snapshot.expiresAt,
        managementUrl: snapshot.managementUrl,
      );
    } on PlatformException catch (error) {
      if (PurchasesErrorHelper.getErrorCode(error) ==
          PurchasesErrorCode.purchaseCancelledError) {
        return const PurchaseOutcome.cancelled();
      }
      return PurchaseOutcome.failed(error.message ?? error.code);
    } catch (error) {
      return PurchaseOutcome.failed('$error');
    }
  }

  EntitlementSnapshot _snapshot(CustomerInfo info, String entitlementId) {
    final entitlement = info.entitlements.all[entitlementId];
    final rawExpiry = entitlement?.expirationDate;
    return EntitlementSnapshot(
      active: entitlement?.isActive ?? false,
      productId: entitlement?.productIdentifier,
      expiresAt: rawExpiry == null ? null : DateTime.tryParse(rawExpiry),
      managementUrl: info.managementURL,
    );
  }
}
