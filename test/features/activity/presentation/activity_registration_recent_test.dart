import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/activity/data/activity_type_directory_service.dart';
import 'package:new_jcvital/features/activity/data/activity_workout_history_service.dart';
import 'package:new_jcvital/features/activity/data/local_activity_session_store.dart';
import '../fixtures/activity_type_catalog.dart';
import 'package:new_jcvital/features/activity/domain/services/activity_training_scope.dart';
import 'package:new_jcvital/features/activity/presentation/localization/activity_type_localizations.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_registration_sheet.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_selection_sheet.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../activity_type_directory_test_support.dart';

/// 「最近使用」以前只读本机存储：换设备、重装后这块是空的，补录的旧活动
/// 还会因为写入顺序跑到最前面。这组用例钉住三条来源规则——
/// 服务端按最近一次训练时间排序、本地补上还没同步的、接口挂了不能把区块清空。
void main() {
  late AppLocalizations strings;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    strings = await AppLocalizations.delegate.load(const Locale('pt', 'BR'));
    ActivityDirectoryStore.instance.resetForTesting();
    ActivityTypeDirectoryService.testLoader = testActivityTypeDirectory;
    await ActivityDirectoryStore.instance.ensureLoaded(locale: 'pt_BR');
  });

  tearDown(() {
    ActivityTypeDirectoryService.testLoader = null;
    ActivityDirectoryStore.instance.resetForTesting();
    ActivityTrainingScope.resetForTesting();
  });

  String nameOf(String id) => activityTypeLocalizedName(
    ActivityDirectoryStore.instance.findById(id) ??
        ActivityTypeCatalog.findById(id)!,
    strings,
  );

  ActivityWorkoutHistoryService serviceReturning(
    List<Map<String, String>> items, {
    int status = 200,
  }) {
    final client = ApiClient(
      baseUrl: Uri.parse('https://unit.example/api/v1'),
      tokenProvider: () async => 'fixture-token',
      client: MockClient(
        (request) async => http.Response(
          jsonEncode({
            'code': status,
            'msg': 'OK',
            'data': {'items': items},
          }),
          status,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
    addTearDown(client.close);
    return ActivityWorkoutHistoryService(client: client);
  }

  Future<void> pumpSheet(
    WidgetTester tester,
    ActivityWorkoutHistoryService service,
  ) async {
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
          body: ActivityRegistrationSheet(
            initialDay: 1,
            initialType: ActivityDirectoryStore.instance.findById('corrida')!,
            historyService: service,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<List<String>> openPicker(WidgetTester tester) async {
    // 点运动类型那一行，打开选择页并读它收到的最近列表。
    await tester.tap(find.byKey(const Key('registration-modality')));
    await tester.pumpAndSettle();
    final sheet = tester.widget<ActivitySelectionSheet>(
      find.byType(ActivitySelectionSheet),
    );
    return sheet.recentIds ?? const [];
  }

  testWidgets('服务端最近使用决定默认选中的类型', (tester) async {
    await pumpSheet(
      tester,
      serviceReturning([
        {'activityId': 'natacao', 'iconKey': 'swimmer', 'name': 'Natação'},
        {
          'activityId': 'musculacao',
          'iconKey': 'dumbbell',
          'name': 'Musculação',
        },
      ]),
    );
    // 默认类型从 corrida 换成服务端给的第一个，说明接口结果真的生效了。
    expect(find.text(nameOf('natacao')), findsWidgets);
    expect(find.text(nameOf('corrida')), findsNothing);
  });

  testWidgets('接口失败时保留本地记录，最近区块不清空', (tester) async {
    await LocalActivitySessionStore(null).save({
      'activityId': 'ciclismo',
      'activityName': 'Pedal',
      'durationMilliseconds': 600000,
      'effort': 5,
      'startedAt': '2026-12-08T09:00:00Z',
      'endedAt': '2026-12-08T09:10:00Z',
    });
    await pumpSheet(tester, serviceReturning(const [], status: 500));
    expect(find.text(nameOf('ciclismo')), findsWidgets);
  });

  testWidgets('本地按开始时间排序，而不是按写入顺序', (tester) async {
    final store = LocalActivitySessionStore(null);
    // 先写今天的划船、再补录昨天的骑行：存储会 insert 到头部，
    // 于是写入顺序是 [骑行, 划船]，但开始时间是划船更新。
    await store.save({
      'activityId': 'remo',
      'activityName': 'Remo',
      'durationMilliseconds': 600000,
      'effort': 5,
      'startedAt': '2026-12-08T09:00:00Z',
      'endedAt': '2026-12-08T09:10:00Z',
    });
    await store.save({
      'activityId': 'ciclismo',
      'activityName': 'Pedal',
      'durationMilliseconds': 600000,
      'effort': 5,
      'startedAt': '2026-12-07T09:00:00Z',
      'endedAt': '2026-12-07T09:10:00Z',
    });

    await pumpSheet(tester, serviceReturning(const []));
    final recent = await openPicker(tester);
    expect(recent.first, 'remo');
    expect(recent, contains('ciclismo'));
  });

  testWidgets('服务端结果在前，本地未同步的类型补在后面', (tester) async {
    await LocalActivitySessionStore(null).save({
      'activityId': 'ciclismo',
      'activityName': 'Pedal',
      'durationMilliseconds': 600000,
      'effort': 5,
      'startedAt': '2026-12-08T09:00:00Z',
      'endedAt': '2026-12-08T09:10:00Z',
    });
    await pumpSheet(
      tester,
      serviceReturning([
        {'activityId': 'natacao', 'iconKey': 'swimmer', 'name': 'Natação'},
      ]),
    );
    final recent = await openPicker(tester);
    // 本地的骑行还没上传，服务端不认识它；两条都要在，且服务端优先。
    expect(recent, ['natacao', 'ciclismo']);
  });

  testWidgets('最近使用最多四条', (tester) async {
    final store = LocalActivitySessionStore(null);
    for (final id in ['remo', 'ciclismo', 'natacao', 'corrida', 'caminhada']) {
      await store.save({
        'activityId': id,
        'activityName': id,
        'durationMilliseconds': 600000,
        'effort': 5,
        'startedAt': '2026-12-08T09:00:00Z',
        'endedAt': '2026-12-08T09:10:00Z',
      });
    }
    await pumpSheet(tester, serviceReturning(const []));
    final recent = await openPicker(tester);
    // 全部 startedAt 相同，稳定排序保留存储顺序，取前四条。
    expect(recent, hasLength(4));
  });
}
