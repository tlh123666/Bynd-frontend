import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Installation-wide: GPS and weather share one foreground permission prompt.
/// Always check current OS grants first, including grants made in settings.
class ActivityLocationPermission {
  static const _key = 'activity.location.prompted.v1';
  static Future<LocationPermission>? _pending;

  static Future<LocationPermission> requestOnce({
    Future<LocationPermission> Function() prompt = Geolocator.requestPermission,
  }) => _pending ??= _request(prompt).whenComplete(() => _pending = null);

  static Future<LocationPermission> _request(
    Future<LocationPermission> Function() prompt,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_key) == true) return LocationPermission.denied;
    if (!await prefs.setBool(_key, true)) return LocationPermission.denied;
    return prompt();
  }
}
