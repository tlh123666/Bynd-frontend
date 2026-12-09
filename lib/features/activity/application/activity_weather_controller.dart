import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../data/activity_weather_api.dart';

enum ActivityWeatherStatus { idle, loading, available, unavailable }

enum ActivityWeatherUnavailableReason {
  permissionDenied,
  locationUnavailable,
  serviceUnavailable,
}

class ActivityWeatherController extends ChangeNotifier {
  ActivityWeatherController({
    ActivityWeatherApi? api,
    Future<Position> Function()? currentPosition,
  }) : _api = api ?? ActivityWeatherApi(),
       _currentPosition = currentPosition ?? _getCurrentPosition;

  final ActivityWeatherApi _api;
  final Future<Position> Function() _currentPosition;

  ActivityWeatherStatus status = ActivityWeatherStatus.idle;
  ActivityWeatherUnavailableReason? unavailableReason;
  ActivityWeather? weather;
  bool _disposed = false;

  Future<void> load(String locale) async {
    if (status == ActivityWeatherStatus.loading || _disposed) return;
    status = ActivityWeatherStatus.loading;
    unavailableReason = null;
    notifyListeners();

    try {
      final position = await _currentPosition();
      weather = await _api.current(
        latitude: position.latitude,
        longitude: position.longitude,
        locale: locale,
      );
      status = ActivityWeatherStatus.available;
    } on _LocationPermissionDenied {
      unavailableReason = ActivityWeatherUnavailableReason.permissionDenied;
      status = ActivityWeatherStatus.unavailable;
    } on _LocationUnavailable {
      unavailableReason = ActivityWeatherUnavailableReason.locationUnavailable;
      status = ActivityWeatherStatus.unavailable;
    } catch (_) {
      unavailableReason = ActivityWeatherUnavailableReason.serviceUnavailable;
      status = ActivityWeatherStatus.unavailable;
    }
    if (!_disposed) notifyListeners();
  }

  static Future<Position> _getCurrentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const _LocationUnavailable();
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever ||
        permission == LocationPermission.unableToDetermine) {
      throw const _LocationPermissionDenied();
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 12),
        ),
      );
    } catch (_) {
      throw const _LocationUnavailable();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class _LocationPermissionDenied implements Exception {
  const _LocationPermissionDenied();
}

class _LocationUnavailable implements Exception {
  const _LocationUnavailable();
}
