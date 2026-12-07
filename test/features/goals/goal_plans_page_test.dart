import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/goals/data/goal_plans_repository.dart';
import 'package:new_jcvital/features/goals/presentation/goal_plans_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

class _Plans implements GoalPlansRepository {
  final template = const GoalTemplate('mov', [
    GoalMetric({
      'key': 'steps',
      'unit': 'steps',
      'direction': 'atLeast',
      'min': 1000,
      'max': 50000,
      'step': 500,
      'default': 8000,
      'days': 5,
    }),
  ]);
  final active = <GoalPlan>[];
  @override
  Future<GoalPlans> load() async => GoalPlans([template], [...active]);

  @override
  Future<void> start(GoalTemplate template, List<GoalTarget> targets) async {
    final start = DateTime(2026, 12, 7);
    active.add(
      GoalPlan('plan-id', template.key, 1, 20, [
        GoalProgress(targets.single, 1, [
          GoalDay(start, 8200, true),
          for (var day = 1; day <= 6; day++)
            GoalDay(DateUtils.addDaysToDate(start, day), null, null),
        ]),
      ]),
    );
  }

  @override
  Future<void> edit(String id, List<GoalTarget> targets) async {}
  @override
  Future<void> end(String id) async =>
      active.removeWhere((plan) => plan.id == id);
  @override
  void dispose() {}
}

class _GuidedPlans extends _Plans implements GuidedGoalPlans {
  GoalSetup? accepted;
  @override
  Future<GoalDraft> draft(
    GoalTemplate template,
    GoalSetup setup,
    String locale,
  ) => throw StateError('A standard goal never calls the model');

  @override
  Future<void> startGuided(
    GoalTemplate template,
    List<GoalTarget> targets,
    GoalSetup setup,
  ) async {
    accepted = setup;
    await start(template, targets);
  }
}

void main() {
  testWidgets('movement questionnaire saves the chosen target and answers', (
    tester,
  ) async {
    final plans = _GuidedPlans();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: GoalPlansPage(repository: plans),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await tap('Movimento');
    await tap('Continuar');
    for (final answer in [
      'Mais disposição',
      'Em pé ou andando',
      'No almoço',
      '6000 passos',
    ]) {
      await tap(answer);
      await tap('Continuar');
    }
    expect(find.text('Seu plano'), findsOneWidget);
    await tap('Começar plano');
    expect(plans.accepted!.answers['window'], ['lunch']);
    expect(plans.active.single.progress.single.target.value, 6000);
    expect(tester.takeException(), isNull);
  });

  testWidgets('selects a goal, starts a plan and opens measured progress', (
    tester,
  ) async {
    final plans = _Plans();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: GoalPlansPage(repository: plans),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Qual é o seu objetivo?'), findsOneWidget);
    await tester.tap(find.text('Movimento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Defina suas metas'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Seu plano'), findsOneWidget);
    await tester.tap(find.text('Começar plano'));
    await tester.pumpAndSettle();
    expect(plans.active.single.progress.single.target.value, 8000);
    await tester.tap(find.text('Movimento'));
    await tester.pumpAndSettle();
    expect(find.text('Sua semana'), findsOneWidget);
    await tester.ensureVisible(find.text('1 de 5 dias'));
    expect(find.text('1 de 5 dias'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
