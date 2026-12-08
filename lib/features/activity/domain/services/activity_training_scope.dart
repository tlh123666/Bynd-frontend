import '../models/activity_type.dart';
import '../models/activity_type_catalog.dart';

/// Decides whether an activity counts toward training statistics.
///
/// The server applies the same rule with `OnlyTrainingSessions`: a catalog
/// entry marked non-training (recovery / daily activities) is excluded, while
/// historical IDs that are not in the catalog are still counted as training.
/// Keeping both sides aligned prevents a sauna from being reported as a
/// workout on one screen but not on another.
abstract final class ActivityTrainingScope {
  static bool isTrainingId(String? id) {
    if (id == null || id.isEmpty) return true;
    final type = ActivityTypeCatalog.findById(id);
    return type == null || type.isTraining;
  }

  /// Whether a persisted local session counts as training.
  ///
  /// Sessions saved after the catalog flag was introduced carry `isTraining`.
  /// Older sessions fall back to the catalog so the statistic stays stable.
  static bool isTrainingSession(Map<String, dynamic> session) {
    final saved = session['isTraining'];
    if (saved is bool) return saved;
    return isTrainingId(session['activityId']?.toString());
  }

  static bool isTrainingWorkout({String? activityId, bool? remoteFlag}) =>
      remoteFlag ?? isTrainingId(activityId);
}
