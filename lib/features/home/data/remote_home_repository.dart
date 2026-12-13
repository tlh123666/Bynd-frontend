import '../../../core/network/api_client.dart';
import '../../../core/utils/local_timezone.dart';
import '../../atlas/data/models/mapa.dart';
import '../../community/data/remote_community_repository.dart';
import '../domain/home_models.dart';
import '../domain/home_feed.dart';
import '../domain/home_repository.dart';
import 'remote_home_feed.dart';

/// Reuses the authenticated APIs already shared with JCVital. No prototype
/// numbers, reference ranges or health judgements are invented in this adapter.
class RemoteHomeRepository implements HomeRepository {
  RemoteHomeRepository(this.client, {String Function()? timezone})
    : _timezone = timezone ?? localIanaTimezone;
  final ApiClient client;
  final String Function() _timezone;

  Future<HomeChallenge?> pendingChallenge(
    DateTime now, {
    String? accessToken,
  }) async {
    final yesterday = now.hour < 10;
    if (!yesterday && now.hour < 18) return null;
    final target = homeDay(now, yesterday ? 1 : 0);
    final community = RemoteCommunityRepository(
      client,
      expectedAccessToken: accessToken,
    );
    int calendarDay(DateTime day) =>
        DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    for (final item in await community.listChallenges()) {
      final started = item.startedAt?.toLocal();
      if (item.enrollmentStatus != 'participating' ||
          item.accessState != 'available' ||
          started == null) {
        continue;
      }
      final dayNumber = calendarDay(target) - calendarDay(started) + 1;
      if (dayNumber < 1 || dayNumber > item.durationDays) continue;
      final detail = await community.challengeDetail(item.id);
      final day = detail.days
          .where((day) => day.dayNumber == dayNumber)
          .firstOrNull;
      if (detail.enrollmentStatus != 'participating' ||
          detail.startedAt != item.startedAt ||
          day == null ||
          day.trackingMode != 'manual' ||
          day.checkedIn ||
          day.completed) {
        continue;
      }
      return HomeChallenge(
        id: detail.id,
        slug: detail.slug,
        title: detail.title,
        dayNumber: dayNumber,
        completedDays: detail.completedDayCount,
        totalDays: detail.durationDays,
        yesterday: yesterday,
      );
    }
    return null;
  }

  Future<void> markChallenge(
    HomeChallenge challenge,
    bool completed, {
    String? accessToken,
  }) => RemoteCommunityRepository(
    client,
    expectedAccessToken: accessToken,
  ).markChallengeDay(challenge.id, challenge.dayNumber, completed: completed);

  Future<HomeNarrative?> narrative(
    DateTime date,
    String locale, {
    String? accessToken,
  }) async {
    final data = await client.request(
      'GET',
      '/ai/directions/home-narrative',
      queryParameters: {
        'date': homeDateKey(date),
        'timezone': _timezone(),
        'locale': locale,
      },
      expectedAccessToken: accessToken,
      responseTimeout: const Duration(seconds: 22),
    );
    final title = data['title'];
    final insight = data['insight'];
    final recommendation = data['recommendation'];
    if (data['statDate'] != homeDateKey(date) ||
        title is! String ||
        title.trim().isEmpty ||
        insight is! String ||
        insight.trim().isEmpty ||
        recommendation is! String ||
        recommendation.trim().isEmpty) {
      return null;
    }
    return HomeNarrative(
      title,
      insight,
      recommendation,
      observations: data['observations'] is String
          ? data['observations'] as String
          : '',
    );
  }

  Map<String, String> _query(DateTime date, String locale) => {
    'statDate': homeDateKey(date),
    'timezone': _timezone(),
    'locale': locale,
  };

