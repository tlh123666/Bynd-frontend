import '../../../core/network/api_client.dart';
import '../../../core/utils/local_timezone.dart';
import '../../vitality/data/demo_vitality_repository.dart';
import '../../vitality/domain/vitality_models.dart';
import '../../wellness/data/wellness_repository.dart';
import '../domain/home_models.dart';

class HomeHealthPanelDetails {
  const HomeHealthPanelDetails({
    this.recovery,
    this.energy,
    this.rhythm,
    this.metabolism,
    this.incomplete = false,
  });

  final double? recovery, energy;
  final RhythmData? rhythm;
  final MetabolismData? metabolism;
  final bool incomplete;

  static Future<HomeHealthPanelDetails> load(
    ApiClient client,
    DateTime day, {
    required String? accessToken,
  }) async {
    final date = homeDateKey(day);
    final timezone = localIanaTimezone();
    var incomplete = false;

    Future<T?> read<T>(
      String path,
      T? Function(Map<String, dynamic>) parse, {
      bool vitality = false,
    }) async {
      try {
        final json = await client.request(
          'GET',
          '/me/health-data/$path/experience',
          queryParameters: {
            'date': date,
            'timezone': timezone,
            if (vitality) 'days': '7',
          },
          expectedAccessToken: accessToken,
        );
        if ((json['date'] ?? fields(json['day'])['date']) != date) {
          incomplete = true;
          return null;
        }
        return parse(json);
      } on ApiException {
        incomplete = true;
        return null;
      } on FormatException {
        incomplete = true;
        return null;
      } on TypeError {
        incomplete = true;
        return null;
      }
    }

    final (recovery, energy, rhythm, metabolism) = await (
      read(
        'vitality/recovery',
        (json) => healthPanelScore(json['score']),
        vitality: true,
      ),
      read(
        'vitality/energy',
        (json) => healthPanelScore(json['score']),
        vitality: true,
      ),
      read('rhythm', RhythmData.new),
      read('metabolism', MetabolismData.new),
    ).wait;
    return HomeHealthPanelDetails(
      recovery: recovery,
      energy: energy,
      rhythm: rhythm,
      metabolism: metabolism,
      incomplete: incomplete,
    );
  }

  static Future<HomeHealthPanelDetails> demo(
    DateTime day,
    DateTime today,
  ) async {
    final repository = DemoVitalityRepository(clock: () => today);
    final (recovery, energy) = await (
      repository.load(VitalityKind.recovery, day),
      repository.load(VitalityKind.energy, day),
    ).wait;
    final isToday = day == homeDay(today);
    final date = homeDateKey(day);
    return HomeHealthPanelDetails(
      recovery: recovery.score,
      energy: energy.score,
      rhythm: RhythmData({
        'date': date,
        'night': {
          'date': date,
          'timezone': 'America/Sao_Paulo',
          'bedtime': isToday ? 1390 : 1410,
          'wake': isToday ? 438 : 384,
          'midpoint': isToday ? 194 : 177,
          'asleep': isToday ? 462 : 374,
        },
        'shiftMinutes': isToday ? 29 : 12,
        'baselineMidpoint': 165,
      }),
    );
  }
}
