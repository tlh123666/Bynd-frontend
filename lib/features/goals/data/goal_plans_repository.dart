import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/local_timezone.dart';

class GoalMetric {
  const GoalMetric(this.json);
  final Map<String, dynamic> json;
  String get key => json['key'] as String;
  String get unit => json['unit'] as String;
  String get direction => json['direction'] as String;
  double get minimum => (json['min'] as num).toDouble();
  double get maximum => (json['max'] as num).toDouble();
  double get increment => (json['step'] as num).toDouble();
  bool get canChangeValue => maximum > minimum;
  bool get usesNumericInput => key == 'calories' || key == 'protein';
  GoalTarget get defaultTarget => GoalTarget(
    key,
    (json['default'] as num).toDouble(),
    (json['days'] as num).toInt(),
  );
}

class GoalTemplate {
  const GoalTemplate(this.key, this.metrics, {this.premium = false});
  final String key;
  final List<GoalMetric> metrics;
  final bool premium;
  GoalMetric metric(String key) =>
      metrics.firstWhere((metric) => metric.key == key);

  factory GoalTemplate.fromJson(Map<String, dynamic> json) => GoalTemplate(
    json['key'] as String,
    _records(json['metrics']).map(GoalMetric.new).toList(growable: false),
    premium: json['premium'] == true,
  );
}

class GoalTarget {
  const GoalTarget(this.key, this.value, this.days);
  final String key;
  final double value;
  final int days;
  factory GoalTarget.fromJson(Map<String, dynamic> json) => GoalTarget(
    json['key'] as String,
    (json['goal'] as num).toDouble(),
    (json['days'] as num).toInt(),
  );

  Map<String, dynamic> toJson() => {'key': key, 'goal': value, 'days': days};
}

class GoalDay {
  const GoalDay(this.date, this.value, this.met);
  final DateTime date;
  final num? value;
  final bool? met;

  factory GoalDay.fromJson(Map<String, dynamic> json) => GoalDay(
    DateTime.parse(json['date'] as String),
    json['value'] as num?,
    json['met'] as bool?,
  );
}

class GoalProgress {
  const GoalProgress(this.target, this.finished, this.days);
  final GoalTarget target;
  final int finished;
  final List<GoalDay> days;

  factory GoalProgress.fromJson(Map<String, dynamic> json) => GoalProgress(
    GoalTarget.fromJson(json['target'] as Map<String, dynamic>),
    (json['finished'] as num).toInt(),
    _records(json['days']).map(GoalDay.fromJson).toList(growable: false),
  );
}

class GoalPlan {
  const GoalPlan(
    this.id,
    this.template,
    this.week,
    this.percent,
    this.progress, {
    this.setup,
  });
  final String id, template;
  final int week, percent;
  final List<GoalProgress> progress;
  final GoalSetup? setup;

  factory GoalPlan.fromJson(Map<String, dynamic> json) => GoalPlan(
    json['id'] as String,
    json['template'] as String,
    (json['week'] as num).toInt(),
    (json['percent'] as num).toInt(),
    _records(
      json['progress'],
    ).map(GoalProgress.fromJson).toList(growable: false),
    setup: switch (json['setup']) {
      final Map<String, dynamic> setup => GoalSetup.fromJson(setup),
      _ => null,
    },
  );
}

class GoalPhase {
  const GoalPhase(this.title, this.steps);
  final String title;
  final List<String> steps;
  Map<String, dynamic> toJson() => {'title': title, 'steps': steps};
}

class GoalSetup {
  const GoalSetup(this.answers, {this.summary = '', this.phases = const []});
  final Map<String, List<String>> answers;
  final String summary;
  final List<GoalPhase> phases;

  factory GoalSetup.fromJson(Map<String, dynamic> json) => GoalSetup(
    (json['answers'] as Map<String, dynamic>? ?? const {}).map(
      (key, value) => MapEntry(key, (value as List).cast<String>()),
    ),
    summary: json['summary'] as String? ?? '',
    phases: [
      for (final phase in _records(json['phases']))
        GoalPhase(
          phase['title'] as String,
          (phase['steps'] as List).cast<String>(),
        ),
    ],
  );

