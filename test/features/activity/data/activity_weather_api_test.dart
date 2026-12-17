import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/activity/data/activity_weather_api.dart';

void main() {
  test('invalid inputs are rejected before rounding or sending', () async {
    final api = ActivityWeatherApi();
    await expectLater(
      api.current(latitude: 90.001, longitude: 0, locale: 'pt'),
      throwsFormatException,
    );
    await expectLater(
      api.current(latitude: 0, longitude: double.nan, locale: 'pt'),
      throwsFormatException,
    );
  });
  test(
    'posts only rounded coordinates and parses normalized current weather',
    () async {
      late http.Request request;
      final client = ApiClient(
        baseUrl: Uri.parse('https://api.example.com/api/v1'),
        tokenProvider: () async => 'access-token',
        localeProvider: () => 'pt-BR',
        client: MockClient((value) async {
          request = value;
          return http.Response(
            jsonEncode({
              'code': 0,
              'msg': 'OK',
              'data': {
                'locationName': 'São Paulo',
                'temperatureC': 22.5,
                'feelsLikeC': 21.8,
                'humidityPercent': 63,
                'conditionText': 'Parcialmente nublado',
                'windSpeedKph': 8.1,
                'observedAt': '2026-12-09T14:00:00Z',
                'provider': 'WeatherAPI.com',
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final weather = await ActivityWeatherApi(
        client: client,
      ).current(latitude: -23.55052, longitude: -46.633308, locale: 'pt-BR');

      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/me/weather/current');
      expect(request.headers['authorization'], 'Bearer access-token');
      expect(request.url.queryParameters, isEmpty);
      expect(jsonDecode(request.body), {
        'latitude': -23.55,
        'longitude': -46.63,
        'locale': 'pt-BR',
      });
      expect(weather.locationName, 'São Paulo');
      expect(weather.temperatureC, 22.5);
      expect(weather.humidityPercent, 63);
      expect(weather.provider, 'WeatherAPI.com');
    },
  );
}
