import 'package:flutter/material.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_weather_badge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/data/local_activity_session_store.dart';
import 'package:new_jcvital/features/activity/presentation/pages/breathing_page.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_saved_session_sheet.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('关掉结束弹层后继续记录，保存时排除弹层期间', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final start = DateTime.utc(2026, 12, 7, 10, 0, 0, 123, 456);
    var now = start;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => BreathingPage(clock: () => now),
              ),
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityWeatherBadge), findsOneWidget);
    await tester.tap(find.text('Equilíbrio do dia'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Encerrar'), findsOneWidget);
    expect(
      find.byElementPredicate(
        (element) =>
            element.widget is ActivityWeatherBadge &&
            ModalRoute.isCurrentOf(element) == true,
      ),
      findsNothing,
    );
    now = start.add(const Duration(milliseconds: 1700));
    await tester.tap(find.text('Encerrar'));
    await tester.pumpAndSettle();
    expect(find.text('Encerrar a sessão?'), findsOneWidget);
    final store = LocalActivitySessionStore(null);
    expect(await store.load(), isEmpty);

    now = start.add(const Duration(seconds: 5));
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Pausar'), findsOneWidget);

    now = start.add(const Duration(milliseconds: 7500));
    await tester.tap(find.text('Encerrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    final record = (await store.load()).single;
    expect(record['activityId'], 'respiracao');
    expect(record['durationMilliseconds'], 4200);
    expect(record['segments'], [
      {
        'index': 0,
        'startAt': '2026-12-07T10:00:00.123Z',
        'endAt': '2026-12-07T10:00:01.823Z',
        'startReason': 'start',
        'endReason': 'pause',
      },
      {
        'index': 1,
        'startAt': '2026-12-07T10:00:05.123Z',
        'endAt': '2026-12-07T10:00:07.623Z',
        'startReason': 'manual_resume',
        'endReason': 'finish',
      },
    ]);
    expect(find.byType(ActivitySavedSessionSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
