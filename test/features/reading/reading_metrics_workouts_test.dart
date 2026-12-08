import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/domain/services/activity_training_scope.dart';
import 'package:new_jcvital/features/reading/data/reading_metrics.dart';
import 'package:new_jcvital/features/reading/domain/reading_article.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const userId = 'user-reading-workouts';
  final key =
      'activity.sessions.v1.${base64Url.encode(utf8.encode('user:$userId'))}';
  final today = DateTime(2026, 12, 8, 12);

  Future<void> seedSessions(List<Map<String, dynamic>> rows) async {
    SharedPreferences.setMockInitialValues({key: jsonEncode(rows)});
  }

  Future<num?> todayWorkouts() async {
    final trend = await ReadingMetrics.load(
      ReadingMetric.workouts,
      date: today,
      userId: userId,
      demo: false,
    );
    return trend?.days.last;
  }

  setUp(() => ActivityTrainingScope.resetForTesting());
  tearDown(() => ActivityTrainingScope.resetForTesting());

  testWidgets('a training activity without a saved flag is counted',
      (tester) async {
    await seedSessions([
      {
        'activityId': 'corrida',
        'startedAt': today.toUtc().toIso8601String(),
      },
    ]);

    expect(await todayWorkouts(), 1);
  });

  testWidgets('a training activity explicitly marked non-training is excluded',
      (tester) async {
    await seedSessions([
      {
        'activityId': 'corrida',
        'isTraining': false,
        'startedAt': today.toUtc().toIso8601String(),
      },
    ]);

    expect(await todayWorkouts(), isNull);
  });

  testWidgets('a recovery activity marked training by the server is counted',
      (tester) async {
    // Operator edited sauna to count as training; no saved flag on the session.
    ActivityTrainingScope.applyServerFlags({'sauna': true});
    await seedSessions([
      {
        'activityId': 'sauna',
        'startedAt': today.toUtc().toIso8601String(),
      },
    ]);

    expect(await todayWorkouts(), 1);
  });
}
