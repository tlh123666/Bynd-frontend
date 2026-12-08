import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/data/activity_workout_history_service.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_workout_load_trend_card.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

/// 卡片只负责渲染服务端的判定结果，自己不重新算基线。
///
/// 服务端的两道门是：28 天基线里至少 14 天可用（`baselineValidDays`），
/// 且其中至少 7 天有评分训练（`baselineScoredDays`）；两者都过才给
/// `normalLow/normalHigh`。这组用例就是钉住「没有区间时该说哪句话」——
/// 用户看到的提示取决于**卡在哪一道门**，说错会让人一直补错东西。
void main() {
  ActivityWorkoutLoadDay day(
    String date,
    int load, {
    int scored = 1,
    int unscored = 0,
  }) => ActivityWorkoutLoadDay(
    date: date,
    load: load,
    scoredSessions: scored,
    unscoredSessions: unscored,
  );

  ActivityWorkoutLoadTrend trend({
    List<ActivityWorkoutLoadDay>? items,
    int? normalLow,
    int? normalHigh,
    int days = 7,
    int baselineDays = 28,
    int baselineValidDays = 28,
    int baselineScoredDays = 10,
  }) => ActivityWorkoutLoadTrend(
    algorithmVersion: 2,
    days: days,
    baselineDays: baselineDays,
    baselineValidDays: baselineValidDays,
    baselineScoredDays: baselineScoredDays,
    normalLow: normalLow,
    normalHigh: normalHigh,
    items:
        items ??
        [
          day('2026-12-02', 270),
          day('2026-12-03', 0),
          day('2026-12-04', 480),
          day('2026-12-05', 0),
          day('2026-12-06', 360),
          day('2026-12-07', 0),
          day('2026-12-08', 540),
        ],
  );

  Future<void> pumpCard(
    WidgetTester tester, {
    ActivityWorkoutLoadTrend? data,
    bool loading = false,
    bool unavailable = false,
    VoidCallback? onRetry,
  }) async {
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ActivityWorkoutLoadTrendCard(
              trend: data,
              loading: loading,
              unavailable: unavailable,
              onRetry: onRetry ?? () {},
            ),
          ),
        ),
      ),
    );
    // 进度条是不停的动画，pumpAndSettle 永远等不到静止；加载态只推一帧。
    if (loading) {
      await tester.pump();
    } else {
      await tester.pumpAndSettle();
    }
  }

  testWidgets('有个人区间时显示区间并标注"你的习惯范围"', (tester) async {
    await pumpCard(tester, data: trend(normalLow: 200, normalHigh: 500));
    expect(find.text('Carga dos treinos'), findsOneWidget);
    expect(find.text('Esforço × minutos ativos'), findsOneWidget);
    expect(find.text('200–500'), findsOneWidget);
    expect(find.text('Sua faixa habitual'), findsOneWidget);
    // 有区间就不该再催用户补基线。
    expect(find.textContaining('/28'), findsNothing);
    expect(
      find.text(
        'Avalie pelo menos 7 dias de treino no período-base para formar sua faixa pessoal.',
      ),
      findsNothing,
    );
  });

  testWidgets('基线可用天数不足 14 天时显示进度而不是催评分', (tester) async {
    await pumpCard(
      tester,
      data: trend(baselineValidDays: 13, baselineScoredDays: 0),
    );
    // 卡在第一道门：先把可用天数补到 14 天，这时催"补评分"是错的。
    expect(find.textContaining('(13/28)'), findsOneWidget);
    expect(
      find.text(
        'Avalie pelo menos 7 dias de treino no período-base para formar sua faixa pessoal.',
      ),
      findsNothing,
    );
    expect(find.text('—'), findsNothing);
  });

  testWidgets('基线够 14 天但评分天数不足时提示补评分', (tester) async {
    await pumpCard(
      tester,
      data: trend(baselineValidDays: 28, baselineScoredDays: 6),
    );
    // 第二道门：天数够了，缺的是"给训练打分"。
    expect(
      find.text(
        'Avalie pelo menos 7 dias de treino no período-base para formar sua faixa pessoal.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('/28'), findsNothing);
  });

  testWidgets('区间下界为 0 时仍然渲染，不把 0 当成缺失值', (tester) async {
    await pumpCard(tester, data: trend(normalLow: 0, normalHigh: 0));
    // 0 是合法的基线值（基线期只过一次很轻的训练），不能因为 falsy 就吞掉。
    expect(find.text('0–0'), findsOneWidget);
    expect(find.text('Sua faixa habitual'), findsOneWidget);
  });

  testWidgets('完全没有训练数据时提示基线还在建设中', (tester) async {
    await pumpCard(
      tester,
      data: trend(items: const [], baselineValidDays: 0, baselineScoredDays: 0),
    );
    expect(
      find.text('Sua faixa pessoal aparece após 14 dias confiáveis.'),
      findsOneWidget,
    );
    // 空列表不画柱子，也就没有日期标签。
    expect(find.text('12-02'), findsNothing);
  });

  testWidgets('加载中显示进度条，不显示不可用提示', (tester) async {
    await pumpCard(tester, loading: true);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Tendência de carga indisponível.'), findsNothing);
  });

  testWidgets('接口失败时可重试且只回调一次', (tester) async {
    var retries = 0;
    await pumpCard(tester, unavailable: true, onRetry: () => retries++);
    expect(find.text('Tendência de carga indisponível.'), findsOneWidget);
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    expect(retries, 1);
  });

  testWidgets('存在未评分训练时说明它们不进计算', (tester) async {
    await pumpCard(
      tester,
      data: trend(
        normalLow: 200,
        normalHigh: 500,
        items: [
          day('2026-12-07', 270),
          day('2026-12-08', 300, scored: 0, unscored: 2),
        ],
      ),
    );
    expect(
      find.text('Treinos sem avaliação de esforço não entram no cálculo.'),
      findsOneWidget,
    );
  });

  testWidgets('日期标签只显示月日，避免七天标签互相挤压', (tester) async {
    await pumpCard(tester, data: trend(normalLow: 200, normalHigh: 500));
    expect(find.text('12-02'), findsOneWidget);
    expect(find.text('12-08'), findsOneWidget);
    // 完整 ISO 日期不应出现在柱状图下方。
    expect(find.text('2026-12-02'), findsNothing);
  });

  testWidgets('负荷数字按界面语言分组', (tester) async {
    await pumpCard(
      tester,
      data: trend(
        normalLow: 200,
        normalHigh: 500,
        items: [day('2026-12-08', 1200)],
      ),
    );
    // pt-BR 用点做千分位；写成 1200 会让四位数柱子显示成"1200"。
    expect(find.text('1.200'), findsOneWidget);
  });
}
