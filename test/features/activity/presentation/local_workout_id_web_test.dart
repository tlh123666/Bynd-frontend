import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/data/local_workout_store.dart';

void main() {
  test('Web 可连续创建不同的本地训练计划标识', () {
    final ids = <String>{};
    for (var i = 0; i < 100; i++) {
      ids.add(LocalWorkoutPlan(name: 'Treino', exercises: []).id);
    }
    expect(ids, hasLength(100));
    expect(ids.every((id) => id.startsWith('local:')), isTrue);
  });
}
