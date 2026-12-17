import '../fixtures/activity_type_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/application/activity_location_permission.dart';
import 'package:new_jcvital/features/activity/application/activity_weather_controller.dart';
import 'package:new_jcvital/features/activity/data/activity_weather_api.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_weather_badge.dart';
import 'package:new_jcvital/features/activity/application/activity_location_controller.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_live_dashboard.dart';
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
  for (final id in ['corrida', 'caminhada', 'ciclismo']) {
    for (final small in [false, true]) {
      testWidgets(
        'live map $id compact=$small keeps map clear without weather or separate GPS badge',
        (tester) async {
          tester.view.physicalSize = small
              ? const Size(320, 480)
              : const Size(384, 710);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final source = FakeLocationSource();
          final location = ActivityLocationController(source: source);
          final weather = ActivityWeatherController(api: _Weather());
          await location.enable();
          source.stream.add(
            point(0, 0, accuracy: 79, timestamp: DateTime.now().toUtc()),
          );
          await weather.load('pt', location: location);
          await tester.pumpWidget(
            MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  padding: EdgeInsets.only(
                    top: small ? 24 : 0,
                    bottom: small ? 16 : 0,
                  ),
                  textScaler: TextScaler.linear(small ? 1.5 : 1),
                ),
                child: child!,
              ),
              home: ActivityLiveDashboard(
                activityName: id,
                activity: ActivityTypeCatalog.findById(id),
                location: location,
                weather: weather,
                recordRoute: true,
                elapsed: const Duration(seconds: 17),
                running: true,
                pausedInBackground: false,
                onFinish: () {},
                onPause: () {},
              ),
            ),
          );
          await tester.tap(find.bySemanticsLabel('Mapa').last);
          await tester.pumpAndSettle();
          final handle = find.byKey(const ValueKey('map-panel-handle'));
          final credit = find.text('Weather data: WeatherAPI.com');
          final retry = find.byKey(const ValueKey('map-gps-retry'));
          final center = find.byKey(const ValueKey('activity-recenter-map'));
          void checkLayout({bool precise = false}) {
            final top = tester.getTopLeft(handle).dy;
            expect(find.byType(ActivityWeatherBadge), findsNothing);
            expect(credit, findsNothing);
            expect(retry, findsNothing);
            final gap =
                top - tester.getBottomRight(find.text('Powered by Esri')).dy;
            expect(gap, inInclusiveRange(0, 8));
            final targets = [
              center,
              find.text('Powered by Esri'),
              find.byKey(
                ValueKey(precise ? 'map-current-fix' : 'map-approximate-fix'),
              ),
              find.text('00:17'),
            ];
            final rects = targets.map(tester.getRect).toList();
            for (var i = 0; i < rects.length; i++) {
              expect(
                rects[i].bottom,
                lessThanOrEqualTo(top),
                reason: '${targets[i]} behind panel $top: $rects',
              );
              for (var j = 0; j < i; j++) {
                expect(
                  rects[i].overlaps(rects[j]),
                  isFalse,
                  reason: '${targets[i]} covers ${targets[j]}: $rects',
                );
              }
            }
            for (final action in [
              center,
              handle,
              find.text('Pausar'),
              find.text('Encerrar'),
            ]) {
              expect(action.hitTestable(), findsOneWidget);
            }
          }

          checkLayout();
          await tester.drag(handle, const Offset(0, 110));
          await tester.pumpAndSettle();
          checkLayout();
          await tester.drag(handle, const Offset(0, -110));
          await tester.pumpAndSettle();
          checkLayout();
          source.stream.add(
            point(
              0,
              1,
              timestamp: DateTime.now().toUtc().add(const Duration(seconds: 1)),
            ),
          );
          await tester.pumpAndSettle();
          expect(retry, findsNothing);
          checkLayout(precise: true);
          expect(find.textContaining('Sunny'), findsNothing);
          await tester.pumpWidget(const SizedBox());
          weather.dispose();
          location.dispose();
          await source.stream.close();
        },
      );
    }
  }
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
