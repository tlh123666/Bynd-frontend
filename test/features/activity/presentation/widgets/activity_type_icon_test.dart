import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/domain/models/activity_type.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_type_icon.dart';

void main() {
  testWidgets('图标优先使用后端 iconKey，而不是根据 activityId 推断', (
    tester,
  ) async {
    const type = ActivityType(
      id: 'server-managed-type',
      category: ActivityCategory.cardio,
      livePageFamily: ActivityLivePageFamily.overview,
      iconKey: 'runner',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: ActivityTypeIcon(type: type, fallback: Icons.ac_unit),
      ),
    );

    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.byIcon(Icons.ac_unit), findsNothing);
  });

  testWidgets('未知后端图标键使用调用方提供的安全兜底', (tester) async {
    const type = ActivityType(
      id: 'corrida',
      category: ActivityCategory.cardio,
      livePageFamily: ActivityLivePageFamily.overview,
      iconKey: 'future-icon',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: ActivityTypeIcon(type: type, fallback: Icons.ac_unit),
      ),
    );

    expect(find.byType(SvgPicture), findsNothing);
    expect(find.byIcon(Icons.ac_unit), findsOneWidget);
  });
}
