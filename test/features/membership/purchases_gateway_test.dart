import 'package:flutter_test/flutter_test.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:new_jcvital/features/membership/data/purchases_gateway.dart';

Package package(String id, String sku) => Package(
  id,
  PackageType.custom,
  StoreProduct(sku, '', '', 49.9, r'R$ 49,90', 'BRL'),
  const PresentedOfferingContext('main', null, null),
);

void main() {
  test('a misconfigured annual package cannot charge a monthly product', () {
    final wrong = package(r'$rc_annual', 'byndhealth_monthly');
    expect(
      RevenueCatPurchasesGateway.selectPackage([wrong], 'byndhealth_yearly'),
      isNull,
    );
  });

  test('selects the actual requested SKU even in a custom package', () {
    final correct = package('custom_year', 'byndhealth_yearly');
    expect(
      RevenueCatPurchasesGateway.selectPackage([
        package(r'$rc_annual', 'byndhealth_monthly'),
        correct,
      ], 'byndhealth_yearly'),
      same(correct),
    );
  });

  test('supports Android base plans without accepting lookalike SKUs', () {
    final correct = package(r'$rc_annual', 'byndhealth_yearly:annual');
    expect(
      RevenueCatPurchasesGateway.selectPackage([
        package(r'$rc_annual', 'byndhealth_yearly_fake'),
        correct,
      ], 'byndhealth_yearly'),
      same(correct),
    );
  });
}
