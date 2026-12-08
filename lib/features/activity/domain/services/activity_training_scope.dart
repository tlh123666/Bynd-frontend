import 'package:flutter/foundation.dart';

import '../models/activity_type.dart';
import '../models/activity_type_catalog.dart';

/// Decides whether an activity counts toward training statistics.
///
/// The server applies the same rule with `OnlyTrainingSessions`: a catalog
/// entry marked non-training (recovery / daily activities) is excluded, while
/// historical IDs that are not in the catalog are still counted as training.
/// The backend catalog is operator-editable, so the directory snapshot loaded
/// from the server is the source of truth; [ActivityTypeCatalog] is only an
/// offline fallback before the directory is available.
abstract final class ActivityTrainingScope {
  /// Server-owned isTraining values keyed by activity id. Replaced on every
  /// successful directory load so operator edits and newly added activities
  /// are reflected in every statistics surface.
  static final Map<String, bool> _serverTrainingFlags = {};

  /// Replaces the server flags with a full directory snapshot. This is a full
  /// replace, not a merge: disabling an activity removes it from the server
  /// directory and must stop it counting as training.
  static void applyDirectory(Iterable<ActivityType> types) {
    applyServerFlags({for (final type in types) type.id: type.isTraining});
  }

  @visibleForTesting
  static void applyServerFlags(Map<String, bool> flags) {
    _serverTrainingFlags
      ..clear()
      ..addAll(flags);
  }

  @visibleForTesting
  static void resetForTesting() => _serverTrainingFlags.clear();

  static bool isTrainingId(String? id) {
    // A missing id is legacy data and still counts, but an empty activity type
    // is not a training session: the backend scope excludes it the same way.
    if (id == null) return true;
    if (id.isEmpty) return false;
    final serverFlag = _serverTrainingFlags[id];
    if (serverFlag != null) return serverFlag;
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
