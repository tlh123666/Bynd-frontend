import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/data/workout_template_catalog_api.dart';
import '../../fixtures/activity_type_catalog.dart';
import 'package:new_jcvital/features/activity/presentation/models/exercise_catalog_item.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/strength_workout_sheet.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';
import '../../activity_type_directory_test_support.dart';

import '../../exercise_catalog_test_support.dart';

void main() {
  setUp(() {
    installExerciseCatalogTestItems();
    SharedPreferences.setMockInitialValues({});
    installActivityTypeDirectoryTestLoader();
  });

  tearDown(() {
    WorkoutTemplateCatalogApi.testLoader = null;
    removeActivityTypeDirectoryTestLoader();
  });

  testWidgets('模板目录还在路上时力量叶片先弹出并显示加载态', (tester) async {
    await tester.runAsync(ExerciseCatalogItem.load);
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // 目录请求悬停：页面必须已经能看见，而不是等网络返回后才出现。
    final gate = Completer<Map<String, dynamic>>();
    var loads = 0;
    WorkoutTemplateCatalogApi.testLoader =
        ({String? cursor, required int pageSize, required String locale}) {
          loads++;
          return gate.future;
        };

    final strength = ActivityTypeCatalog.all.firstWhere(
      (type) => type.usesStrengthSets,
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => StrengthWorkoutSheet.show(context, strength),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(StrengthWorkoutSheet), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(StrengthWorkoutSheet),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    expect(find.text('Pernas e glúteos'), findsNothing);

    gate.complete({
      'items': [
        {
          'id': 'catalog-legs-glutes',
          'name': 'Pernas e glúteos',
          'translations': {'pt-BR': 'Pernas e glúteos'},
          'exercises': [
            {
              'id': 'agachamento',
              'sets': [
                {'amount': 10, 'weight': 40},
              ],
            },
          ],
        },
      ],
      'total': 1,
      'pageSize': 12,
      'nextCursor': null,
    });
    await tester.pumpAndSettle();

    expect(find.text('Pernas e glúteos'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(StrengthWorkoutSheet),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsNothing,
    );
    // 首屏只拉一页；面板不该为了首屏再补一次请求。
    expect(loads, 1);
  });
  testWidgets('首次模板目录请求失败后可以重试', (tester) async {
    await tester.runAsync(ExerciseCatalogItem.load);
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var loads = 0;
    WorkoutTemplateCatalogApi.testLoader =
        ({
          String? cursor,
          required int pageSize,
          required String locale,
        }) async {
          loads++;
          if (loads == 1) throw StateError('offline');
          return {
            'items': [
              {
                'id': 'catalog-legs-glutes',
                'name': 'Pernas e glúteos',
                'translations': {'pt-BR': 'Pernas e glúteos'},
                'exercises': [
                  {
                    'id': 'agachamento',
                    'sets': [
                      {'amount': 10, 'weight': 40},
                    ],
                  },
                ],
              },
            ],
            'total': 1,
            'pageSize': 12,
            'nextCursor': null,
          };
        };

    final strength = ActivityTypeCatalog.all.firstWhere(
      (type) => type.usesStrengthSets,
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => StrengthWorkoutSheet.show(context, strength),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(
      find.text('Não foi possível carregar os treinos locais.'),
      findsOneWidget,
    );
    expect(find.text('Tentar novamente'), findsOneWidget);

    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(loads, 2);
    expect(find.text('Pernas e glúteos'), findsOneWidget);
  });
}
