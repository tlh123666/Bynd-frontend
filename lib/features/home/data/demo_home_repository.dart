import '../domain/home_models.dart';
import '../domain/home_feed.dart';
import '../domain/home_repository.dart';

/// Explicit config/demo.json only. Samples mirror the reference prototype.
class DemoHomeRepository implements HomeRepository {
  final Map<String, List<HomeDiaryEvent>> _events = {};
  @override
  Future<HomeSnapshot> fetch(DateTime date, String locale) async {
    final past = homeDay(date).isBefore(homeDay(DateTime.now()));
    final en = locale.startsWith('en');
    final temperature = [
      -.2,
      0.0,
      -.2,
      -.1,
      -.2,
      0.0,
      -.1,
      .0,
      .0,
      .1,
      .1,
      .2,
      .4,
      .2,
      .2,
      .2,
      .3,
    ];
    const values = [
      462,
      6240,
      58,
      54,
      97,
      43,
      4600,
      1299,
      38,
      1394,
      399,
      14.2,
      .3,
    ];
    final captions = en
        ? [
            'goal 8h',
            'goal 8,000',
            'above 51 – 56',
            'below 55 – 67',
            'within 95 – 100',
            'great for 30–39',
          ]
        : [
            'meta 8h',
            'meta 8.000',
            'acima de 51 – 56',
            'abaixo de 55 – 67',
            'dentro de 95 – 100',
            'ótimo p/ 30–39',
          ];
    return HomeSnapshot(
      date: date,
      userId: 'demo',
      firstName: 'Clara',
      patterns: past ? null : 3,
      sleepScore: past ? 72 : 82,
      stressScore: past ? 66 : 61,
      restingHeartRateAlert: (
        currentBpm: 58,
        baselineLowerBpm: 51,
        baselineUpperBpm: 56,
        deviationBpm: 2,
        consecutiveNights: 5,
      ),
      feed: HomeFeed(
        sleepTarget: 480,
        stepTarget: 8000,
        activeTarget: 45,
        bedtime: const HomeBedtimePlan(23, 15),
        cycle: HomeCyclePreview(
          demo: true,
          settings: const {
            'trackingEnabled': true,
            'temperatureTracking': true,
            'typicalCycleDays': 28,
            'typicalPeriodDays': 5,
          },
          periodStarts: [homeDay(date, 20)],
          temperatures: [
            for (final (i, value) in temperature.indexed)
              (date: homeDay(date, 16 - i), value: value),
          ],
        ),
      ),
      title: en
          ? (past
                ? 'The short night took a toll.'
                : 'Your body is asking for a lighter day.')
          : (past
                ? 'A noite curta cobrou o dia.'
                : 'Seu corpo pede um dia leve hoje.'),
      paragraphs: [
        en
            ? (past
                  ? 'Recovery was 51 (your normal is 67 to 85), after 6h14 of sleep with a score of 72. You trained legs and glutes at 07:15 (55 min), took 5,944 steps and had your stress peak at 14:00. The next day, recovery rose to 57.'
                  : 'You had your best night of the week (7h42, score 82), and recovery rose from 51 to 57. It is still below your usual range of 67 to 85, with HRV below normal for five nights. Three hard workouts and two short nights may be weighing on you. Today, keep training light and use the morning for work that takes focus.')
            : (past
                  ? 'A recuperação veio em 51 (seu normal é 67 a 85), depois de 6h14 de sono com nota 72. Você fez força · pernas e glúteos às 07:15 (55 min), deu 5.944 passos, teve o pico de estresse às 14:00. No dia seguinte, a recuperação subiu para 57.'
                  : 'Você teve a melhor noite da semana (7h42, nota 82), e a recuperação subiu de 51 para 57. Ainda fica abaixo da sua faixa habitual, de 67 a 85, e a VFC está há 5 noites abaixo do seu normal. Três treinos fortes e duas noites curtas podem estar pesando nisso. Hoje, prefira um treino leve e use a manhã, das 9h às 12h, para o que exige mais da cabeça.'),
      ],
      recommendation: en
          ? 'Slow down now and go to bed at 23h.'
          : 'Desacelere agora e deite às 23h.',
      measurements: {
        for (final signal in HomeSignal.values)
          signal: HomeMeasurement(
            signal,
            value: values[signal.index],
            caption: signal.index < 6 ? captions[signal.index] : '',
            statusLabel: switch (signal) {
              HomeSignal.rhr => en ? 'Above normal' : 'Acima do normal',
              HomeSignal.hrv => en ? 'Below normal' : 'Abaixo do normal',
              HomeSignal.oxygen => en ? 'Good' : 'Bom',
              HomeSignal.vo2 => en ? 'Great' : 'Ótimo',
              _ => '',
            },
            status:
                [
                  HomeSignal.steps,
                  HomeSignal.rhr,
                  HomeSignal.hrv,
                ].contains(signal)
                ? HomeSignalStatus.attention
                : HomeSignalStatus.good,
          ),
      },
    );
  }

  @override
  Future<List<HomeHistoryPoint>> history(
    HomeSignal signal,
    DateTime date,
    String locale,
  ) async {
    final snapshot = await fetch(date, locale);
    final value = snapshot.measurement(signal).value!;
    return List.generate(
      7,
      (i) => HomeHistoryPoint(
        homeDay(date, 6 - i),
        signal == HomeSignal.sleep
            ? [360, 397, 411, 442, 374, 466, 462][i]
            : value * [0.92, 0.96, 0.89, 1.02, 0.97, 1.01, 1][i],
      ),
    );
  }

  @override
  Future<List<HomeDiaryEvent>> diary(DateTime date, String locale) async =>
      List.unmodifiable(_events[homeDateKey(date)] ?? []);
  @override
  Future<void> saveDiary(
    DateTime date,
    String locale, {
    required String category,
    required String label,
    required String note,
  }) async {
    (_events[homeDateKey(date)] ??= []).add(
      HomeDiaryEvent(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        label: label,
        category: category,
        note: note,
        occurredAt: DateTime.now(),
      ),
    );
  }

  @override
  void dispose() {}
}
