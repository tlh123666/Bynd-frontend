import 'package:new_jcvital/core/auth/auth_token_store.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/activity/presentation/models/exercise_catalog_item.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/exercise_anatomy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 存储的画稿是「透明底 + 深灰剪影」，直接贴在近黑的卡片上几乎看不见，
/// 所以渲染时按设计稿的浅色油墨统一上色。这两条断言防的是有人顺手删掉
/// `color`/`colorBlendMode`，或者把兜底图标也一起染了。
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

  testWidgets('画稿按设计稿的浅色油墨绘制', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ExerciseAnatomy(exercise: item, size: 40)),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.color, AppColors.textPrimary);
    expect(image.colorBlendMode, BlendMode.srcIn);
  });

  testWidgets('没有画稿时不请求图片，直接给兜底图标', (tester) async {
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
        home: Scaffold(body: ExerciseAnatomy(exercise: withoutArtwork, size: 40)),
      ),
    );

    expect(find.byType(Image), findsNothing);
    final icon = tester.widget<Icon>(find.byType(Icon));
    // 兜底图标保持 muted 色，不跟着画稿一起被染成浅色。
    expect(icon.color, AppColors.textMuted);
  });
}
