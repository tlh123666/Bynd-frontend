import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/domain/services/activity_training_scope.dart';

void main() {
  group('ActivityTrainingScope', () {
    test('excludes recovery and daily catalog entries', () {
      expect(ActivityTrainingScope.isTrainingId('sauna'), isFalse);
      expect(ActivityTrainingScope.isTrainingId('massagem'), isFalse);
      expect(ActivityTrainingScope.isTrainingId('fisioterapia'), isFalse);
      expect(ActivityTrainingScope.isTrainingId('trajeto'), isFalse);
      expect(ActivityTrainingScope.isTrainingId('limpeza'), isFalse);
    });

    test('keeps training activities including breathing', () {
      expect(ActivityTrainingScope.isTrainingId('corrida'), isTrue);
      expect(ActivityTrainingScope.isTrainingId('musculacao'), isTrue);
      expect(ActivityTrainingScope.isTrainingId('respiracao'), isTrue);
    });

    test('counts unmapped legacy IDs as training, like the backend scope', () {
      expect(ActivityTrainingScope.isTrainingId('legacy-run'), isTrue);
      expect(ActivityTrainingScope.isTrainingId(null), isTrue);
      expect(ActivityTrainingScope.isTrainingId(''), isTrue);
    });

    test('saved session uses persisted flag then falls back to catalog', () {
      expect(
        ActivityTrainingScope.isTrainingSession({
          'activityId': 'sauna',
          'isTraining': true,
        }),
        isTrue,
      );
      expect(
        ActivityTrainingScope.isTrainingSession({
          'activityId': 'corrida',
          'isTraining': false,
        }),
        isFalse,
      );
      expect(
        ActivityTrainingScope.isTrainingSession({'activityId': 'sauna'}),
        isFalse,
      );
      expect(
        ActivityTrainingScope.isTrainingSession({'activityId': 'corrida'}),
        isTrue,
      );
    });
  });
}
