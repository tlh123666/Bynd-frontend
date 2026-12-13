import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_cumulative_chart.dart';

void main() {
  testWidgets('cumulative tooltip stays inside a narrow chart', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 280,
              child: ActivityCumulativeChart(
                points: [
                  ActivityCumulativePoint(740, 3700),
                  ActivityCumulativePoint(930, 100000),
                ],
                goal: 100000,
                unit: 'passos até aqui',
                locale: 'pt',
                zoomToLatest: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('100.000 passos até aqui'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
