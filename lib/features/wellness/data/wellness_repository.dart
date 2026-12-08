import '../../../core/auth/auth_session.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/local_timezone.dart';
import '../../diary/domain/diary_models.dart';

typedef Json = Map<String, dynamic>;

Json fields(Object? value) =>
    (value as Map?)?.cast<String, dynamic>() ?? const {};

List<Json> records(Object? value) => (value as List? ?? const [])
    .whereType<Map>()
    .map((item) => item.cast<String, dynamic>())
    .toList();

enum Nutrient {
  calories('kcal', 10000),
  protein('g', 1000),
  fiber('g', 300),
  carbs('g', 1500),
  fat('g', 1000);

  const Nutrient(this.unit, this.maxTarget);
  final String unit;
  final int maxTarget;
}

class Nutrients {
  const Nutrients(this.values);
  final Map<Nutrient, num?> values;
  num? operator [](Nutrient key) => values[key];

  factory Nutrients.fromJson(Object? value) {
    final json = fields(value);
    return Nutrients({
      for (final key in Nutrient.values) key: json[key.name] as num?,
    });
  }
  Json toJson() => {for (final key in Nutrient.values) key.name: this[key]};
}

class NutritionSettings {
  const NutritionSettings(this.targets, this.showCalories);
  final Nutrients targets;
  final bool showCalories;

  factory NutritionSettings.fromJson(Object? value) {
    final json = fields(value);
    return NutritionSettings(
      Nutrients.fromJson(json['targets']),
      json['showCalories'] != false,
    );
  }
  Json toJson() => {'targets': targets.toJson(), 'showCalories': showCalories};
}

class WellnessDirection {
  const WellnessDirection(this.actions, {this.fromAtlas = false});
  final List<String> actions;
  final bool fromAtlas;
  factory WellnessDirection.fromJson(Object? value) {
    final json = fields(value);
    return WellnessDirection(
      (json['actions'] as List? ?? const []).whereType<String>().toList(),
      fromAtlas: json['source'] == 'atlas',
    );
  }
}

class MetabolismDay {
  MetabolismDay(Json json)
    : date = DateTime.parse(json['date'] as String),
      recorded = Nutrients.fromJson(json['recorded']),
      complete = Nutrients.fromJson(json['complete']),
      entries = json['entries'] as int? ?? 0,
      active = json['active'] as num?,
      basal = json['basal'] as num?,
      expenditure = json['expenditure'] as num?,
      balance = json['balance'] as num?;

  final DateTime date;
  final Nutrients recorded, complete;
  final int entries;
  final num? active, basal, expenditure, balance;
}

class MetabolismData {
  MetabolismData(Json json)
    : day = MetabolismDay(fields(json['day'])),
      days = records(json['days']).map(MetabolismDay.new).toList(),
      settings = NutritionSettings.fromJson(json['preferences']),
      planTargets = Nutrients.fromJson(
        fields(json['nutritionPlan'])['targets'],
      ),
      effectiveTargets = Nutrients.fromJson(
        json['targets'] ?? fields(json['preferences'])['targets'],
      ),
      direction = WellnessDirection.fromJson(json['direction']),
      meals = records(json['meals']),
      activities = records(json['activities']);

  final MetabolismDay day;
  final List<MetabolismDay> days;
  final NutritionSettings settings;
  final Nutrients planTargets, effectiveTargets;
  final WellnessDirection direction;
  final List<Json> meals, activities;
}

class RhythmNight {
  RhythmNight(Json json)
    : date = DateTime.parse(json['date'] as String),
      timezone = json['timezone'] as String,
      bedtime = json['bedtime'] as int,
      wake = json['wake'] as int,
      midpoint = json['midpoint'] as int,
      asleep = json['asleep'] as int,
      partial = json['partial'] == true;

  final DateTime date;
  final String timezone;
  final int bedtime, wake, midpoint, asleep;
  final bool partial;
}

class RhythmData {
  RhythmData(Json json)
    : date = DateTime.parse(json['date'] as String),
      night = json['night'] == null ? null : RhythmNight(fields(json['night'])),
      nights = records(json['nights']).map(RhythmNight.new).toList(),
      referenceNights = json['referenceNights'] as int? ?? 0,
      shift = json['shiftMinutes'] as int?,
      variability = json['variabilityMinutes'] as int?,
      midpoint = json['baselineMidpoint'] as int?,
      wake = json['wakeTarget'] as int?,
      bedtimeTarget = json['bedtimeTarget'] as int?,
      usualWake = json['wakeSource'] == 'observed',
      direction = WellnessDirection.fromJson(json['direction']);

  final DateTime date;
  final RhythmNight? night;
  final List<RhythmNight> nights;
  final int referenceNights;
  final int? shift, variability, midpoint, wake, bedtimeTarget;
  final bool usualWake;
  final WellnessDirection direction;
}

class WellnessRepository {
  WellnessRepository({AppConfig? config, required this.demo})
    : _client = ApiClient.configured(config: config),
      _token = AuthSession.instance.accessToken;

  final ApiClient _client;
  final String? _token;
  final bool demo;
  static const _base = '/me/health-data';

  Future<MetabolismData> metabolism(DateTime date, bool atlas) async {
    final json = demo
        ? <String, dynamic>{
            'day': {'date': diaryDate(date)},
          }
        : await _experience('metabolism', date, atlas);
    return MetabolismData(json);
  }

  Future<RhythmData> rhythm(DateTime date, bool atlas) async {
    final json = demo
        ? <String, dynamic>{'date': diaryDate(date)}
        : await _experience('rhythm', date, atlas);
    return RhythmData(json);
  }

  Future<Json> _experience(String type, DateTime date, bool atlas) async {
    final token = _token;
    final key = diaryDate(date);
    if (token == null) throw const ApiException('Authentication required');
    final json = await _client.request(
      'GET',
      '$_base/$type/experience',
      expectedAccessToken: token,
      queryParameters: {
        'date': key,
        'timezone': localIanaTimezone(),
        if (atlas) 'direction': 'true',
      },
    );
    if ((json['date'] ?? fields(json['day'])['date']) != key) {
      throw const ApiException('Unexpected statistics date');
    }
    return json;
  }

  Future<void> saveNutrition(NutritionSettings settings) async {
    final token = _token;
    if (demo || token == null) {
      throw const ApiException('Authentication required');
    }
    await _client.request(
      'PUT',
      '$_base/metabolism/preferences',
      expectedAccessToken: token,
      body: settings.toJson(),
    );
  }

  void dispose() => _client.close();
}
