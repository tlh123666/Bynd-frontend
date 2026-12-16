import 'dart:convert';

import 'package:new_jcvital/features/activity/data/workout_template_catalog_api.dart';

const _templateTranslations = <String, Map<String, String>>{
  'strengthDemoName1': {
    'en': 'Demonstration',
    'pt': 'Demonstração',
    'pt-BR': 'Demonstração',
  },
  'strengthDemoName2': {
    'en': 'Legs and glutes',
    'pt': 'Pernas e glúteos',
    'pt-BR': 'Pernas e glúteos',
  },
  'strengthDemoName3': {
    'en': 'Upper body',
    'pt': 'Superiores',
    'pt-BR': 'Superiores',
  },
  'strengthDemoName4': {
    'en': 'Full body',
    'pt': 'Corpo todo',
    'pt-BR': 'Corpo todo',
  },
  'strengthDemoName5': {'en': 'Legs', 'pt': 'Pernas', 'pt-BR': 'Pernas'},
  'strengthDemoName6': {
    'en': 'Upper body and core',
    'pt': 'Superiores e core',
    'pt-BR': 'Superiores e core',
  },
  'strengthDemoName7': {
    'en': 'Light workout · mobility',
    'pt': 'Treino leve · mobilidade',
    'pt-BR': 'Treino leve · mobilidade',
  },
};
void installWorkoutTemplateCatalogTestLoader() {
  WorkoutTemplateCatalogApi.testLoader = _loadWorkoutTemplateCatalog;
}

void removeWorkoutTemplateCatalogTestLoader() {
  WorkoutTemplateCatalogApi.testLoader = null;
}

void installFullTemplateCatalog() {
  WorkoutTemplateCatalogApi.testLoader =
      ({String? cursor, required int pageSize, required String locale}) =>
          _loadWorkoutTemplateCatalog(
            cursor: cursor,
            pageSize: pageSize,
            locale: locale,
            includeDemo: true,
          );
}

Future<Map<String, dynamic>> _loadWorkoutTemplateCatalog({
  bool includeDemo = false,
  String? cursor,
  required int pageSize,
  required String locale,
}) async {
  final start = cursor == null
      ? 0
      : int.tryParse(
              utf8.decode(base64Url.decode(base64Url.normalize(cursor))),
            ) ??
            0;
  final templates = <Map<String, Object?>>[
    if (includeDemo)
      _plan('catalog-demo-4', 'Demonstração', 'strengthDemoName1', [
        ('supino', 3, 8, 30.0),
        ('flexao', 3, 12, 0.0),
        ('prancha', 2, 45, 0.0),
        ('bike-ergometrica', 1, 10, 0.0),
      ]),
    _plan('catalog-legs-glutes', 'Pernas e glúteos', 'strengthDemoName2', [
      ('agachamento', 4, 10, 40.0),
      ('terra-romeno', 3, 10, 35.0),
      ('pelvica', 4, 10, 50.0),
      ('afundo', 3, 12, 20.0),
      ('abdutora', 3, 15, 35.0),
    ]),
    _plan('catalog-upper-body', 'Superiores', 'strengthDemoName3', [
      ('supino-incl', 4, 10, 24.0),
      ('puxada', 4, 10, 35.0),
      ('remada-baixa', 3, 12, 30.0),
      ('desenvolvimento', 3, 10, 16.0),
      ('lateral', 3, 12, 10.0),
      ('triceps-polia', 3, 12, 15.0),
    ]),
    _plan('catalog-full-body', 'Corpo todo', 'strengthDemoName4', [
      ('terra', 4, 6, 50.0),
      ('supino', 3, 8, 30.0),
      ('remada', 3, 10, 25.0),
      ('swing', 3, 15, 16.0),
      ('abdominal', 3, 15, 0.0),
    ]),
    _plan('catalog-legs', 'Pernas', 'strengthDemoName5', [
      ('legpress', 4, 12, 100.0),
      ('extensora', 3, 12, 30.0),
      ('flexora', 3, 12, 25.0),
      ('bulgaro', 3, 10, 16.0),
      ('panturrilha', 4, 15, 30.0),
    ]),
    _plan('catalog-upper-body-core', 'Superiores e core', 'strengthDemoName6', [
      ('supino', 4, 8, 30.0),
      ('puxada', 4, 10, 35.0),
      ('martelo', 3, 12, 16.0),
      ('triceps-frances', 3, 12, 12.0),
      ('elev-pernas', 3, 12, 0.0),
      ('prancha', 3, 45, 0.0),
    ]),
    _plan(
      'catalog-light-mobility',
      'Treino leve · mobilidade',
      'strengthDemoName7',
      [
        ('agachamento', 3, 12, 10.0),
        ('pelvica', 3, 12, 20.0),
        ('remada-baixa', 2, 12, 20.0),
        ('prancha', 3, 30, 0.0),
      ],
    ),
  ];
  final boundedStart = start.clamp(0, templates.length);
  final end = (boundedStart + pageSize).clamp(0, templates.length);
  return {
    'items': templates.sublist(boundedStart, end),
    'total': templates.length,
    'pageSize': pageSize,
    'nextCursor': end < templates.length
        ? base64Url.encode(utf8.encode('$end')).replaceAll('=', '')
        : null,
  };
}

Map<String, Object?> _plan(
  String id,
  String name,
  String localizationKey,
  List<(String, int, int, double)> definitions,
) => {
  'id': id,
  'name': name,
  'translations': _templateTranslations[localizationKey]!,
  'exercises': [
    for (final (exerciseId, setCount, amount, weight) in definitions)
      {
        'id': exerciseId,
        'sets': [
          for (var i = 0; i < setCount; i++)
            {'amount': amount, 'weight': weight},
        ],
      },
  ],
};
