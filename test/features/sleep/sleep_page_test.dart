import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/sleep/application/sleep_controller.dart';
import 'package:new_jcvital/features/sleep/domain/sleep_models.dart';
import 'package:new_jcvital/features/sleep/presentation/pages/sleep_page.dart';
import 'package:new_jcvital/features/sleep/presentation/sheets/sleep_metric_sheet.dart';
import 'package:new_jcvital/features/sleep/presentation/sheets/sleep_preferences_sheet.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'sleep_test_support.dart';
import 'package:new_jcvital/features/diary/domain/diary_models.dart';

class PendingSleepDiary extends MemorySleepDiary {
  final pending = Completer<DiaryDay>();
  bool started = false;
  @override
  Future<DiaryDay> save(
    DiaryDay base,
    List<DiaryMoment> events,
    String note,
    String mutationId,
  ) {
    started = true;
    return pending.future;
  }
}

Future<void> mountSleep(
  WidgetTester tester,
  MemorySleepRepository repo, {
  Size size = const Size(390, 844),
  double scale = 1,
  Locale locale = const Locale('pt', 'BR'),
  MemorySleepDiary? diary,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: SleepPage(
        repository: repo,
        diaryRepository: diary ?? MemorySleepDiary(),
        date: DateTime(2026, 11, 14),
        demo: true,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets(
    'grouped diary keeps the sleep route open during a pending save',
    (tester) async {
      final repo = MemorySleepRepository();
      final diary = PendingSleepDiary();
      await mountSleep(tester, repo, diary: diary);
      final entry = find.text('Marcar no Diário');
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      final tracker = find.byKey(const ValueKey('diary-tracker-cafe15'));
      await tester.ensureVisible(tracker);
      await tester.tap(tracker);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pump();
      expect(diary.started, isTrue);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(
        find.byKey(const ValueKey('diary-tracker-cafe15')),
        findsOneWidget,
      );
      diary.pending.complete(
        DiaryDay(date: DateTime(2026, 11, 14), events: const []),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SleepPage), findsOneWidget);
      expect(find.byKey(const ValueKey('diary-tracker-cafe15')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'sleep duration opens stages and supports day/week/month navigation',
    (tester) async {
      final repo = MemorySleepRepository();
      await mountSleep(tester, repo);
      expect(find.text('Sono'), findsOneWidget);
      expect(find.text('82'), findsWidgets);
      await tester.ensureVisible(find.text('TEMPO DE SONO'));
      await tester.tap(find.text('TEMPO DE SONO'));
      await tester.pumpAndSettle();
      expect(find.byType(SleepMetricSheet), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sleep-period-week')));
      await tester.pumpAndSettle();
      expect(find.text('média dos dias com leitura'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sleep-period-month')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();
      expect(find.byType(SleepMetricSheet), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('respiration history never substitutes blood oxygen', (
    tester,
  ) async {
    final date = DateTime(2026, 11, 14);
    final point = {
      'statDate': sleepDate(date),
      'hasData': true,
      'avgSpo2Percent': 97,
    };
    final repository = MemorySleepRepository()
      ..history = SleepTrend(days: [point]);
    final controller = SleepController(repository: repository, date: date);
    addTearDown(controller.dispose);

    Future<void> open(SleepMetric metric) => tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SleepMetricSheet(
            key: ValueKey(metric),
            controller: controller,
            snapshot: sleepSnapshotFixture(date),
            metric: metric,
          ),
        ),
      ),
    );

    await open(SleepMetric.respiration);
    await tester.tap(find.byKey(const ValueKey('sleep-period-week')));
    await tester.pumpAndSettle();
    expect(find.text('No measurements in this period yet.'), findsOneWidget);
    expect(find.text('97.0%'), findsNothing);

    point['respiratoryRate'] = 16.5;
    await tester.tap(find.byKey(const ValueKey('sleep-period-month')));
    await tester.pumpAndSettle();
    expect(find.text('16.5 breaths/min'), findsOneWidget);
    expect(find.text('97.0%'), findsNothing);

    await open(SleepMetric.oxygen);
    await tester.tap(find.byKey(const ValueKey('sleep-period-week')));
    await tester.pumpAndSettle();
    expect(find.text('97.0%'), findsOneWidget);
    expect(find.text('16.5 breaths/min'), findsNothing);
  });
  testWidgets(
    'saving settings persists explicit disabled stages and keeps the route on failure',
    (tester) async {
      final repo = MemorySleepRepository()..failSave = true;
      await mountSleep(tester, repo);
      await tester.tap(find.byTooltip('Ajustes do sono'));
      await tester.pumpAndSettle();
      final toggle = find.widgetWithText(SwitchListTile, 'Fases do sono');
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(find.byType(SleepPreferencesSheet), findsOneWidget);
      expect(repo.saves, 0);
      repo.failSave = false;
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(repo.saved!.show('showStages'), false);
      expect(find.byType(SleepPreferencesSheet), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'empty night has no invented score and keeps planner accessible',
    (tester) async {
      final repo = MemorySleepRepository()..empty = true;
      await mountSleep(tester, repo);
      expect(find.text('Nenhuma noite registrada.'), findsOneWidget);
      expect(find.text('—'), findsWidgets);
      expect(find.text('TEMPO DE SONO'), findsNothing);
      await tester.tap(find.byTooltip('Ajustes do sono'));
      await tester.pumpAndSettle();
      expect(find.text('Planejador de sono'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'compact layout with large text remains scrollable without overflow',
    (tester) async {
      final repo = MemorySleepRepository();
      await mountSleep(tester, repo, size: const Size(320, 640), scale: 1.4);
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -450),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('English sleep uses the same controls and data', (tester) async {
    final repo = MemorySleepRepository();
    await mountSleep(tester, repo, locale: const Locale('en'));
    expect(find.text('Sleep'), findsOneWidget);
    expect(find.byTooltip('Sleep settings'), findsOneWidget);
    expect(find.text('SLEEP DURATION'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('premium-locked trend never displays simulated history', (
    tester,
  ) async {
    final repo = MemorySleepRepository()
      ..history = const SleepTrend(locked: true);
    await mountSleep(tester, repo);
    final locked = find.text('Histórico detalhado disponível no Premium.');
    await tester.ensureVisible(locked);
    await tester.pumpAndSettle();
    expect(locked, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
