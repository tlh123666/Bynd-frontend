import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/domain/models/activity_type.dart';
import 'package:new_jcvital/features/activity/domain/services/activity_training_scope.dart';

void main() {
  setUp(() => ActivityTrainingScope.resetForTesting());
  tearDown(() => ActivityTrainingScope.resetForTesting());

  group('ActivityTrainingScope without a loaded directory', () {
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

    test('counts unmapped nonempty legacy IDs as training', () {
      expect(ActivityTrainingScope.isTrainingId('legacy-run'), isTrue);
    });

    test(
      'excludes missing and empty activity types, like the backend scope',
      () {
        expect(ActivityTrainingScope.isTrainingId(null), isFalse);
        expect(ActivityTrainingScope.isTrainingId(''), isFalse);
        expect(
          ActivityTrainingScope.isTrainingSession({'isTraining': true}),
          isFalse,
        );
        expect(
          ActivityTrainingScope.isTrainingSession({'activityId': ''}),
          isFalse,
        );
      },
    );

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

  group('ActivityTrainingScope with a server directory', () {
    ActivityType serverType(
      String id, {
      ActivityCategory category = ActivityCategory.other,
      bool? isTraining,
    }) {
      return ActivityType(
        id: id,
        category: category,
        livePageFamily: ActivityLivePageFamily.overview,
        displayName: id,
        isTrainingOverride: isTraining,
      );
    }

    test('operator edits to isTraining override the bundled catalog', () {
      ActivityTrainingScope.applyDirectory([
        serverType('sauna', isTraining: true),
        serverType('corrida', isTraining: false),
      ]);

      expect(ActivityTrainingScope.isTrainingId('sauna'), isTrue);
      expect(ActivityTrainingScope.isTrainingId('corrida'), isFalse);
    });

    test('newly added server activities are classified by their flag', () {
      ActivityTrainingScope.applyDirectory([
        serverType(
          'new-recovery',
          category: ActivityCategory.recovery,
          isTraining: false,
        ),
        serverType(
          'new-workout',
          category: ActivityCategory.strength,
          isTraining: true,
        ),
      ]);

      // Neither id is in the bundled catalog, but the server snapshot decides.
      expect(ActivityTrainingScope.isTrainingId('new-recovery'), isFalse);
      expect(ActivityTrainingScope.isTrainingId('new-workout'), isTrue);
    });

    test('a full replace removes disabled activities from the server view', () {
      ActivityTrainingScope.applyDirectory([
        serverType('sauna', isTraining: true),
      ]);
      expect(ActivityTrainingScope.isTrainingId('sauna'), isTrue);

      // Second snapshot no longer contains sauna (disabled server-side).
      ActivityTrainingScope.applyDirectory([
        serverType(
          'corrida',
          category: ActivityCategory.cardio,
          isTraining: true,
        ),
      ]);
      // Falls back to the bundled catalog, where sauna is non-training.
      expect(ActivityTrainingScope.isTrainingId('sauna'), isFalse);
    });

    test('old sessions without a saved flag follow the server directory', () {
      ActivityTrainingScope.applyDirectory([
        serverType('sauna', isTraining: true),
      ]);

      expect(
        ActivityTrainingScope.isTrainingSession({'activityId': 'sauna'}),
        isTrue,
      );
      // A current server flag also reclassifies records saved before an
      // operator changed the activity type.
      expect(
        ActivityTrainingScope.isTrainingSession({
          'activityId': 'sauna',
          'isTraining': false,
        }),
        isTrue,
      );
      ActivityTrainingScope.applyDirectory([
        serverType('corrida', isTraining: false),
      ]);
      expect(
        ActivityTrainingScope.isTrainingSession({
          'activityId': 'corrida',
          'isTraining': true,
        }),
        isFalse,
      );
      expect(
        ActivityTrainingScope.isTrainingSession({
          'activityId': '',
          'isTraining': true,
        }),
        isFalse,
      );
    });
  });
}
