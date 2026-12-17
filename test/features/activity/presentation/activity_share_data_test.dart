import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_share_data.dart';

void main() {
  testWidgets('short GPS distances keep precision without estimating a pace', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final result = ActivityShareData.fromSession(
      tester.element(find.byType(SizedBox).first),
      {'distanceMeters': 13, 'durationMilliseconds': 119000},
    );
    expect(result.distanceKm, '0.013');
    expect(result.pace, isNull);
    expect(result.duration, '1:59');
  });
  testWidgets('缺失或无效指标显示占位，零时长保留', (tester) async {
    ActivityShareData? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            result = ActivityShareData.fromSession(context, {
              'activityName': '  ',
              'durationMilliseconds': 0,
              'trainingLoad': double.nan,
              'averageHeartRate': double.infinity,
            });
            return const SizedBox();
          },
        ),
      ),
    );
    expect(result!.name, '—');
    expect(result!.date, '—');
    expect(result!.time, '—');
    expect(result!.duration, contains('0'));
    expect(result!.load, isNull);
    expect(result!.averageHeartRate, isNull);
  });
}
