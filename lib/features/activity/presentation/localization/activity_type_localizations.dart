import '../../domain/models/activity_type.dart';
import '../../../../l10n/generated/app_localizations.dart';

const Map<String, String> _activityCategoryNamesPtBr = {
  'cardio': 'Cardio',
  'strength': 'Força',
  'sports': 'Esportes',
  'combat': 'Lutas',
  'aquatic': 'Aquáticos',
  'mindBody': 'Mente e corpo',
  'recovery': 'Recuperação',
  'other': 'Outros',
};

String activityTypeLocalizedName(ActivityType type, AppLocalizations strings) {
  final serverName = type.displayName?.trim();
  if (serverName != null && serverName.isNotEmpty) return serverName;
  return type.id;
}

String activityCategoryLocalizedName(
  ActivityCategory category,
  AppLocalizations strings,
) {
  if (strings.localeName != 'en') {
    return _activityCategoryNamesPtBr[category.name] ?? category.name;
  }
  return switch (category) {
    ActivityCategory.cardio => strings.categoryCardio,
    ActivityCategory.strength => strings.categoryStrength,
    ActivityCategory.sports => strings.categorySports,
    ActivityCategory.combat => strings.categoryCombat,
    ActivityCategory.aquatic => strings.categoryAquatic,
    ActivityCategory.mindBody => strings.categoryMindBody,
    ActivityCategory.recovery => strings.categoryRecovery,
    ActivityCategory.other => strings.categoryOther,
  };
}