  Future<Map<String, dynamic>> _summary(
    DateTime date, {
    String? accessToken,
  }) async {
    try {
      return await client.request(
        'GET',
        '/me/health-data/daily-summary',
        queryParameters: {'statDate': homeDateKey(date)},
        expectedAccessToken: accessToken,
      );
    } on ApiException catch (e) {
      if (e.code == 'http_404') return {};
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _sleep(DateTime date, {String? accessToken}) =>
      client.request(
        'GET',
        '/me/sleep/experience',
        queryParameters: {'date': homeDateKey(date)},
        expectedAccessToken: accessToken,
      );

  Future<Map<String, dynamic>> _heart(DateTime date, {String? accessToken}) =>
      client.request(
        'GET',
        '/me/heart-rate/experience',
        queryParameters: {'date': homeDateKey(date), 'timezone': _timezone()},
        expectedAccessToken: accessToken,
      );

  num? _signalValue(
    HomeSignal signal,
    Map<String, dynamic> summary,
    Object? sleep,
    Object? heart,
  ) {
    final value = switch (signal) {
      HomeSignal.sleep when sleep is Map && sleep['hasData'] == true =>
        sleep['sleepMinutes'] ?? summary[signal.jsonKey],
      HomeSignal.rhr when heart is Map =>
        heart['restingHeartRate'] ?? summary[signal.jsonKey],
      _ => summary[signal.jsonKey],
    };
    return value is num && value.isFinite ? value : null;
  }

  Future<
    ({
      Map<HomeSignal, HomeMeasurement> measurements,
      double? sleepScore,
      double? stressScore,
      HomeRestingHeartRateAlert? restingHeartRateAlert,
    })
  >
  readSignalChanges(HomeSnapshot previous, {String? accessToken}) async {
    Future<Map<String, dynamic>?> available(
      Future<Map<String, dynamic>> read,
    ) async {
      try {
        return await read;
      } on ApiException {
        return null;
      }
    }

    final date = previous.date;
    final [summary, sleep, heart] = await Future.wait([
      available(_summary(date, accessToken: accessToken)),
      available(_sleep(date, accessToken: accessToken)),
      available(_heart(date, accessToken: accessToken)),
    ]);
    final changes = <HomeSignal, HomeMeasurement>{};
    for (final signal in HomeSignal.values) {
      final oldValue = previous.measurement(signal).value;
      final primaryAvailable = switch (signal) {
        HomeSignal.sleep => sleep != null,
        HomeSignal.rhr => heart != null,
        _ => summary != null,
      };
      if (!primaryAvailable && oldValue != null) continue;
      final value = _signalValue(
        signal,
        summary ?? const {},
        sleep?['summary'],
        heart?['summary'],
      );
      if (value == oldValue || (value == null && summary == null)) continue;
      // The old qualitative explanation may describe a different reading.
      changes[signal] = HomeMeasurement(signal, value: value);
    }
    return (
      measurements: changes,
      sleepScore: sleep == null
          ? previous.sleepScore
          : _sleepScore(sleep['summary']),
      stressScore: summary == null
          ? previous.stressScore
          : healthPanelScore(summary['stressScore']),
      restingHeartRateAlert: heart == null
          ? previous.restingHeartRateAlert
          : homeRestingHeartRateAlert(heart),
    );
  }

  @override
  Future<HomeSnapshot> fetch(DateTime date, String locale) async {
    var partial = false;
    Future<Map<String, dynamic>> optional(
      Future<Map<String, dynamic>> future,
    ) async {
      try {
        return await future;
      } on ApiException catch (e) {
        if (e.code == 'authentication_required') rethrow;
        partial = true;
        return {};
      }
    }

    final feedFuture = RemoteHomeFeed(client).load(date);
    final results = await Future.wait([
      feedFuture,
      Future.wait([
        client.request(
          'GET',
          '/me/health-data/today-direction',
          queryParameters: _query(date, locale),
        ),
        _summary(date),
        optional(client.request('GET', '/me/profile')),
        optional(_sleep(date)),
        optional(_heart(date)),
        // Mapa describes current relationships, not a historical day's snapshot.
        if (homeDay(date) == homeDay(DateTime.now()))
          optional(client.request('GET', '/mapa/overview')),
      ]),
    ]);
    final feed = results[0] as HomeFeed;
    final responses = results[1] as List<Map<String, dynamic>>;
    final direction = responses[0],
        summary = responses[1],
        profile = responses[2];
    final sleep = responses[3]['summary'];
    final heart = responses[4]['summary'];
    final descriptions = <String, Map<String, dynamic>>{};
    for (final raw in direction['healthMetrics'] as List? ?? []) {
      if (raw is Map<String, dynamic>) descriptions['${raw['type']}'] = raw;
    }
    final measurements = <HomeSignal, HomeMeasurement>{};
    const aliases = {
      HomeSignal.rhr: 'heart_rate',
      HomeSignal.oxygen: 'blood_oxygen',
    };
    for (final signal in HomeSignal.values) {
      final description = descriptions[aliases[signal] ?? signal.name];
      // Heart-rate analysis can concern average HR, not resting HR. Do not
      // attach that status to the resting measurement.
      final message = signal == HomeSignal.rhr
          ? ''
          : description?['message'] as String? ?? '';
      measurements[signal] = HomeMeasurement(
        signal,
        value: _signalValue(signal, summary, sleep, heart),
        caption: message,
        status: signal == HomeSignal.rhr
            ? HomeSignalStatus.neutral
            : switch (description?['status']) {
                'good' || 'normal' || 'optimal' => HomeSignalStatus.good,
                'attention' || 'low' || 'high' => HomeSignalStatus.attention,
                _ => HomeSignalStatus.neutral,
              },
      );
    }
    final mapa = responses.length == 6 ? responses[5] : <String, dynamic>{};
    final relationships = mapa['display_relationships'];
    return HomeSnapshot(
      date: date,
      title: direction['title'] as String? ?? '',
      paragraphs: [
        if ((direction['insight'] as String? ?? '').isNotEmpty)
          direction['insight'] as String,
      ],
      recommendation: direction['recommendation'] as String? ?? '',
      measurements: measurements,
      userId: profile['id'] as String? ?? profile['userId'] as String? ?? '',
      firstName: (profile['fullName'] as String? ?? '')
          .trim()
          .split(RegExp(r'\s+'))
          .first,
      avatarUrl: profile['avatarUrl'] as String?,
      patterns: relationships is List ? relationships.length : null,
      mapa: mapa.isEmpty ? null : MapaOverview.fromJson(mapa),
      sleepScore: _sleepScore(sleep),
      stressScore: healthPanelScore(summary['stressScore']),
      partial: partial,
      feed: feed,
      alert: HomeAlert.fromJson(direction['alert']),
      restingHeartRateAlert: homeRestingHeartRateAlert(responses[4]),
    );
  }

  double? _sleepScore(Object? summary) =>
      summary is Map && summary['hasData'] == true
      ? healthPanelScore(summary['sleepScore'])
      : null;

  @override
  Future<List<HomeHistoryPoint>> history(
    HomeSignal signal,
    DateTime date,
    String locale,
  ) async {
    // Bounded to 7 days. Missing days stay gaps; zero is a valid measurement.
    return Future.wait(
      List.generate(7, (i) async {
        final day = homeDay(date, 6 - i);
        final summary = await _summary(day);
        final value = summary[signal.jsonKey];
        return HomeHistoryPoint(
          day,
          value is num && value.isFinite ? value : null,
        );
      }),
    );
  }

  @override
  Future<List<HomeDiaryEvent>> diary(DateTime date, String locale) async {
    final data = await client.request(
      'GET',
      '/me/diary/${homeDateKey(date)}',
      queryParameters: {'timezone': _timezone(), 'locale': locale},
    );
    return [
      for (final item in data['events'] as List? ?? [])
        if (item is Map<String, dynamic>) HomeDiaryEvent.fromJson(item),
    ];
  }

  @override
  Future<void> saveDiary(
    DateTime date,
    String locale, {
    required String category,
    required String label,
    required String note,
  }) async {
    await client.request(
      'POST',
      '/me/diary/events/batch',
      body: {
        'date': homeDateKey(date),
        'timezone': _timezone(),
        'locale': locale,
        'events': [
          {
            'category': category,
            'label': label,
            'note': note,
            'inputMethod': 'quick',
          },
        ],
      },
    );
  }

  @override
  void dispose() => client.close();
}
