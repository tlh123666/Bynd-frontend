import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'app_config.dart';

abstract final class AppConfigLoader {
  static Future<AppConfig> load({AssetBundle? bundle}) async {
    final assetBundle = bundle ?? rootBundle;
    const path = String.fromEnvironment(
      'ENV_FILE',
      defaultValue: 'assets/config/.env',
    );
    final manifest = await AssetManifest.loadFromAssetBundle(assetBundle);
    final local = <String, String>{};
    // Public store SDK keys belong to this app, and must also be present when
    // launched with plain `flutter run` (without an environment define file).
    final store = DotEnv();
    store.testLoad(
      fileInput: await assetBundle.loadString('assets/config/store-public.env'),
    );
    for (final key in const [
      'REVENUECAT_GOOGLE_API_KEY',
      'REVENUECAT_APPLE_API_KEY',
      'REVENUECAT_ENTITLEMENT_ID',
    ]) {
      if (store.env[key] case final value?) local[key] = value;
    }
    if (manifest.listAssets().contains(path)) {
      final env = DotEnv();
      env.testLoad(fileInput: await assetBundle.loadString(path));
      local.addAll(env.env);
    }
    // Server model credentials are intentionally never part of client config.
    final config = AppConfig.resolve(
      defines: AppConfig.buildValues,
      values: local,
      releaseMode: kReleaseMode,
    );
    AppConfig.configure(config);
    return config;
  }
}
