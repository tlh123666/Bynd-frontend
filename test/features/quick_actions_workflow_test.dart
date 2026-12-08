import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/activity/data/local_activity_session_store.dart';
import 'package:new_jcvital/features/diary/data/demo_diary_repository.dart';
import 'package:new_jcvital/features/diary/domain/diary_models.dart';
import 'package:new_jcvital/features/travel/data/travel_plan.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';
import 'package:new_jcvital/shared/navigation/app_quick_action_navigation.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _open(
  WidgetTester tester,
  AppQuickAction action, {
  DemoDiaryRepository? diary,
  DateTime Function()? breathingClock,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      locale: const Locale('pt', 'BR'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => AppQuickActionNavigation.open(
              context,
              action,
              demo: true,
              diaryRepository: diary,
              breathingClock: breathingClock,
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('plans and stores a one-way trip using each airport time zone', (
    tester,
  ) async {
    await _open(tester, AppQuickAction.planTrip);
    expect(find.text('De onde você sai?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'GRU');
    await tester.pumpAndSettle();
    await tester.tap(find.text('GRU', findRichText: true).last);
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'LIS');
    await tester.pumpAndSettle();
    await tester.tap(find.text('LIS', findRichText: true).last);
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Quando é a ida?'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ainda não sei a volta'));
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('É isso mesmo?'), findsOneWidget);
    await tester.tap(find.text('Sim, é a viagem toda'));
    await tester.pumpAndSettle();
    expect(find.text('Seu plano para Lisboa'), findsOneWidget);
    final trip = await TravelPlanStore(null).load();
    expect(trip!.from.code, 'GRU');
    expect(trip.to.code, 'LIS');
    expect(trip.returnDeparture, isNull);
    expect(trip.flightTime.inMinutes, greaterThan(0));
  });

  testWidgets(
    'pauses breathing and stores elapsed time without sensor values',
    (tester) async {
      final start = DateTime.utc(2026, 12, 8, 10, 0, 0);
      var now = start;
      await _open(tester, AppQuickAction.breathe, breathingClock: () => now);
      expect(find.text('Como você está agora?'), findsOneWidget);
      await tester.tap(find.text('Equilíbrio do dia'));
      await tester.pump();
      now = start.add(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.text('Pausar'));
      await tester.pumpAndSettle();
      expect(find.text('Continuar'), findsOneWidget);
      await tester.pump(const Duration(seconds: 8));
      await tester.tap(find.text('Encerrar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      final record = (await LocalActivitySessionStore(null).load()).single;
      expect(record['activityId'], 'respiracao');
      expect(record['durationMilliseconds'], inInclusiveRange(1000, 3000));
      expect(record.containsKey('heartRate'), isFalse);
    },
  );

  testWidgets('meal shortcut saves a selected glass of water to the diary', (
    tester,
  ) async {
    final diary = _MealTestRepository();
    await _open(tester, AppQuickAction.meal, diary: diary);
    expect(find.text('Adicionar'), findsOneWidget);
    await tester.tap(find.text('Água'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    final day = await diary.load(DateTime.now());
    expect(
      day.events.any((event) => event.key == 'agua' && event.value == 250),
      isTrue,
    );
  });
}

class _MealTestRepository extends DemoDiaryRepository {
  late DiaryDay day = DiaryDay(date: DateTime.now(), events: const []);

  @override
  Future<List<DiaryTracker>> catalog() async => const [
    DiaryTracker({
      'key': 'agua',
      'label': 'Água',
      'kind': 'quantity',
      'unit': 'ml',
      'category': 'meal',
      'icon': 'copo',
      'values': [250],
    }),
  ];

  @override
  Future<DiaryDay> load(DateTime date) async => day;

  @override
  Future<DiaryDay> save(
    DiaryDay base,
    List<DiaryMoment> events,
    String note,
    String mutationId,
  ) async => day = DiaryDay(
    date: base.date,
    events: events,
    note: note,
    revision: base.revision + 1,
  );
}
