import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/application/activity_location_permission.dart';
import 'package:new_jcvital/features/activity/application/activity_weather_controller.dart';
import 'package:new_jcvital/features/activity/data/activity_weather_api.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_weather_badge.dart';
import 'package:new_jcvital/features/activity/application/activity_location_controller.dart';
import 'activity_location_controller_test.dart' show FakeLocationSource, point;

class _Weather extends ActivityWeatherApi {
  final requests = <(double, double)>[];
  @override
  Future<ActivityWeather> current({
    required double latitude,
    required double longitude,
    required String locale,
  }) async {
    requests.add((latitude, longitude));
    return ActivityWeather(
      locationName: 'City',
      temperatureC: 22,
      feelsLikeC: 21,
      humidityPercent: 57,
      conditionText: 'Sunny',
      windSpeedKph: 5,
      observedAt: DateTime.now(),
      provider: 'WeatherAPI.com',
    );
  }
}

void main() {
  testWidgets(
    'denied GPS skips weather, authorized route shares only coarse coordinates',
    (tester) async {
      final source = FakeLocationSource()
        ..permission = LocationPermission.deniedForever;
      final location = ActivityLocationController(source: source);
      final api = _Weather();
      final c = ActivityWeatherController(
        api: api,
        currentPosition: () async => throw StateError('extra location read'),
      );
      await location.enable();
      await c.load('pt', location: location);
      expect(api.requests, isEmpty);
      expect(
        c.unavailableReason,
        ActivityWeatherUnavailableReason.permissionDenied,
      );
      source.permission = LocationPermission.whileInUse;
      await location.enable();
      source.stream.add(point(12.3456, 0, timestamp: DateTime.now()));
      await c.load('pt', location: location);
      expect(api.requests, [(0.0, 12.35)]);
      expect(location.freshPreview!.longitude, 12.3456);
      location.dispose();
      c.dispose();
      await source.stream.close();
    },
  );

  testWidgets(
    'indoor preparation and start share one fix, hourly refresh reuses the cell',
    (tester) async {
      final api = _Weather();
      var fixes = 0;
      var grant = LocationPermission.whileInUse;
      final c = ActivityWeatherController(
        api: api,
        checkPermission: () async => grant,
        currentPosition: () async {
          fixes++;
          return point(-46.633308, 1);
        },
      );
      final pending = c.load('pt');
      c.start('pt');
      c.start('pt');
      await pending;
      expect(api.requests, [(0.0, -46.63)]);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ActivityWeatherBadge(controller: c)),
        ),
      );
      expect(find.text('Weather data: WeatherAPI.com'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.info_outline));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.pump(const Duration(minutes: 59));
      expect(api.requests, hasLength(1));
      await tester.pump(const Duration(minutes: 1));
      expect(api.requests, hasLength(2));
      expect(fixes, 1);
      grant = LocationPermission.denied;
      await tester.pump(const Duration(hours: 1));
      expect(api.requests, hasLength(2));
      expect(c.weather, isNull);
      expect(
        c.unavailableReason,
        ActivityWeatherUnavailableReason.permissionDenied,
      );
      await tester.pumpWidget(const SizedBox());
      c.dispose();
      await tester.pump(const Duration(hours: 1));
      expect(api.requests, hasLength(2));
    },
  );
  testWidgets(
    'simultaneous weather and route permission requests prompt just once after denial',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      var count = 0;
      Future<LocationPermission> ask() async {
        count++;
        return LocationPermission.denied;
      }

      await Future.wait([
        ActivityLocationPermission.requestOnce(prompt: ask),
        ActivityLocationPermission.requestOnce(prompt: ask),
      ]);
      await ActivityLocationPermission.requestOnce(prompt: ask);
      expect(count, 1);
    },
  );
}
