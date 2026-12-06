import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:new_jcvital/features/atlas/data/models/mapa.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/mapa_content.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/mapa_page.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/atlas_chat_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Widget wrap() => MaterialApp(
    locale: const Locale('pt', 'BR'),
    supportedLocales: const <Locale>[Locale('pt', 'BR'), Locale('en')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: MapaPage(content: MapaDemoContent.instance),
  );

  testWidgets('主发现按网站顺序排列，问题交给真实 Atlas 浮层', (tester) async {
    String? question;
    await tester.pumpWidget(
      AtlasOverlayScope(
        open: (_) {},
        openQuestion: (_, value, {statDate}) => question = value,
        child: wrap(),
      ),
    );
    await tester.pumpAndSettle();
    final why = find.text('Por que 23h15?');
    final reminder = find.text('Lembrar às 22h30');
    expect(tester.getCenter(why).dx, lessThan(tester.getCenter(reminder).dx));
    await tester.tap(why);
    await tester.pumpAndSettle();
    expect(question, 'Por que 23h15?');
    expect(find.text('Perguntar ao Atlas'), findsNothing);
  });

  testWidgets('Mapa 页还原原型的全部区块与 Hero 数字', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('7'), findsOneWidget);
    expect(find.text('em 10 noites'), findsOneWidget);
    expect(find.text('CONFIRMADO'), findsWidgets);
    expect(find.text('Hoje à noite'), findsNothing);
    expect(find.text('O QUE MAIS MEXE EM VOCÊ'), findsOneWidget);
    expect(find.text('Marcar no Diário'), findsOneWidget);
    expect(find.text('Outras descobertas'), findsOneWidget);
    expect(find.text('Em teste'), findsOneWidget);
    expect(find.text('O que vem aí'), findsOneWidget);
    expect(find.text('Só a pulseira vê'), findsOneWidget);
    expect(
      find.text('Deitar até 23h15 é o que mais recupera você.'),
      findsOneWidget,
    );
  });

  testWidgets('其他发现默认展示全部，最后一项及展开证据不被导航遮挡', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final demo = MapaDemoContent.instance;
    final content = MapaContent(
      heroScore: demo.heroScore,
      heroTime: demo.heroTime,
      heroMatching: demo.heroMatching,
      heroTotal: demo.heroTotal,
      heroThreshold: demo.heroThreshold,
      reminderTime: demo.reminderTime,
      confirmedCount: demo.confirmedCount,
      patterns: demo.patterns,
      testing: const [],
      forecasts: const [],
      earlySignal: null,
      previewPoints: const [],
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(padding: const EdgeInsets.only(top: 40, bottom: 34)),
          child: child!,
        ),
        home: MapaPage(content: content),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Na fase lútea, a recuperação cai'), findsOneWidget);
    expect(find.text('Ver todos (5)'), findsNothing);
    final scroll = tester
        .widget<SingleChildScrollView>(
          find.byKey(const ValueKey('mapa-scroll')),
        )
        .controller!;
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    final last = find.byKey(const ValueKey('mapa-row-pad4'));
    final nav = find.byType(AppBottomNav);
    expect(tester.getBottomRight(last).dy, lessThan(tester.getTopLeft(nav).dy));
    expect(
      tester.getTopLeft(nav).dy - tester.getBottomRight(last).dy,
      lessThanOrEqualTo(32),
    );
    // Put the last row just above the floating dock, then expand its evidence.
    final delta =
        tester.getTopLeft(nav).dy - tester.getBottomRight(last).dy - 8;
    scroll.jumpTo(
      (scroll.offset - delta).clamp(0, scroll.position.maxScrollExtent),
    );
    await tester.pumpAndSettle();
    await tester.tap(last);
    await tester.pumpAndSettle();
    final proof = find.textContaining('3 de 4 ocorrências');
    expect(proof, findsOneWidget);
    expect(
      tester.getBottomRight(proof).dy,
      lessThan(tester.getTopLeft(nav).dy),
    );
    await tester.tap(last);
    await tester.pumpAndSettle();
    expect(proof, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('提醒按钮在两种状态间切换并持久化', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Lembrar às 22h30'), findsOneWidget);
    await tester.tap(find.text('Lembrar às 22h30'));
    await tester.pumpAndSettle();
    expect(find.text('Lembrete às 22h30'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('mapa_reminder_2230'), isTrue);
  });

  testWidgets('Por que 23h15 打开 Atlas 解释对话', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Por que 23h15?'));
    await tester.pumpAndSettle();
    expect(find.text('Como desacelerar antes de deitar?'), findsOneWidget);
    expect(find.text('Perguntar ao Atlas'), findsOneWidget);
  });

  testWidgets('滚动时山图随内容上移，顶栏叠加渐变遮罩', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mapa-topbar-scrim')), findsNothing);
    final photoBefore = tester.getTopLeft(find.byKey(const Key('mapa-photo')));

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mapa-topbar-scrim')), findsOneWidget);
    final photoAfter = tester.getTopLeft(find.byKey(const Key('mapa-photo')));
    expect(photoAfter.dy, lessThan(photoBefore.dy - 150));
  });

  testWidgets('窄屏大字号下不出现渲染溢出', (tester) async {
    tester.view.physicalSize = const Size(720, 1440);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
        child: MaterialApp(
          locale: const Locale('pt', 'BR'),
          supportedLocales: const <Locale>[Locale('pt', 'BR'), Locale('en')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: MapaPage(content: MapaDemoContent.instance),
        ),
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
  });

  test('fromOverview 把后端真实字段映射到页面数据', () {
    final content = MapaContent.fromOverview(
      MapaOverview.fromJson(<String, dynamic>{
        'generated_at': '2026-11-29T12:00:00Z',
        'current_state': <String, dynamic>{'sleep': 'stable'},
        'maturity': <String, dynamic>{'established_relationship_count': 2},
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
    expect(content.previewPoints, hasLength(2));
  });

  testWidgets('真实响应为 forming 时显示空态而不是演示数字', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const <Locale>[Locale('pt', 'BR')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: MapaPage(
          content: MapaContent.fromOverview(
            MapaOverview.fromJson(<String, dynamic>{}),
          ),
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

  testWidgets('样本不足但有模式时显示 PRELIMINAR Hero 与行动区', (tester) async {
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
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const <Locale>[Locale('pt', 'BR')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: MapaPage(content: content),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PRELIMINAR'), findsWidgets);
    expect(find.text('CONFIRMADO'), findsNothing);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('0'), findsNothing);
    expect(find.text('Lembrar'), findsOneWidget);
    expect(find.text('Entenda esse padrão'), findsOneWidget);
    expect(find.textContaining('Leitura preliminar'), findsWidgets);
    expect(find.text('O Mapa ainda está aprendendo'), findsNothing);
    expect(find.text('Café depois das 15h'), findsOneWidget);
    expect(find.text('Outras descobertas'), findsOneWidget);
  });

  testWidgets('后端 state=preliminary 时显示真实分数并标注样本量', (tester) async {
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
            'explain_prompt': <String, dynamic>{
              'question': 'Why is this reading preliminary?',
              'answer': 'Not enough observations yet.',
              'followups': <String>[],
            },
          },
        },
        'relationships': <dynamic>[
          <String, dynamic>{
            'id': 'rel_1',
            'state': 'emerging',
            'title': 'Café depois das 15h',
            'evidence': <String, dynamic>{
              'occurrences': 1,
              'matching_occurrences': 1,
            },
          },
        ],
        'forecasts': <dynamic>[
          <String, dynamic>{
            'id': 'fc_1',
            'when': 'If this pattern repeats',
            'title': 'Expected recovery',
            'predicted_value': 42,
            'unit': 'point',
            'condition': 'Café depois das 15h',
            'state': 'preliminary',
            'basis': <String, dynamic>{
              'matching': 1,
              'total': 1,
              'text': 'Preliminary reading from 1 observations.',
            },
            'relationship_id': 'rel_1',
            'positive': false,
          },
        ],
      }),
    );
    expect(content.isPreliminary, isTrue);
    expect(content.heroTotal, 1);
    expect(content.forecasts.single.preliminary, isTrue);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const <Locale>[Locale('pt', 'BR')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: MapaPage(content: content),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('10'), findsOneWidget);
    expect(find.text('PRELIMINAR'), findsWidgets);
    expect(find.text('CONFIRMADO'), findsNothing);
    expect(find.text('Lembrar'), findsOneWidget);
    expect(
      find.text(
        'Sugestão preliminar: o horário pode mudar com mais registros.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('1 observações'), findsWidgets);
  });

  testWidgets('真实关系的提醒状态按关系 ID 隔离', (tester) async {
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
            'explain_prompt': <String, dynamic>{
              'question': 'Por que 23h15?',
              'answer': 'Porque …',
              'followups': <String>['Como desacelerar?'],
            },
          },
        },
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const <Locale>[Locale('pt', 'BR')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: MapaPage(content: content),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lembrar às 22h30'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('mapa_reminder_rel_1'), isTrue);
    expect(prefs.getBool('mapa_reminder_2230'), isNull);
  });
}