  Map<String, dynamic> toJson() => {
    'answers': answers,
    if (summary.isNotEmpty) 'summary': summary,
    if (phases.isNotEmpty)
      'phases': phases.map((phase) => phase.toJson()).toList(),
  };
}

class GoalDraft {
  const GoalDraft(this.setup, this.targets);
  final GoalSetup setup;
  final List<GoalTarget> targets;
}

class GoalPlans {
  const GoalPlans(this.templates, this.active);
  final List<GoalTemplate> templates;
  final List<GoalPlan> active;
  GoalTemplate template(String key) =>
      templates.firstWhere((item) => item.key == key);

  factory GoalPlans.fromJson(Map<String, dynamic> json) => GoalPlans(
    _records(
      json['templates'],
    ).map(GoalTemplate.fromJson).toList(growable: false),
    _records(json['active']).map(GoalPlan.fromJson).toList(growable: false),
  );
}

Iterable<Map<String, dynamic>> _records(Object? value) =>
    (value as List? ?? const []).cast<Map<String, dynamic>>();

abstract interface class GoalPlansRepository {
  Future<GoalPlans> load();
  Future<void> start(GoalTemplate template, List<GoalTarget> targets);
  Future<void> edit(String id, List<GoalTarget> targets);
  Future<void> end(String id);
  void dispose();
}

abstract interface class GuidedGoalPlans {
  Future<void> startGuided(
    GoalTemplate template,
    List<GoalTarget> targets,
    GoalSetup setup,
  );
  Future<GoalDraft> draft(
    GoalTemplate template,
    GoalSetup setup,
    String locale,
  );
}

class RemoteGoalPlans implements GoalPlansRepository, GuidedGoalPlans {
  RemoteGoalPlans(this.client) : _token = AuthSession.instance.accessToken;

  static const _path = '/me/goal-plans';
  final ApiClient client;
  final String? _token;

  @override
  Future<GoalPlans> load() async => GoalPlans.fromJson(
    await client.request('GET', _path, expectedAccessToken: _token),
  );

  @override
  Future<void> start(GoalTemplate template, List<GoalTarget> targets) =>
      _start(template, targets);

  @override
  Future<void> startGuided(
    GoalTemplate template,
    List<GoalTarget> targets,
    GoalSetup setup,
  ) => _start(template, targets, setup: setup);

  Future<void> _start(
    GoalTemplate template,
    List<GoalTarget> targets, {
    GoalSetup? setup,
  }) async {
    await client.request(
      'POST',
      _path,
      expectedAccessToken: _token,
      body: {
        'template': template.key,
        'timezone': localIanaTimezone(),
        'targets': targets.map((target) => target.toJson()).toList(),
        if (setup != null) 'setup': setup.toJson(),
      },
    );
  }

  @override
  Future<GoalDraft> draft(
    GoalTemplate template,
    GoalSetup setup,
    String locale,
  ) async {
    final data = await client.request(
      'POST',
      '$_path/draft',
      expectedAccessToken: _token,
      body: {
        'template': template.key,
        'answers': setup.answers,
        'locale': locale,
      },
    );
    return GoalDraft(
      GoalSetup.fromJson(data['setup'] as Map<String, dynamic>),
      _records(
        data['targets'],
      ).map(GoalTarget.fromJson).toList(growable: false),
    );
  }

  @override
  Future<void> edit(String id, List<GoalTarget> targets) async {
    await client.request(
      'PUT',
      '$_path/${Uri.encodeComponent(id)}',
      expectedAccessToken: _token,
      body: {'targets': targets.map((target) => target.toJson()).toList()},
    );
  }

  @override
  Future<void> end(String id) async {
    await client.request(
      'POST',
      '$_path/${Uri.encodeComponent(id)}/end',
      expectedAccessToken: _token,
    );
  }

  @override
  void dispose() => client.close();
}
