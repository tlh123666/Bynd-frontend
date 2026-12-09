import 'dart:convert';
import 'dart:io';

import 'package:new_jcvital/features/activity/presentation/models/exercise_catalog_item.dart';

void installExerciseCatalogTestItems() {
  final rows =
      jsonDecode(
            File(
              'test/features/activity/fixtures/exercise_catalog.json',
            ).readAsStringSync(),
          )
          as List<dynamic>;
  ExerciseCatalogItem.testItems = rows
      .whereType<Map>()
      .map(
        (row) => ExerciseCatalogItem.fromJson(Map<String, dynamic>.from(row)),
      )
      .toList(growable: false);
}

void resetExerciseCatalogTestItems() {
  ExerciseCatalogItem.resetForTesting();
}
