import 'package:new_jcvital/features/activity/data/activity_type_directory_service.dart';
import 'workout_template_catalog_test_support.dart';
import 'package:new_jcvital/features/activity/domain/services/activity_training_scope.dart';
import 'package:new_jcvital/features/activity/domain/models/activity_type.dart';
import 'fixtures/activity_type_catalog.dart';
import 'fixtures/activity_type_hints_pt_br.dart';
import 'fixtures/activity_type_names_pt_br.dart';
import 'fixtures/activity_type_search_aliases.dart';

void installActivityTypeDirectoryTestLoader() {
  // The store is a process-wide singleton: reset it so one test's snapshot or
  // cached fallback cannot leak into the next one.
  ActivityDirectoryStore.instance.resetForTesting();
  ActivityTypeDirectoryService.testLoader = testActivityTypeDirectory;
  installWorkoutTemplateCatalogTestLoader();
}

Future<ActivityTypeDirectoryData> testActivityTypeDirectory({
  required String locale,
}) async {
  final language = locale.split(RegExp('[-_]')).first.toLowerCase();
  final items = ActivityTypeCatalog.all
      .map((type) {
        final portugueseName = activityTypeNamesPtBr[type.id] ?? type.id;
        return ActivityType(
          id: type.id,
          category: type.category,
          livePageFamily: type.livePageFamily,
          launchMode: type.launchMode,
          matchStructure: type.matchStructure,
          hasRouteToggle: type.hasRouteToggle,
          supportedMetrics: activityTypeHintPtBr(type) == 'distância da máquina'
              ? const ['duration', 'distance']
              : type.supportedMetrics,
          usesStrengthSets: type.usesStrengthSets,
          displayName: switch (language) {
            'pt' => portugueseName,
            'en' when type.id == 'corrida' => 'Running',
            _ => type.id,
          },
          description: language == 'pt' ? activityTypeHintPtBr(type) : null,
          searchAliases: [
            type.id,
            portugueseName,
            if (type.id == 'musculacao') 'strength training',
            ?activityTypeSearchAliasesZh[type.id],
          ],
        );
      })
      .toList(growable: false);

  return ActivityTypeDirectoryData(
    locale: language,
    version: 1,
    categories: [
      for (final category in ActivityCategory.values)
        ActivityTypeDirectoryCategory(
          category: category,
          items: items
              .where((type) => type.category == category)
              .toList(growable: false),
        ),
    ],
  );
}

void removeActivityTypeDirectoryTestLoader() {
  ActivityTypeDirectoryService.testLoader = null;
  removeWorkoutTemplateCatalogTestLoader();
  ActivityDirectoryStore.instance.resetForTesting();
  ActivityTrainingScope.resetForTesting();
}
