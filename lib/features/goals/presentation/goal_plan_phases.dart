import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../data/goal_plans_repository.dart';
import 'goal_questionnaire_page.dart';

class GoalPlanPhases extends StatelessWidget {
  const GoalPlanPhases({
    required this.setup,
    required this.template,
    this.week,
    super.key,
  });
  final GoalSetup setup;
  final String template;
  final int? week;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final phases = setup.phases.isEmpty
        ? [
            GoalPhase(l.goalPhaseStart, [
              goalKickoff(context, template) ?? l.goalPhaseStartBody,
            ]),
            GoalPhase(l.goalPhaseBuild, [l.goalPhaseBuildBody]),
            GoalPhase(l.goalPhaseReview, [l.goalPhaseReviewBody]),
          ]
        : setup.phases;
    final active = switch (week) {
      null => null,
      1 => 0,
      2 || 3 => 1,
      _ => 2,
    };
    final labels = [l.goalWeekOne, l.goalWeekTwo, l.goalWeekFour];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.goalPhases, style: AppHealthStyle.section),
        if (setup.summary.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(setup.summary, style: AppHealthStyle.body),
          ),
        const SizedBox(height: 10),
        for (final (index, phase) in phases.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: AppGradientCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    labels[index],
                    style: AppHealthStyle.legend.copyWith(
                      color: index == active
                          ? AppHealthStyle.positive
                          : AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(phase.title, style: AppTypography.listItem),
                  for (final step in phase.steps)
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(step, style: AppHealthStyle.body),
                    ),
                ],
              ),
            ),
          ),
        if (setup.answers.isNotEmpty)
          AppGradientCard(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 14),
              title: Text(l.goalPlanAnswers, style: AppTypography.listItem),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final answer in goalAnswerLabels(context, template, setup))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(answer.question, style: AppHealthStyle.small),
                        Text(answer.answer, style: AppHealthStyle.body),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
