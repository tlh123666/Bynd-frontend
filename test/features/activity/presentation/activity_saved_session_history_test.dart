import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/activity/data/activity_workout_history_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/data/local_activity_session_store.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_history_page.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_saved_session_sheet.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('本地保存的会话可从历史列表重新打开', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await LocalActivitySessionStore(null).save({
      'activityId': 'corrida',
      'activityName': 'Treino real',
      'durationMilliseconds': 120000,
      'effort': 7,
      'completedSets': 3,
      'endedAt': '2026-12-01T12:00:00Z',
    });
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: ActivityHistoryPage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Treino real'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Treino real'));
    await tester.pumpAndSettle();
    expect(find.text('Treino salvo neste dispositivo'), findsWidgets);
    expect(find.text('00:02:00'), findsOneWidget);
    expect(find.text('7 / 10'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Opções'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar atividade'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Esta atividade será removida deste dispositivo. Isso não pode ser desfeito.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Apagar'));
    await tester.pumpAndSettle();
    expect(find.text('Treino real'), findsNothing);
    expect(await LocalActivitySessionStore(null).load(), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'opens a synced manual workout with its recorded distance and effort',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final detail = {
        'id': 'manual-record',
        'activityId': 'corrida',
        'startAt': '2026-12-01T10:00:00Z',
        'endAt': '2026-12-01T10:45:00Z',
        'activeSeconds': 2700,
        'durationMilliseconds': 2700000,
        'source': 'manual',
        'distanceMeters': 5000,
        'distanceSource': 'manual',
        'effort': 6,
      };
      final client = ApiClient(
        baseUrl: Uri.parse('https://unit.example/api/v1'),
        tokenProvider: () async => 'fixture-token',
        client: MockClient((request) async {
          final data = request.url.path.endsWith('/manual-record')
              ? detail
              : {
                  'items': [detail],
                };
          return http.Response(jsonEncode({'code': 200, 'data': data}), 200);
        }),
      );
      addTearDown(client.close);
      tester.view.physicalSize = const Size(400, 804);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('pt', 'BR'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ActivityHistoryPage(
            historyService: ActivityWorkoutHistoryService(client: client),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Corrida'));
      await tester.tap(find.text('Corrida'));
      await tester.pumpAndSettle();
      final sheet = find.byType(ActivitySavedSessionSheet);
      // 服务端记录不再用 readOnly 传参，而是带 remoteOnly 标记的快照：
      // 面板据此隐藏「仅保存在本设备」、不读本地草稿、保存时走远端 PUT。
      expect(
        tester.widget<ActivitySavedSessionSheet>(sheet).session['remoteOnly'],
        isTrue,
      );
      expect(find.text('5,00 km'), findsOneWidget);
      expect(find.text('6 / 10'), findsOneWidget);
      expect(await LocalActivitySessionStore(null).load(), isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('本地记录在列表里按同一公式显示负荷', (tester) async {
    // 还没同步的记录没有服务端 load，但列表仍要显示 carga：用与后端一致的
    // effort × 有效分钟 补算，否则同一页上两种来源的数字口径会打架。
    SharedPreferences.setMockInitialValues({});
    await LocalActivitySessionStore(null).save({
      'activityId': 'corrida',
      'activityName': 'Treino com carga',
      'durationMilliseconds': 600000,
      'effort': 8,
      'endedAt': '2026-12-01T12:00:00Z',
    });
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: ActivityHistoryPage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Treino com carga'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // 8 × 10 min = 80
    expect(find.text('80'), findsOneWidget);
    expect(find.text('carga'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

}
