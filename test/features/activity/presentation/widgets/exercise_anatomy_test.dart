import 'package:new_jcvital/core/auth/auth_token_store.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/activity/presentation/models/exercise_catalog_item.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/exercise_anatomy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 画稿是「深灰填充 + 3.2px 浅色描边」，缩到 40px 时描边不足一个像素，
/// 在近黑的列表行上只有约 1.5:1 的对比度。渲染时套一条单调提亮曲线
/// （`out = 1.6 * in + 30`，只作用于 RGB）把它拉回约 4.6:1，同时保留层次。
///
/// 这里锁住两件事：曲线本身别被随手改掉，以及没有画稿时不请求图片、
/// 兜底图标保持 muted 色（不能被滤镜一起提亮）。
void main() {
  const item = ExerciseCatalogItem(
    id: 'supino',
    name: 'Supino reto com barra',
    iconKey: 'supino',
    iconUrl: '/exercise-catalog/supino/image',
    muscles: ['Peito'],
    equipment: 'Barra',
    group: 'Peito',
    tip: 'Escápulas juntas.',
    level: 'Iniciante',
    unit: 'reps',
    bodyweight: false,
  );

  setUp(() => AuthTokenStore.instance.setAccessToken('test-token'));
  tearDown(() => AuthTokenStore.instance.clear());

  test('提亮曲线只动 RGB，保留 alpha', () {
    const expected = ColorFilter.matrix(<double>[
      1.6, 0, 0, 0, 30, //
      0, 1.6, 0, 0, 30, //
      0, 0, 1.6, 0, 30, //
      0, 0, 0, 1, 0, //
    ]);
    expect(ExerciseAnatomy.artworkLift, expected);
  });

  testWidgets('有画稿时渲染图片而不是兜底图标', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ExerciseAnatomy(exercise: item, size: 40)),
      ),
    );

    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('没有画稿时不请求图片，直接给 muted 兜底图标', (tester) async {
    const withoutArtwork = ExerciseCatalogItem(
      id: 'peck-deck',
      name: 'Voador (peck deck)',
      muscles: ['Peito'],
      equipment: 'Máquina',
      group: 'Peito',
      tip: 'Feche os braços.',
      level: 'Iniciante',
      unit: 'reps',
      bodyweight: false,
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ExerciseAnatomy(exercise: withoutArtwork, size: 40),
        ),
      ),
    );

    expect(find.byType(Image), findsNothing);
    final icon = tester.widget<Icon>(find.byType(Icon));
    // 兜底图标保持 muted 色，不跟着画稿一起被提亮。
    expect(icon.color, AppColors.textMuted);
  });
}
