import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../data/activity_weather_api.dart';
import 'activity_location_controller.dart';
import 'activity_location_permission.dart';

enum ActivityWeatherStatus { idle, loading, available, unavailable }

enum ActivityWeatherUnavailableReason {
  permissionDenied,
  locationUnavailable,
  serviceUnavailable,
}

class ActivityWeatherController extends ChangeNotifier {
  ActivityWeatherController({
    ActivityWeatherApi? api,
    this.checkPermission = Geolocator.checkPermission,
    Future<Position> Function()? currentPosition,
  }) : _api = api ?? ActivityWeatherApi(),
       _currentPosition = currentPosition ?? _getCurrentPosition;

  final ActivityWeatherApi _api;
  final Future<LocationPermission> Function() checkPermission;
  final Future<Position> Function() _currentPosition;

  ActivityWeatherStatus status = ActivityWeatherStatus.idle;
  ActivityWeatherUnavailableReason? unavailableReason;
  ActivityWeather? _weather;
  DateTime? _expires;
  ActivityWeather? get weather =>
      _expires?.isAfter(DateTime.now()) == true ? _weather : null;
  // Only this coarse cell is kept in memory for an indoor hourly refresh.
  (double, double)? _cell;
  Timer? _refresh, _expiry;
  bool _started = false;

  void start(String locale, {ActivityLocationController? location}) {
    if (_disposed || _started) return;
    _started = true;
    if (weather == null &&
        unavailableReason !=
            ActivityWeatherUnavailableReason.permissionDenied) {
      unawaited(load(locale, location: location));
    }
    _refresh = Timer.periodic(const Duration(hours: 1), (_) {
      if (_cell != null || location != null) {
        unawaited(load(locale, location: location, refresh: true));
      }
    });
  }

  bool _disposed = false;

  Future<void> loadIfAuthorized(
    String locale, {
    ActivityLocationController? location,
  }) async {
    try {
      final permission = await checkPermission();
      if (!_disposed &&
          status == ActivityWeatherStatus.idle &&
          (permission == LocationPermission.always ||
              permission == LocationPermission.whileInUse)) {
        await load(locale, location: location);
      }
    } catch (_) {
      // Browsers without permission queries can still request location on tap.
    }
  }

  Future<void> load(
    String locale, {
    bool refresh = false,
    ActivityLocationController? location,
  }) async {
    if (status == ActivityWeatherStatus.loading ||
        _disposed ||
        (!refresh && weather != null)) {
      return;
    }
    status = ActivityWeatherStatus.loading;
    unavailableReason = null;
    notifyListeners();

    try {
      if (_cell != null && location == null) {
        // A cached indoor cell never authorizes another request by itself.
        final grant = await checkPermission();
        if (_disposed) return;
        if (grant != LocationPermission.whileInUse &&
            grant != LocationPermission.always) {
          throw const _LocationPermissionDenied();
        }
      }
      if (location != null &&
          (location.status == ActivityGpsStatus.denied ||
              location.status == ActivityGpsStatus.deniedForever)) {
        throw const _LocationPermissionDenied();
      }
      if (refresh && location != null) {
        final fix = location.freshPreview;
        if (fix == null) throw const _LocationUnavailable();
        _cell = (weatherGrid(fix.latitude), weatherGrid(fix.longitude));
      } else if (_cell == null || location != null) {
        final position = location == null
            ? await _currentPosition()
            : await location.weatherPosition(_currentPosition);
        if (_disposed) return;
        if (position == null) {
          if (location?.status == ActivityGpsStatus.denied ||
              location?.status == ActivityGpsStatus.deniedForever) {
            throw const _LocationPermissionDenied();
          }
          throw const _LocationUnavailable();
        }
        _cell = (
          weatherGrid(position.latitude),
          weatherGrid(position.longitude),
        );
      }
      final cell = _cell!;
      final result = await _api.current(
        latitude: cell.$1,
        longitude: cell.$2,
        locale: locale,
      );
      if (_disposed) return;
      final now = DateTime.now();
      final limit = now.add(const Duration(hours: 1));
      final expiry = result.expiresAt;
      _expires = expiry != null && expiry.isBefore(limit) ? expiry : limit;
      if (!_expires!.isAfter(now)) {
        throw const FormatException('Expired weather');
      }
      _weather = result;
      _expiry?.cancel();
      _expiry = Timer(_expires!.difference(now), () {
        _weather = null;
        if (status == ActivityWeatherStatus.available) {
          status = ActivityWeatherStatus.idle;
        }
        notifyListeners();
      });
      status = ActivityWeatherStatus.available;
    } on _LocationPermissionDenied {
      _cell = null;
      _weather = null;
      _expiry?.cancel();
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
    if (!kIsWeb && !await Geolocator.isLocationServiceEnabled()) {
      throw const _LocationUnavailable();
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        (kIsWeb && permission == LocationPermission.unableToDetermine)) {
      permission = await ActivityLocationPermission.requestOnce();
    }
    if (permission != LocationPermission.always &&
        permission != LocationPermission.whileInUse) {
      throw const _LocationPermissionDenied();
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 12),
        ),
      );
    } on PermissionDeniedException {
      throw const _LocationPermissionDenied();
    } catch (_) {
      throw const _LocationUnavailable();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _refresh?.cancel();
    _expiry?.cancel();
    _cell = null;
    _weather = null;
    super.dispose();
  }
}

class _LocationPermissionDenied implements Exception {
  const _LocationPermissionDenied();
}

class _LocationUnavailable implements Exception {
  const _LocationUnavailable();
}
