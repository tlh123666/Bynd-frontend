import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/profile/cycle_calendar_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'cycle calendar starts Monday, marks recorded days and returns selection',
    (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient(
          (request) async => http.Response(
            jsonEncode({
              'code': 200,
              'data': {
                'items': [
                  {'startedOn': '2026-12-01', 'endedOn': '2026-12-03'},
                ],
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );
      addTearDown(api.close);
      CycleCalendarSelection? selected;
      const previewDir = String.fromEnvironment('BYND_PREVIEW_DIR');
      final previewKey = GlobalKey();
      if (previewDir.isNotEmpty) {
        await tester.runAsync(() async {
          for (final family in ['Urbanist', 'Geist']) {
            await (FontLoader(
              family,
            )..addFont(rootBundle.load('assets/fonts/$family.ttf'))).load();
          }
          await (FontLoader('MaterialIcons')
                ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
              .load();
        });
      }
      await tester.pumpWidget(
        RepaintBoundary(
          key: previewKey,
          child: MaterialApp(
            locale: const Locale('pt', 'BR'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Builder(
              builder: (context) => Scaffold(
                backgroundColor: const Color(0xFF111519),
                body: TextButton(
                  onPressed: () async {
                    selected = await Navigator.of(context)
                        .push<CycleCalendarSelection>(
                          MaterialPageRoute(
                            builder: (_) => CycleCalendarPage(
                              selectedDate: DateTime(2026, 12, 7),
                              today: DateTime(2026, 12, 7),
                              api: api,
                            ),
                          ),
                        );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Dezembro 2026'), findsOneWidget);
      if (previewDir.isNotEmpty) {
        await tester.runAsync(() async {
          final image =
              await (previewKey.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '$previewDir/cycle-calendar-preview.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      final mondayX = tester.getCenter(find.text('SEG')).dx;
      final first = tester
          .getCenter(
            find.byKey(const ValueKey('month-calendar-date-2026-12-1')),
          )
          .dx;
      expect(first, greaterThan(mondayX));
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).shape == BoxShape.circle &&
              (w.decoration as BoxDecoration).color == const Color(0xFFD36278),
        ),
        findsNWidgets(3),
      );
      final future = tester.widget<GestureDetector>(
        find.byKey(const ValueKey('month-calendar-date-2026-12-8')),
      );
      expect(future.onTap, isNull);
      final date = tester
          .widget<GestureDetector>(
            find.byKey(const ValueKey('month-calendar-date-2026-12-4')),
          )
          .onTap!;
      date();
      date();
      await tester.pumpAndSettle();
      expect(selected?.date, DateTime(2026, 12, 4));
      expect(find.text('open'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await api.request('GET', '/still-open');
    },
  );
  testWidgets('calendar renders faded phase markers for predicted days', (
    tester,
  ) async {
    final api = ApiClient(
      baseUrl: Uri.parse('https://example.org/api/v1'),
      tokenProvider: () async => 'token',
      client: MockClient((request) async {
        final isCalendar = request.url.path.contains('/cycle/calendar');
        final payload = isCalendar
            ? {
                'code': 200,
                'data': {
                  'startDate': '2026-12-01',
                  'endDate': '2026-12-31',
                  'available': true,
                  'reason': 'calendar_method_estimate',
                  'basis': 'recorded_average',
                  'days': [
                    {
                      'date': '2026-12-04',
                      'phase': 'fertile',
                      'predicted': true,
                    },
                    {
                      'date': '2026-12-05',
                      'phase': 'ovulation',
                      'predicted': true,
                    },
                  ],
                },
              }
            : {
                'code': 200,
                'data': {
                  'items': [
                    {'startedOn': '2026-12-01', 'endedOn': '2026-12-03'},
                  ],
                },
              };
        return http.Response(
          jsonEncode(payload),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: CycleCalendarPage(
          selectedDate: DateTime(2026, 12, 7),
          today: DateTime(2026, 12, 7),
          api: api,
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Fertile purple and faded ovulation markers exist beside the recorded
    // menstrual dots; the legend already explains all five phases.
    final fadedOvulation = tester.widgetList<Container>(
      find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).color ==
                const Color(0xFFEDE8F5).withValues(alpha: .5),
      ),
    );
    expect(fadedOvulation, isNotEmpty);
    expect(find.text('Ovulação'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'calendar empty network failure stays usable and retry recovers',
    (tester) async {
      var fail = true;
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient(
          (_) async => http.Response(
            jsonEncode(
              fail
                  ? {'message': 'offline'}
                  : {
                      'code': 200,
                      'data': {'items': []},
                    },
            ),
            fail ? 503 : 200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: CycleCalendarPage(
            selectedDate: DateTime(2026, 12, 7),
            today: DateTime(2026, 12, 7),
            api: api,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Retry loading records'), findsOneWidget);
      fail = false;
      await tester.tap(find.text('Retry loading records'));
      await tester.pumpAndSettle();
      expect(find.text('Retry loading records'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'unavailable calendar suppresses estimates while retaining recorded markers',
    (tester) async {
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient(
          (request) async => http.Response(
            jsonEncode({
              'code': 200,
              'data': request.url.path.endsWith('/calendar')
                  ? {
                      'available': false,
                      'days': [
                        {
                          'date': '2026-12-02',
                          'phase': 'luteal',
                          'predicted': true,
                        },
                        {
                          'date': '2026-12-03',
                          'phase': 'menstrual',
                          'predicted': false,
                        },
                      ],
                    }
                  : {'items': []},
            }),
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: CycleCalendarPage(
            selectedDate: DateTime(2026, 12, 7),
            today: DateTime(2026, 12, 7),
            api: api,
          ),
        ),
      );
      await tester.pumpAndSettle();
      Finder dots(Color color) => find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).shape == BoxShape.circle &&
            (w.decoration as BoxDecoration).color == color,
      );
      expect(dots(const Color(0xFFD36278)), findsOneWidget);
      expect(dots(const Color(0xFF9B85DF).withValues(alpha: .5)), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'month changes request that month and stale responses cannot overwrite it',
    (tester) async {
      final january = Completer<http.Response>();
      final months = <String>[];
      http.Response ok(Object data) => http.Response(
        jsonEncode({'code': 200, 'data': data}),
        200,
        headers: {'content-type': 'application/json'},
      );
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((request) async {
          if (!request.url.path.endsWith('/calendar')) return ok({'items': []});
          final start = request.url.queryParameters['startDate']!;
          months.add(start);
          if (start == '2027-01-01') return january.future;
          return ok({
            'available': true,
            'days': [
              {'date': start, 'phase': 'luteal', 'predicted': true},
            ],
          });
        }),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: CycleCalendarPage(
            selectedDate: DateTime(2026, 12, 7),
            today: DateTime(2026, 12, 7),
            api: api,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('month-calendar-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('month-calendar-next')));
      await tester.pumpAndSettle();
      expect(months, ['2026-12-01', '2027-01-01', '2027-02-01']);
      january.complete(ok({'available': false, 'days': []}));
      await tester.pumpAndSettle();
      expect(find.text('February 2027'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).shape == BoxShape.circle &&
              (w.decoration as BoxDecoration).color ==
                  const Color(0xFF9B85DF).withValues(alpha: .5),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
