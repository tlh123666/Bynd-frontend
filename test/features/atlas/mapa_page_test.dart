import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/atlas/application/atlas_scope.dart';
import 'package:new_jcvital/features/atlas/data/atlas_repository.dart';
import 'package:new_jcvital/features/atlas/data/models/mapa.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/mapa_content.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/mapa_page.dart';
import 'package:new_jcvital/features/membership/data/subscription_service.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Widget wrap([MapaContent? content, AtlasRepository? repository]) => MaterialApp(
    locale: const Locale('pt', 'BR'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    // 弧光有无限循环动画，测试里关掉动态效果才能 pumpAndSettle。
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: child!,
    ),
    home: repository == null
        ? MapaPage(content: content ?? MapaDemoContent.instance)
        : AtlasScope(
            repository: repository,
            child: MapaPage(content: content ?? MapaDemoContent.instance),
          ),
  );

  void tallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('新版 Mapa 主页面按参考稿显示完整区块', (tester) async {
    tallScreen(tester);
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(
      find.text('Seu mapa · últimos 37 dias'),
      findsOneWidget,
    );
    expect(
      find.text('A BYND achou 4 coisas que mexem na sua recuperação.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Ela cruzou seu sono, seus treinos e o que você marcou no diário. Uma quinta descoberta ainda está em teste.',
      ),
      findsOneWidget,
    );
    expect(find.text('Corpo e mente'), findsOneWidget);
    expect(find.byKey(const Key('mapa-body-mind-chart')), findsOneWidget);
    expect(find.text('Suas descobertas'), findsOneWidget);
    expect(find.byKey(const Key('mapa-bar-demo_deitar')), findsOneWidget);
    expect(find.text('Maior descoberta'), findsOneWidget);
    expect(find.text('Ver todas'), findsWidgets);
    expect(find.text('Lembrar às 22h30'), findsOneWidget);
    expect(find.text('CONFIRMADO'), findsNothing);
    expect(find.text('Perguntar ao Atlas'), findsNothing);
  });

  testWidgets('Como funciona 弹层展示三步说明与日记入口', (tester) async {
    tallScreen(tester);
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('mapa-how-it-works')));
    await tester.pumpAndSettle();

    expect(find.text('Como funciona'), findsWidgets);
    expect(find.text('EM 3 PASSOS'), findsOneWidget);
    expect(find.text('A pulseira mede'), findsOneWidget);
    expect(find.text('Você marca no diário'), findsOneWidget);
    expect(find.text('A BYND cruza tudo'), findsOneWidget);
    expect(find.text('Abrir o diário'), findsOneWidget);
  });

  testWidgets('Ver todas 打开分组发现页，并可打开每条发现详情', (tester) async {
    tallScreen(tester);
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('mapa-see-all')));
    await tester.tap(find.byKey(const Key('mapa-see-all')));
    await tester.pumpAndSettle();

    expect(
      find.text('Tudo o que a BYND já descobriu sobre você.'),
      findsOneWidget,
    );
    expect(find.text('TE AJUDAM'), findsOneWidget);
    expect(find.text('PESAM'), findsOneWidget);
    expect(find.text('EM TESTE'), findsWidgets);
    expect(find.byKey(const Key('mapa-filter-todas')), findsOneWidget);
    expect(find.byKey(const Key('mapa-discovery-demo_cafe')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('mapa-discovery-demo_cafe')));
    await tester.tap(find.byKey(const Key('mapa-discovery-demo_cafe')));
    await tester.pumpAndSettle();

    expect(find.text('Café depois das 15h'), findsWidgets);
    expect(find.text('No sono profundo'), findsNothing);
    expect(find.text('no sono profundo'), findsOneWidget);
    expect(
      find.text(
        'Em 3 de 10 observações, esse padrão apareceu junto com uma mudança no seu corpo.',
      ),
      findsOneWidget,
    );
    expect(find.text('Lembrar às 22h30'), findsOneWidget);
  });

  testWidgets('分组筛选只保留对应发现', (tester) async {
    tallScreen(tester);
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('mapa-see-all')));
    await tester.tap(find.byKey(const Key('mapa-see-all')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('mapa-filter-help')));
    await tester.pumpAndSettle();
    expect(find.text('TE AJUDAM'), findsOneWidget);
    expect(find.text('PESAM'), findsNothing);
    expect(find.text('EM TESTE'), findsNothing);
    expect(find.byKey(const Key('mapa-discovery-demo_deitar')), findsOneWidget);

    await tester.tap(find.byKey(const Key('mapa-filter-weigh')));
    await tester.pumpAndSettle();
    expect(find.text('PESAM'), findsOneWidget);
    expect(find.text('TE AJUDAM'), findsNothing);
    expect(
      find.byKey(const Key('mapa-discovery-demo_cafe')),
      findsOneWidget,
    );
  });

  testWidgets('提醒按钮在两种状态间切换并持久化', (tester) async {
    tallScreen(tester);
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Lembrar às 22h30'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('mapa-reminder')));
    await tester.tap(find.byKey(const Key('mapa-reminder')));
    await tester.pumpAndSettle();
    expect(find.text('Lembrete às 22h30'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('mapa_reminder_2230'), isTrue);
  });

  testWidgets('窄屏大字号下不出现渲染溢出', (tester) async {
    tester.view.physicalSize = const Size(720, 1440);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
        child: wrap(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('fromOverview 空响应是 forming 空态，不填演示数字', () {
    final content = MapaContent.fromOverview(
      MapaOverview.fromJson(<String, dynamic>{}),
    );
    expect(content.isEmpty, isTrue);
    expect(content.isPreliminary, isTrue);
    expect(content.heroScore, 0);
    expect(content.patterns, isEmpty);
    expect(content.testing, isEmpty);
    expect(content.forecasts, isEmpty);
    expect(content.earlySignal, isNull);
    expect(content.previewPoints, isEmpty);
    expect(content.mindBody, isEmpty);
    expect(content.discoveries, isEmpty);
  });

  test('fromOverview 把后端真实字段映射到页面数据', () {
    final content = MapaContent.fromOverview(
      MapaOverview.fromJson(<String, dynamic>{
        'generated_at': '2026-11-29T12:00:00Z',
        'current_state': <String, dynamic>{'sleep': 'stable'},
        'maturity': <String, dynamic>{
          'established_relationship_count': 2,
          'days_with_bynd': 21,
        },
        'focus_pattern': <String, dynamic>{
          'relationship_id': 'rel_1',
          'score': 8,
          'state': 'confirmed',
          'headline': 'Dormir cedo ajudou sua recuperação.',
          'evidence': <String, dynamic>{
            'matching': 9,
            'total': 12,
            'threshold': 70,
            'line': 'Em 9 de 12 noites …',
          },
          'action': <String, dynamic>{
            'suggested_reminder_time': '22h30',
            'hero_time': '23h15',
            'reminder_set': true,
            'explain_prompt': <String, dynamic>{
              'question': 'Por que 23h15?',
              'answer': 'Porque …',
              'followups': <String>['Como desacelerar?'],
            },
          },
          'journal_hint': <String, dynamic>{
            'text': 'Marque o café no Diário',
            'factors': <String>['caffeine_timing'],
          },
        },
        'relationships': <dynamic>[
          <String, dynamic>{
            'id': 'rel_1',
            'source': <String, dynamic>{
              'key': 'caffeine_timing',
              'name': 'caffeine timing',
              'category': 'lifestyle',
            },
            'target': <String, dynamic>{
              'key': 'sleep',
              'name': 'sleep',
              'category': 'sleep',
            },
            'direction': 'negative',
            'strength': 0.8,
            'state': 'established',
            'confidence': 'high',
            'title': 'Café depois das 15h',
            'icon': 'cafe',
            'effect': <String, dynamic>{
              'value': -28,
              'unit': 'min',
              'metric': 'sleep',
              'quality': 'high',
              'threshold': 70,
            },
            'evidence': <String, dynamic>{
              'occurrences': 12,
              'matching_occurrences': 9,
              'first_seen_at': '2026-11-02',
            },
          },
          <String, dynamic>{
            'id': 'rel_2',
            'state': 'emerging',
            'confidence': 'low',
            'title': 'Jantar tarde e recuperação',
            'icon': 'relo',
            'testing': <String, dynamic>{
              'status_label': 'Ganhando força',
              'remaining_occurrences': 3,
              'help_text': 'Marque no Diário.',
            },
            'evidence': <String, dynamic>{
              'occurrences': 3,
              'matching_occurrences': 2,
            },
          },
        ],
        'mind_body': <dynamic>[
          <String, dynamic>{
            'date': '2026-11-29',
            'mind': 22,
            'body': 78,
          },
          <String, dynamic>{
            'date': '2026-11-30',
            'mind': 28,
            'body': 72,
          },
        ],
        'forecasts': <dynamic>[
          <String, dynamic>{
            'id': 'fc_1',
            'when': 'Amanhã',
            'title': 'Recuperação provável',
            'predicted_value': 74,
            'unit': 'point',
            'condition': 'se deitar até 23h15',
            'basis': <String, dynamic>{
              'matching': 9,
              'total': 12,
              'text': '9 de 12 noites',
            },
            'relationship_id': 'rel_1',
            'positive': true,
          },
        ],
        'early_signal': null,
      }),
    );

    expect(content.isEmpty, isFalse);
    expect(content.isPreliminary, isFalse);
    expect(content.heroScore, 8);
    expect(content.heroTime, '23h15');
    expect(content.reminderTime, '22h30');
    expect(content.heroMatching, 9);
    expect(content.heroTotal, 12);
    expect(content.heroThreshold, 70);
    expect(content.reminderSet, isTrue);
    expect(content.focusRelationshipId, 'rel_1');
    expect(content.headlineText, 'Dormir cedo ajudou sua recuperação.');
    expect(content.evidenceText, 'Em 9 de 12 noites …');
    expect(content.diarySubText, 'Marque o café no Diário');
    expect(content.explainFollowups, hasLength(1));
    expect(content.patterns, hasLength(1));
    expect(content.patterns.first.titleKey, 'Café depois das 15h');
    expect(content.patterns.first.value, '−28');
    expect(content.patterns.first.unit, 'min');
    expect(content.testing, hasLength(1));
    expect(content.forecasts, hasLength(1));
    expect(content.forecasts.first.preliminary, isFalse);
    expect(content.forecasts.first.value, '+74');
    expect(content.confirmedCount, 2);
    expect(content.daysObserved, 21);
    expect(content.previewPoints, hasLength(2));
    expect(content.mindBody, hasLength(2));
    expect(content.mindBody.first.mind, 22);
    expect(content.mindBody.first.body, 78);
    expect(content.discoveries, hasLength(2));
    expect(
      content.discoveries.firstWhere((item) => item.id == 'rel_1').group,
      'weigh',
    );
    expect(
      content.discoveries.firstWhere((item) => item.id == 'rel_2').group,
      'testing',
    );
  });

  testWidgets('真实响应为 forming 时显示空态而不是演示数字', (tester) async {
    await tester.pumpWidget(
      wrap(
        MapaContent.fromOverview(
          MapaOverview.fromJson(<String, dynamic>{}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('O Mapa ainda está aprendendo'), findsOneWidget);
    expect(find.text('7'), findsNothing);
  });

  test('focus 缺失但已有关系时不算全空，也不算有主导模式', () {
    final content = MapaContent.fromOverview(
      MapaOverview.fromJson(<String, dynamic>{
        'relationships': <dynamic>[
          <String, dynamic>{
            'id': 'rel_1',
            'state': 'established',
            'title': 'Café depois das 15h',
            'evidence': <String, dynamic>{
              'occurrences': 12,
              'matching_occurrences': 9,
            },
          },
        ],
      }),
    );
    expect(content.hasFocusPattern, isFalse);
    expect(content.isEmpty, isFalse);
    expect(content.isPreliminary, isTrue);
    expect(content.patterns, hasLength(1));
    expect(content.heroScore, 0);
  });

  test('fromOverview 把 hrv 关系映射到 HRV 指标文案', () {
    final content = MapaContent.fromOverview(
      MapaOverview.fromJson(<String, dynamic>{
        'relationships': <dynamic>[
          <String, dynamic>{
            'id': 'rel_hrv',
            'state': 'established',
            'title': 'Álcool e VFC',
            'effect': <String, dynamic>{
              'value': -8,
              'unit': 'ms',
              'metric': 'hrv',
              'quality': 'high',
              'threshold': 55,
            },
            'evidence': <String, dynamic>{
              'occurrences': 8,
              'matching_occurrences': 7,
            },
          },
        ],
      }),
    );
    expect(content.patterns.single.metricKey, 'metricHrv');
  });

  testWidgets('样本不足但有发现时显示 PRELIMINAR，不显示演示数字', (tester) async {
    tallScreen(tester);
    final content = MapaContent.fromOverview(
      MapaOverview.fromJson(<String, dynamic>{
        'relationships': <dynamic>[
          <String, dynamic>{
            'id': 'rel_1',
            'state': 'established',
            'title': 'Café depois das 15h',
            'evidence': <String, dynamic>{
              'occurrences': 12,
              'matching_occurrences': 9,
            },
          },
        ],
      }),
    );
    await tester.pumpWidget(wrap(content));
    await tester.pumpAndSettle();

    expect(find.text('PRELIMINAR'), findsOneWidget);
    expect(find.text('CONFIRMADO'), findsNothing);
    expect(find.text('O Mapa ainda está aprendendo'), findsNothing);
    expect(find.text('Café depois das 15h'), findsWidgets);
    expect(find.text('Suas descobertas'), findsOneWidget);
  });

  testWidgets('后端 state=preliminary 时仍可显示结构与提示', (tester) async {
    tallScreen(tester);
    final content = MapaContent.fromOverview(
      MapaOverview.fromJson(<String, dynamic>{
        'focus_pattern': <String, dynamic>{
          'relationship_id': 'rel_1',
          'score': 10,
          'state': 'preliminary',
          'headline': 'Your Mapa is starting to take shape.',
          'evidence': <String, dynamic>{
            'matching': 1,
            'total': 1,
            'threshold': 70,
            'line': 'There are not enough records yet to pin down a time.',
          },
          'action': <String, dynamic>{
            'suggested_reminder_time': '',
            'hero_time': '',
            'reminder_set': false,
          },
        },
        'relationships': <dynamic>[
          <String, dynamic>{
            'id': 'rel_1',
            'state': 'established',
            'title': 'Café depois das 15h',
            'effect': <String, dynamic>{
              'value': -8,
              'unit': '',
              'metric': 'stress',
              'quality': 'high',
              'threshold': 70,
            },
            'evidence': <String, dynamic>{
              'occurrences': 1,
              'matching_occurrences': 1,
            },
          },
        ],
      }),
    );
    expect(content.isPreliminary, isTrue);
    expect(content.heroTotal, 1);

    await tester.pumpWidget(wrap(content));
    await tester.pumpAndSettle();

    expect(find.text('PRELIMINAR'), findsOneWidget);
    expect(find.text('A BYND achou 1 coisas que mexem na sua recuperação.'), findsOneWidget);
    expect(find.text('Suas descobertas'), findsOneWidget);
    expect(find.text('Lembrar'), findsOneWidget);
  });

  testWidgets('真实关系的提醒状态按关系 ID 隔离', (tester) async {
    tallScreen(tester);
    final content = MapaContent.fromOverview(
      MapaOverview.fromJson(<String, dynamic>{
        'focus_pattern': <String, dynamic>{
          'relationship_id': 'rel_1',
          'score': 8,
          'state': 'confirmed',
          'evidence': <String, dynamic>{
            'matching': 9,
            'total': 12,
            'threshold': 70,
            'line': 'Em 9 de 12 noites',
          },
          'action': <String, dynamic>{
            'suggested_reminder_time': '22h30',
            'hero_time': '23h15',
            'reminder_set': false,
          },
        },
        'relationships': <dynamic>[
          <String, dynamic>{
            'id': 'rel_1',
            'state': 'established',
            'title': 'Café depois das 15h',
            'evidence': <String, dynamic>{
              'occurrences': 12,
              'matching_occurrences': 9,
            },
          },
        ],
      }),
    );
    await tester.pumpWidget(wrap(content));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('mapa-reminder')));
    await tester.tap(find.byKey(const Key('mapa-reminder')));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('mapa_reminder_rel_1'), isTrue);
    expect(prefs.getBool('mapa_reminder_2230'), isNull);
  });

  test('fromOverview 按后端 ai.locked 标记整页锁定', () {
    final content = MapaContent.fromOverview(
      MapaOverview.fromJson(<String, dynamic>{
        'ai': <String, dynamic>{'locked': true},
      }),
    );
    expect(content.locked, isTrue);
  });

  testWidgets('Free 用户看到锁定提示而不是发现数据', (tester) async {
    tallScreen(tester);
    final locked = MapaContent.fromOverview(
      MapaOverview.fromJson(<String, dynamic>{
        'ai': <String, dynamic>{
          'locked': true,
          'discovery_count': 4,
          'relationship_count': 5,
          'observed_signal_count': 7,
          'teasers': [
            {'title': 'Stress hurts sleep'},
          ],
        },
      }),
    );
    await tester.pumpWidget(wrap(locked));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mapa-locked')), findsOneWidget);
    expect(find.text('Seu Mapa está protegido'), findsOneWidget);
    expect(find.textContaining('7 sinais'), findsOneWidget);
    expect(find.textContaining('4 descobertas'), findsOneWidget);
    expect(find.byKey(const Key('mapa-locked-counts')), findsOneWidget);
    expect(find.byKey(const Key('mapa-locked-hidden')), findsOneWidget);
    expect(find.text('Ver planos'), findsOneWidget);
    expect(find.text('Suas descobertas'), findsNothing);
    // 后端 teasers 是示例文案，不能在免费用户的锁页当成真实发现展示。
    expect(find.text('Stress hurts sleep'), findsNothing);
  });

  testWidgets('从入口卡带入锁定快照时，权益变化后仍会重新读取并解锁', (
    tester,
  ) async {
    tallScreen(tester);
    var unlocked = false;
    var requests = 0;
    final repository = AtlasRepository(
      ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'test-token',
        client: MockClient((request) async {
          requests++;
          return http.Response(
            jsonEncode({
              'code': 200,
              'data': {
                'ai': <String, dynamic>{'locked': !unlocked},
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    final locked = MapaContent.fromOverview(
      MapaOverview.fromJson(<String, dynamic>{
        'ai': <String, dynamic>{'locked': true},
      }),
    );
    await tester.pumpWidget(wrap(locked, repository));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mapa-locked')), findsOneWidget);

    // 购买成功：后端权益翻转为 premium 并发出通知。
    unlocked = true;
    membershipRevision.value++;
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mapa-locked')), findsNothing);
    expect(find.text('O Mapa ainda está aprendendo'), findsOneWidget);
    expect(requests, 2);
  });

  testWidgets('Free 锁页点右上角说明打开 Como funciona 而不是退出', (tester) async {
    tallScreen(tester);
    final locked = MapaContent.fromOverview(
      MapaOverview.fromJson(<String, dynamic>{
        'ai': <String, dynamic>{'locked': true},
      }),
    );
    await tester.pumpWidget(wrap(locked));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('mapa-how-it-works')));
    await tester.pumpAndSettle();

    expect(find.text('Como funciona'), findsOneWidget);
    expect(find.text('Ele descobre o que mexe no seu corpo.'), findsOneWidget);
    // 锁页仍在 widget 树里 —— 说明弹层没有把 Mapa 页面 pop 掉。
    expect(find.byKey(const Key('mapa-locked')), findsOneWidget);
  });

  testWidgets('底部滚动留白避让悬浮导航栏', (tester) async {
    tallScreen(tester);
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    final scroll = tester.widget<SingleChildScrollView>(
      find.byKey(const Key('mapa-scroll')),
    );
    final resolved = scroll.padding?.resolve(TextDirection.ltr);
    final bottom = resolved?.bottom ?? 0;
    // 导航胶囊 56 + SafeArea 最小 10 + 24 视觉间距。
    expect(bottom, greaterThanOrEqualTo(90));
    // 原型 .arco 是 left:0/right:0 全幅铺底，页面外层不能再有左右留白。
    expect(resolved?.left ?? 0, 0);
    expect(resolved?.right ?? 0, 0);
  });

  testWidgets('滚动到标题后启用毛玻璃，弧光随内容一起滚动', (tester) async {
    tallScreen(tester);
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    final scroll = tester.widget<SingleChildScrollView>(
      find.byKey(const Key('mapa-scroll')),
    );
    // 弧光图放进滚动区的 Stack 里，而不是钉在页面上。
    expect(scroll.child, isA<Stack>());
    expect(find.byKey(const Key('mapa-header-blur')), findsNothing);

    await tester.drag(find.byKey(const Key('mapa-scroll')), const Offset(0, -160));
    await tester.pumpAndSettle();
    expect(scroll.controller!.offset, greaterThan(0));

    expect(find.byKey(const Key('mapa-header-blur')), findsOneWidget);
  });

  testWidgets('正文起点按屏幕高度约 30% 下移，不再压到弧光上', (tester) async {
    tallScreen(tester);
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    // 原型 kicker 在屏幕高度约 38%，标题栏 sticky 占 50px，
    // 故正文起点 = 30%h；800 高的屏上约 240px。
    final padding = tester.widget<Padding>(
      find.byKey(const Key('mapa-hero-copy')),
    );
    final top = padding.padding.resolve(TextDirection.ltr).top;
    expect(top, greaterThanOrEqualTo(210));
    expect(top, lessThanOrEqualTo(300));
  });

  testWidgets('锁页 Column 全宽拉伸，右侧不露底层阴影带', (tester) async {
    tallScreen(tester);
    final locked = MapaContent.fromOverview(
      MapaOverview.fromJson(<String, dynamic>{
        'ai': <String, dynamic>{'locked': true},
      }),
    );
    await tester.pumpWidget(wrap(locked));
    await tester.pumpAndSettle();

    final column = tester.widget<Column>(
      find.byKey(const Key('mapa-locked-body')),
    );
    expect(column.crossAxisAlignment, CrossAxisAlignment.stretch);
  });

  testWidgets('弧光扫光是提亮图 + 移动遮罩，不是白色竖条', (tester) async {
    tallScreen(tester);
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mapa-arc-sweep')), findsOneWidget);
    // 扫光层用 ColorFiltered 提亮原图再叠回，而不是白色 DecoratedBox。
    final sweep = find.byKey(const Key('mapa-arc-sweep'));
    expect(
      find.descendant(
        of: sweep,
        matching: find.byWidgetPredicate((w) => w is ColorFiltered),
      ),
      findsOneWidget,
    );
  });
}
