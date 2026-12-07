import 'package:flutter/material.dart';

import '../../../design_system/components/app_reference_page.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../core/network/api_client.dart';
import '../../membership/presentation/pages/subscription_page.dart';
import '../data/goal_plans_repository.dart';
import 'goal_plan_copy.dart';

typedef _Copy = ({String pt, String en});
typedef _Option = ({String id, _Copy copy});

_Copy _text(String pt, String en) => (pt: pt, en: en);
_Option _option(String id, String pt, String en) =>
    (id: id, copy: _text(pt, en));
String _local(BuildContext context, _Copy copy) =>
    Localizations.localeOf(context).languageCode == 'en' ? copy.en : copy.pt;

Iterable<({String question, String answer})> goalAnswerLabels(
  BuildContext context,
  String template,
  GoalSetup setup,
) sync* {
  for (final question in _goalQuestions[template] ?? const <_Question>[]) {
    final selected = setup.answers[question.id];
    if (selected == null) continue;
    final labels = question.options
        .where((option) => selected.contains(option.id))
        .map((option) => _local(context, option.copy))
        .join(' · ');
    if (labels.isNotEmpty) {
      yield (question: _local(context, question.title), answer: labels);
    }
  }
}

String? goalKickoff(BuildContext context, String template) {
  final l = context.l10n;
  return switch (template) {
    'sono' => l.goalKickoffSleep,
    'mov' => l.goalKickoffMovement,
    'met' => l.goalKickoffMetabolism,
    'men' => l.goalKickoffMind,
    'glp' => l.goalKickoffGlp,
    'cic' => l.goalKickoffCycle,
    _ => null,
  };
}

class GoalQuestionnairePage extends StatefulWidget {
  static bool supports(GoalTemplate template) =>
      _goalQuestions.containsKey(template.key);

  const GoalQuestionnairePage({
    required this.template,
    required this.repository,
    required this.review,
    super.key,
  });
  final GoalTemplate template;
  final GuidedGoalPlans repository;
  final Future<bool> Function(BuildContext, GoalDraft) review;

  @override
  State<GoalQuestionnairePage> createState() => _GoalQuestionnairePageState();
}

class _GoalQuestionnairePageState extends State<GoalQuestionnairePage> {
  late final _questions = _goalQuestions[widget.template.key] ?? const [];
  final _answers = <String, List<String>>{};
  int _index = 0;
  bool _loading = false;
  GoalDraft? _draft;

  bool get _last => _index == _questions.length - 1;

  void _select(_Question question, String option) {
    final previous = _answers[question.id] ?? const [];
    setState(() {
      _draft = null;
      if (!question.multiple) {
        _answers[question.id] = [option];
      } else if (previous.contains(option)) {
        _answers[question.id] = previous
            .where((item) => item != option)
            .toList();
      } else if (previous.length < question.limit) {
        _answers[question.id] = [...previous, option];
      }
    });
  }

