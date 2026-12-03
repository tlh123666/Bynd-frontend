import '../../../core/config/app_config.dart';
import '../../../core/localization/app_locale_controller.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import 'models/paywall.dart';

/// Membership read/write endpoints. Locale is carried by `ApiClient` as the
/// `Accept-Language` header, so no `locale` query is repeated here.
class MembershipRepository {
  const MembershipRepository(this._client);

  final ApiClient _client;

  Future<PaywallData> fetchPaywall() async {
    final data = await _client.request('GET', ApiEndpoints.membershipPaywall);
    return PaywallData.fromJson(data);
  }

  /// Nudges the backend to re-read the RevenueCat subscriber and update
  /// `user_subscriptions`. [planKey] is only sent after a purchase, because
  /// the store product alone cannot always tell which plan was selected.
  Future<({bool premium, String? planKey})> syncRevenueCat({
    String? planKey,
    String? expectedAccessToken,
  }) async {
    final data = await _client.request(
      'POST',
      ApiEndpoints.membershipRevenueCatSync,
      expectedAccessToken: expectedAccessToken,
      body: planKey == null || planKey.isEmpty
          ? <String, dynamic>{}
          : <String, dynamic>{'planKey': planKey},
    );
    final key = data['planKey'];
    return (
      premium: data['premium'] == true,
      planKey: key is String && key.isNotEmpty ? key : null,
    );
  }
}

abstract final class MembershipRuntime {
  static MembershipRepository create({
    AppConfig? config,
    AppLocaleController? locale,
  }) => MembershipRepository(
    ApiClient.configured(config: config, locale: locale),
  );
}
