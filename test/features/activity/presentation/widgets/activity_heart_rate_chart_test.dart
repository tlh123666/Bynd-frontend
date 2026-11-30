import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_heart_rate_chart.dart';

void main() {
  testWidgets('没有有效采样时保留空状态，不绘制曲线', (tester) async {
    final now = DateTime.utc(2026, 1, 1, 12);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivityHeartRateChart(
            now: now,
            samples: [
              ActivityHeartRateSample(
                now.subtract(const Duration(minutes: 11)),
                120,
              ),
              ActivityHeartRateSample(now, 0),
              ActivityHeartRateSample(now.add(const Duration(seconds: 1)), 130),
              ActivityHeartRateSample(now, double.nan),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Histórico cardíaco indisponível'), findsOneWidget);
    expect(find.byKey(const ValueKey('heart-chart-trace')), findsNothing);
    expect(find.text('−10 min'), findsOneWidget);
    expect(find.text('agora'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('数据出现前后图表绘图区保持同一尺寸', (tester) async {
    final now = DateTime.utc(2026, 1, 1, 12);
    Widget chart(List<ActivityHeartRateSample> samples) => MaterialApp(
      home: Scaffold(
        body: ActivityHeartRateChart(samples: samples, now: now),
      ),
    );
    await tester.pumpWidget(chart(const []));
    final before = tester.getSize(
      find.byKey(const ValueKey('heart-chart-grid')),
    );
    await tester.pumpWidget(chart([ActivityHeartRateSample(now, 115)]));
    expect(
      tester.getSize(find.byKey(const ValueKey('heart-chart-grid'))),
      before,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('小屏放大字体时有数据图表不溢出', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.utc(2026, 1, 1, 12);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: ActivityHeartRateChart(
            now: now,
            samples: [
              ActivityHeartRateSample(
                now.subtract(const Duration(seconds: 10)),
                95,
              ),
              ActivityHeartRateSample(now, 135),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('有效采样显示曲线并排除窗口外和无效数值', (tester) async {
    final now = DateTime.utc(2026, 1, 1, 12);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivityHeartRateChart(
            now: now,
            samples: [
              ActivityHeartRateSample(
                now.subtract(const Duration(minutes: 11)),
                500,
              ),
              ActivityHeartRateSample(
                now.subtract(const Duration(seconds: 20)),
                110,
              ),
              ActivityHeartRateSample(
                now.subtract(const Duration(seconds: 10)),
                0,
              ),
              ActivityHeartRateSample(now, 120),
            ],
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('heart-chart-trace')), findsOneWidget);
    expect(find.text('Histórico cardíaco indisponível'), findsNothing);
    expect(find.text('500'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