  Future<void> _next() async {
    if (_loading) return;
    if (!_last) {
      setState(() => _index++);
      return;
    }
    final l = context.l10n;
    final locale = l.localeName.replaceAll('_', '-');
    final setup = GoalSetup({
      for (final entry in _answers.entries)
        if (entry.value.isNotEmpty) entry.key: List.unmodifiable(entry.value),
    });
    setState(() => _loading = true);
    try {
      final draft = _draft ??= widget.template.premium
          ? await widget.repository.draft(widget.template, setup, locale)
          : GoalDraft(setup, _configuredTargets(widget.template, setup));
      if (mounted && await widget.review(context, draft) && mounted) {
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.statusCode == 403) {
        final open = await AppConfirmationSheet.show(
          context,
          title: l.goalSubscription,
          message: l.goalPremiumRequired,
          confirmLabel: l.goalSubscription,
          cancelLabel: l.authCancel,
        );
        if (open && mounted) {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => const SubscriptionPage()),
          );
        }
      } else {
        AppNotice.error(context, l.goalGenerateError);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final question = _questions[_index];
    final selected = _answers[question.id] ?? const [];
    final l = context.l10n;
    final title = goalTemplateCopy(context, widget.template.key).name;
    return PopScope(
      canPop: _index == 0 && !_loading,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _index > 0 && !_loading) setState(() => _index--);
      },
      child: AppReferencePage(
        title: title,
        body: (inset) => ListView(
          key: ValueKey(_index),
          padding: EdgeInsets.fromLTRB(16, inset + 20, 16, 30),
          children: [
            Row(
              children: [
                for (var i = 0; i < _questions.length; i++)
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      height: 3,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: i <= _index
                            ? AppColors.textPrimary
                            : AppColors.divider,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text(_local(context, question.title), style: AppHealthStyle.title),
            if (question.multiple) ...[
              const SizedBox(height: 8),
              Text(l.goalQuestionMultiple, style: AppHealthStyle.body),
            ],
            const SizedBox(height: 16),
            for (final option in question.options)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: AppGradientCard(
                  onTap: _loading ? null : () => _select(question, option.id),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _local(context, option.copy),
                          style: AppTypography.listItem,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Icon(
                        selected.contains(option.id)
                            ? Icons.check_circle
                            : Icons.circle_outlined,
                        size: 20,
                        color: selected.contains(option.id)
                            ? AppHealthStyle.positive
                            : AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Text(
              widget.template.premium
                  ? l.goalDraftDescription
                  : l.goalSetupDeviceNote,
              style: AppHealthStyle.small,
            ),
          ],
        ),
        footer: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: AppButton(
            expanded: true,
            loading: _loading,
            label: _last && widget.template.premium
                ? l.goalGenerate
                : l.goalContinue,
            onPressed: selected.isEmpty || _loading ? null : _next,
          ),
        ),
      ),
    );
  }
}

List<GoalTarget> _configuredTargets(GoalTemplate template, GoalSetup setup) {
  final answers = setup.answers;
  final hours = int.tryParse(answers['hours']?.firstOrNull ?? '');
  final wake = int.tryParse(answers['wake']?.firstOrNull ?? '');
  final stepGoal = int.tryParse(answers['steps']?.firstOrNull ?? '');
  final weekDays = int.tryParse(answers['days']?.firstOrNull ?? '');
  return [
    for (final metric in template.metrics)
      if (!const {'meu', 'met'}.contains(template.key) ||
          (answers['track'] ?? []).contains(metric.key))
        switch (metric.key) {
          'sleep' when hours != null => GoalTarget(
            metric.key,
            hours.toDouble(),
            weekDays ?? metric.defaultTarget.days,
          ),
          'bedtime' when hours != null && wake != null => GoalTarget(
            metric.key,
            ((wake - hours) % 1440).toDouble(),
            metric.defaultTarget.days,
          ),
          'steps' when stepGoal != null => GoalTarget(
            metric.key,
            stepGoal.toDouble(),
            metric.defaultTarget.days,
          ),
          'dose' when answers['doseDays'] != null => GoalTarget(
            metric.key,
            1,
            answers['doseDays']!.length,
          ),
          _ => GoalTarget(
            metric.key,
            metric.defaultTarget.value,
            weekDays ?? metric.defaultTarget.days,
          ),
        },
  ];
}

class _Question {
  const _Question(
    this.id,
    this.title,
    this.options, {
    this.multiple = false,
    this.limit = 7,
  });
  final String id;
  final _Copy title;
  final List<_Option> options;
  final bool multiple;
  final int limit;
}

_Question _q(
  String id,
  String pt,
  String en,
  List<_Option> options, {
  int? multiple,
}) => _Question(
  id,
  _text(pt, en),
  options,
  multiple: multiple != null,
  limit: multiple ?? 1,
);

final _goalQuestions = <String, List<_Question>>{
  'sono': [
    _q(
      'difficulty',
      'O que mais atrapalha o seu sono?',
      'What gets in the way of your sleep?',
      [
        _option(
          'onset',
          'Demoro para pegar no sono',
          'It takes me a while to fall asleep',
        ),
        _option(
          'waking',
          'Acordo no meio da noite',
          'I wake up during the night',
        ),
        _option('tired', 'Acordo cansado', 'I wake up tired'),
        _option(
          'time',
          'Falta tempo para dormir',
          'I don’t have enough time to sleep',
        ),
        _option(
          'routine',
          'Meu horário varia muito',
          'My schedule varies a lot',
        ),
      ],
      multiple: 5,
    ),
    _q(
      'wake',
      'Que horas você precisa acordar?',
      'When do you need to wake up?',
      [
        for (final hour in [5, 6, 7, 8, 9, 10])
          _option(
            '${hour * 60}',
            '${hour.toString().padLeft(2, '0')}:00',
            '$hour:00 AM',
          ),
      ],
    ),
    _q(
      'hours',
      'Quantas horas você quer dormir?',
      'How long do you want to sleep?',
      [
        for (final hour in [6, 7, 8, 9])
          _option('${hour * 60}', '$hour horas', '$hour hours'),
      ],
    ),
    _q(
      'habits',
      'O que você topa mudar?',
      'What are you willing to change?',
      [
        _option(
          'screen',
          'Tela longe antes de deitar',
          'Put screens away before bed',
        ),
        _option(
          'coffee',
          'Café só no começo do dia',
          'Have coffee earlier in the day',
        ),
        _option(
          'sun',
          'Luz natural ao acordar',
          'Get natural light after waking',
        ),
        _option(
          'room',
          'Quarto escuro e silencioso',
          'Keep the bedroom dark and quiet',
        ),
      ],
      multiple: 3,
    ),
  ],
  'mov': [
    _q('goal', 'O que você quer sentir?', 'How do you want to feel?', [
      _option('energy', 'Mais disposição', 'More energy'),
      _option('fitness', 'Mais fôlego', 'Better endurance'),
      _option('consistent', 'Mais constância', 'More consistency'),
    ]),
    _q('routine', 'Como é o seu dia?', 'What is your day like?', [
      _option('seated', 'Sentado quase o dia todo', 'Mostly seated'),
      _option(
        'mixed',
        'Metade sentado, metade em pé',
        'A mix of sitting and standing',
      ),
      _option('standing', 'Em pé ou andando', 'Mostly standing or walking'),
    ]),
    _q('window', 'Quando dá para se mexer?', 'When can you move?', [
      _option('early', 'De manhã', 'Morning'),
      _option('lunch', 'No almoço', 'Lunch'),
      _option('late', 'No fim da tarde', 'Late afternoon'),
      _option('night', 'À noite', 'Evening'),
    ], multiple: 4),
    _q('steps', 'Quantos passos por dia?', 'How many steps a day?', [
      for (final n in [4000, 6000, 8000, 10000, 12000])
        _option('$n', '$n passos', '$n steps'),
    ]),
  ],
  'met': [
    _q('goal', 'O que você quer acompanhar?', 'What do you want to focus on?', [
      _option('weight', 'Acompanhar meu peso', 'Track my weight'),
      _option('routine', 'Manter meu peso', 'Maintain my weight'),
      _option('movement', 'Movimento no dia a dia', 'Daily movement'),
    ]),
    _q('routine', 'Como é a sua fome?', 'What is your eating pattern?', [
      _option('snack', 'Belisco ao longo do dia', 'I snack throughout the day'),
      _option('late', 'Como mais à noite', 'I eat more in the evening'),
      _option('skip', 'Pulo refeições', 'I skip meals'),
      _option(
        'regular',
        'Tenho horários regulares',
        'I have regular meal times',
      ),
    ]),
    _q('track', 'Como vamos acompanhar?', 'How will you track it?', [
      _option('weight', 'Registrar meu peso', 'Log my weight'),
      _option('active', 'Acompanhar minutos ativos', 'Track active minutes'),
    ], multiple: 2),
  ],
  'men': [
    _q(
      'mood',
      'De 1 a 10, como está a sua cabeça hoje?',
      'How do you feel today on a scale from 1 to 10?',
      [for (var n = 1; n <= 10; n++) _option('$n', '$n', '$n')],
    ),
    _q('stress', 'O que mais pesa hoje?', 'What weighs on you most today?', [
      _option('work', 'Trabalho', 'Work'),
      _option('money', 'Dinheiro', 'Money'),
      _option('relationships', 'Relacionamentos', 'Relationships'),
      _option('health', 'Saúde', 'Health'),
      _option('unknown', 'Não sei dizer', 'I’m not sure'),
    ]),
    _q(
      'habits',
      'O que já te ajudou a desligar?',
      'What has helped you switch off?',
      [
        _option('breathing', 'Respirar devagar', 'Slow breathing'),
        _option('walk', 'Caminhar sem celular', 'Walk without my phone'),
        _option('diary', 'Escrever no Diário', 'Write in my Diary'),
        _option('music', 'Ouvir música', 'Listen to music'),
      ],
      multiple: 4,
    ),
  ],
  'glp': [
    _q(
      'medication',
      'Qual remédio você usa?',
      'Which medication do you take?',
      [
        _option('mounjaro', 'Mounjaro', 'Mounjaro'),
        _option('ozempic', 'Ozempic', 'Ozempic'),
        _option('wegovy', 'Wegovy', 'Wegovy'),
        _option('other', 'Outro', 'Other'),
      ],
    ),
    _q('duration', 'Há quanto tempo?', 'How long have you been taking it?', [
      _option('starting', 'Vou começar', 'I’m about to start'),
      _option('short', 'Menos de 1 mês', 'Less than 1 month'),
      _option('medium', '1 a 6 meses', '1 to 6 months'),
      _option('long', 'Mais de 6 meses', 'Over 6 months'),
    ]),
    _q(
      'doseDays',
      'Em que dia você registra a dose?',
      'Which days do you log your dose?',
      [
        _option('mon', 'Segunda', 'Monday'),
        _option('tue', 'Terça', 'Tuesday'),
        _option('wed', 'Quarta', 'Wednesday'),
        _option('thu', 'Quinta', 'Thursday'),
        _option('fri', 'Sexta', 'Friday'),
        _option('sat', 'Sábado', 'Saturday'),
        _option('sun', 'Domingo', 'Sunday'),
      ],
      multiple: 7,
    ),
    _q(
      'symptoms',
      'O que você quer registrar?',
      'What would you like to record?',
      [
        _option('nausea', 'Enjoo', 'Nausea'),
        _option('appetite', 'Pouca fome', 'Low appetite'),
        _option('digestion', 'Intestino preso', 'Constipation'),
        _option('tiredness', 'Cansaço', 'Tiredness'),
        _option('none', 'Só o peso e a dose', 'Only weight and dose'),
      ],
    ),
  ],
  'cic': [
    _q('phase', 'Em que fase você está?', 'What best describes your cycle?', [
      _option('regular', 'Ciclo regular', 'Regular cycle'),
      _option('irregular', 'Ciclo irregular', 'Irregular cycle'),
      _option('contraception', 'Uso anticoncepcional', 'Using contraception'),
      _option('peri', 'Perimenopausa', 'Perimenopause'),
      _option('meno', 'Menopausa', 'Menopause'),
    ]),
    _q('span', 'Quanto dura o seu ciclo?', 'How long is your cycle?', [
      _option('short', 'Menos de 25 dias', 'Less than 25 days'),
      _option('medium', '25 a 32 dias', '25 to 32 days'),
      _option('long', 'Mais de 32 dias', 'More than 32 days'),
      _option('na', 'Não sei ou não se aplica', 'Unsure or not applicable'),
    ]),
    _q('symptoms', 'O que mais te incomoda?', 'What bothers you most?', [
      _option('cramps', 'Cólica', 'Cramps'),
      _option('mood', 'Mudanças de humor', 'Mood changes'),
      _option('bloating', 'Inchaço', 'Bloating'),
      _option('sleep', 'Sono pior', 'Poor sleep'),
      _option('hot', 'Ondas de calor', 'Hot flashes'),
      _option('none', 'Nada disso', 'None of these'),
    ]),
  ],
  'meu': [
    _q(
      'track',
      'O que você quer acompanhar?',
      'What would you like to track?',
      [
        _option('steps', 'Passos', 'Steps'),
        _option('sleep', 'Sono', 'Sleep'),
        _option('water', 'Água', 'Water'),
        _option('weight', 'Peso', 'Weight'),
        _option('stress', 'Estresse', 'Stress'),
        _option('active', 'Minutos ativos', 'Active minutes'),
      ],
      multiple: 4,
    ),
    _q('days', 'Quantos dias por semana?', 'How many days per week?', [
      for (final n in [3, 4, 5, 7]) _option('$n', '$n dias', '$n days'),
    ]),
  ],
  'nut': [
    _q(
      'goal',
      'O que você quer melhorar na alimentação?',
      'What would you like to improve about eating?',
      [
        _option(
          'regular_meals',
          'Manter horários para as refeições',
          'Keep regular meal times',
        ),
        _option(
          'meal_quality',
          'Variar mais o que como',
          'Eat a wider variety of foods',
        ),
        _option(
          'hydration',
          'Beber água com mais regularidade',
          'Drink water more regularly',
        ),
      ],
    ),
    _q(
      'routine',
      'Quantas refeições cabem no seu dia?',
      'How many meals fit into your day?',
      [
        _option('two_meals', '2 refeições', '2 meals'),
        _option('three_meals', '3 refeições', '3 meals'),
        _option('four_meals', '4 refeições', '4 meals'),
      ],
    ),
    _q(
      'time',
      'Quanto tempo você tem para preparar comida?',
      'How much time do you have to prepare food?',
      [
        _option('quick', 'Preciso de opções rápidas', 'I need quick options'),
        _option(
          'some_time',
          'Posso cozinhar durante a semana',
          'I can cook on weekdays',
        ),
        _option(
          'cook_ahead',
          'Prefiro preparar antes',
          'I prefer to prep ahead',
        ),
      ],
    ),
  ],
  'tre': [
    _q(
      'goal',
      'O que você quer do seu treino?',
      'What do you want from training?',
      [
        _option('strength', 'Mais força', 'More strength'),
        _option('fitness', 'Mais fôlego', 'Better endurance'),
        _option('consistency', 'Criar uma rotina', 'Build a routine'),
      ],
    ),
    _q(
      'schedule',
      'Quantos dias você pode treinar?',
      'How many days can you train?',
      [
        _option('two_days', '2 dias', '2 days'),
        _option('three_days', '3 dias', '3 days'),
        _option('four_days', '4 dias', '4 days'),
      ],
    ),
    _q('time', 'Quanto tempo por treino?', 'How long can each session be?', [
      for (final n in [20, 30, 45]) _option('$n', '$n min', '$n min'),
    ]),
    _q('place', 'Onde você gosta de treinar?', 'Where do you like to train?', [
      _option('home', 'Em casa', 'At home'),
      _option('gym', 'Na academia', 'At the gym'),
      _option('outdoors', 'Ao ar livre', 'Outdoors'),
    ]),
  ],
};
