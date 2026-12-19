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

/// Cached catalogs can predate the server's localized activity descriptions.
String activityTypeSubtitle(ActivityType type, AppLocalizations s) {
  final description = type.description?.trim();
  if (description != null && description.isNotEmpty) return description;
  switch (type.id) {
    case 'hyrox':
      return s.activityHintHyrox;
    case 'triatlo' || 'duatlo':
      return s.activityHintRaceStages;
    case 'natacao':
      return s.activityHintPoolPace;
    case 'hiit' || 'pular-corda':
      return s.activityHintIntervals;
    case 'eliptico' ||
        'esteira' ||
        'spinning' ||
        'assault-bike' ||
        'remo-ergometro' ||
        'ski-erg' ||
        'escada' ||
        'degraus':
      return s.activityHintMachineDistance;
    case 'polo-aquatico':
      return '4 ${s.liveMatchUnitsQuarter(4)}';
  }
  if (type.hasRouteToggle ||
      type.livePageFamily == ActivityLivePageFamily.map) {
    return s.activityHintGps;
  }
  if (type.usesStrengthSets) return s.activityHintSetsWeight;
  final match = type.matchStructure;
  if (match.format == ActivityMatchFormat.rounds) return s.activityHintRounds;
  final count = match.segmentCount;
  final unit = switch (match.segmentUnit) {
    ActivityMatchSegmentUnit.half => s.liveMatchUnitsHalf(count),
    ActivityMatchSegmentUnit.quarter => s.liveMatchUnitsQuarter(count),
    ActivityMatchSegmentUnit.period => s.liveMatchUnitsPeriod(count),
    ActivityMatchSegmentUnit.chukker => s.liveMatchUnitsChukker(count),
    null => null,
  };
  if (unit != null) return '$count $unit';
  if (type.livePageFamily == ActivityLivePageFamily.stress) {
    return s.activityHintHeartRateNoMovement;
  }
  if (type.category == ActivityCategory.sports ||
      type.category == ActivityCategory.combat) {
    return s.activityHintGameTime;
  }
  if (type.livePageFamily == ActivityLivePageFamily.calm) {
    return s.activityHintBreathingCalm;
  }
  if (type.category == ActivityCategory.other) {
    return s.activityHintStepsMovement;
  }
  return s.activityHintTimeHeartRate;
}
