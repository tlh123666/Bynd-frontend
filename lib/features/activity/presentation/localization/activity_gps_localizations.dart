import '../../../../l10n/generated/app_localizations.dart';
import '../../application/activity_location_controller.dart';

/// 在准备页和运动页统一展示定位状态。
String activityGpsLabel(AppLocalizations s, ActivityGpsStatus status) =>
    switch (status) {
      ActivityGpsStatus.ready => s.activityGpsReady,
      ActivityGpsStatus.locating => s.activityGpsLocating,
      ActivityGpsStatus.serviceDisabled => s.activityGpsDisabled,
      ActivityGpsStatus.denied => s.activityGpsDenied,
      ActivityGpsStatus.deniedForever => s.activityGpsDeniedForever,
      ActivityGpsStatus.timedOut => s.activityGpsTimedOut,
      ActivityGpsStatus.lowAccuracy => s.activityGpsLowAccuracy,
      ActivityGpsStatus.signalLost => s.activityGpsSignalLost,
      ActivityGpsStatus.off => s.activityGpsError,
    };
