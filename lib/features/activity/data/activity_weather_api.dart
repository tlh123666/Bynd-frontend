import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';

class ActivityWeather {
  const ActivityWeather({
    required this.locationName,
    required this.temperatureC,
    required this.feelsLikeC,
    required this.humidityPercent,
    required this.conditionText,
    required this.windSpeedKph,
    required this.observedAt,
    required this.provider,
  });

  final String locationName;
  final double temperatureC;
  final double feelsLikeC;
  final int humidityPercent;
  final String conditionText;
  final double windSpeedKph;
  final DateTime observedAt;
  final String provider;

  factory ActivityWeather.fromJson(Map<String, dynamic> json) {
    final locationName = json['locationName'];
    final conditionText = json['conditionText'];
    final observedAt = DateTime.tryParse('${json['observedAt']}');
    if (locationName is! String ||
        conditionText is! String ||
        observedAt == null) {
      throw const FormatException('Invalid current weather response');
    }
    final humidity = _readInt(json['humidityPercent']);
    if (humidity < 0 || humidity > 100) {
      throw const FormatException('Invalid humidity');
    }
    return ActivityWeather(
      locationName: locationName,
      temperatureC: _readDouble(json['temperatureC']),
      feelsLikeC: _readDouble(json['feelsLikeC']),
      humidityPercent: humidity,
      conditionText: conditionText,
      windSpeedKph: _readDouble(json['windSpeedKph']),
      observedAt: observedAt,
      provider: '${json['provider'] ?? ''}',
    );
  }

  static double _readDouble(Object? value) {
    final number = double.tryParse('$value');
    if (number == null || !number.isFinite) {
      throw const FormatException('Invalid weather value');
    }
    return number;
  }

  static int _readInt(Object? value) => switch (value) {
    int number => number,
    num number => number.toInt(),
    String text => int.tryParse(text) ?? -1,
    _ => -1,
  };
}

class ActivityWeatherApi {
  ActivityWeatherApi({ApiClient? client})
    : _client = client ?? ApiClient.configured();

  final ApiClient _client;

  Future<ActivityWeather> current({
    required double latitude,
    required double longitude,
    required String locale,
  }) async {
    final data = await _client.request(
      'POST',
      ApiEndpoints.currentWeather,
      body: {'latitude': latitude, 'longitude': longitude, 'locale': locale},
    );
    return ActivityWeather.fromJson(data);
  }
}
