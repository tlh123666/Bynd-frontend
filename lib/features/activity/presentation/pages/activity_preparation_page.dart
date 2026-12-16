import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/auth/auth_scope.dart';
import '../../../../l10n/app_localizations_context.dart';

import '../../../../design_system/components/elastic_refresh_container.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_dimensions.dart';
import '../../../../design_system/tokens/app_typography.dart';
import '../../domain/models/activity_type.dart';
import '../../application/activity_location_controller.dart';
import '../../../device/application/device_scope.dart';
import '../../../device/presentation/widgets/band_battery_icon.dart';
import '../widgets/activity_route_map.dart';
import '../widgets/activity_session_overlay.dart';
import '../../data/local_workout_store.dart';
import '../localization/activity_type_localizations.dart';
import '../localization/activity_gps_localizations.dart';
import '../widgets/activity_selection_sheet.dart';
import '../widgets/activity_preparation_controls.dart';
import '../widgets/activity_preparation_heart_rate.dart';
import '../widgets/activity_type_icon.dart';
import 'breathing_page.dart';

/// 活动准备页：共享运动配置，并按需启用定位预览。
class ActivityPreparationPage extends StatefulWidget {
  const ActivityPreparationPage({
    required this.initialActivity,
    this.initialWorkout,
    this.locationSource,
    super.key,
  });

  final ActivityType initialActivity;
  final LocalWorkoutPlan? initialWorkout;
  final ActivityLocationSource? locationSource;

  @override
  State<ActivityPreparationPage> createState() =>
      _ActivityPreparationPageState();
}

class _ActivityPreparationPageState extends State<ActivityPreparationPage>
    with WidgetsBindingObserver {
  late ActivityType _activity = widget.initialActivity;
  late LocalWorkoutPlan? _workout = widget.initialWorkout?.copy();
  bool _routeRecordingEnabled = false;
  bool _locationTransferred = false;
  int _previewRevision = 0;
  bool _starting = false;
  GlobalKey _controlsKey = GlobalKey();
  String? _controlsOwner;
  bool _disposed = false;
  late ActivityLocationController _location = ActivityLocationController(
    source: widget.locationSource,
    policy: ActivityLocationPolicy.forActivityId(_activity.id),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 具有路线能力的运动默认打开预览，是否定位成功仍由权限和设备状态决定。
    _routeRecordingEnabled = _activity.hasRouteToggle;
    if (_routeRecordingEnabled) unawaited(_location.enable());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Once the live session takes ownership, its location stream must survive
    // backgrounding; the preparation page no longer controls that lifecycle.
    if (!_routeRecordingEnabled || _locationTransferred) return;
    if (state == AppLifecycleState.resumed &&
        _location.status == ActivityGpsStatus.off) {
      _location.enable();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _location.disable();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposed = true;
    if (!_locationTransferred) _location.dispose();
    super.dispose();
  }

  void _setRouteEnabled(bool enabled) {
    setState(() => _routeRecordingEnabled = enabled);
    if (enabled) {
      _location.enable();
    } else {
      _location.disable();
    }
  }

  Future<void> _startActivity(int? targetLoad) async {
    if (_starting || _locationTransferred) return;
    _starting = true;
    try {
      final owner = AuthScope.maybeOf(context)?.userId;
      final activity = _activity;
      final recordRoute = activity.hasRouteToggle && _routeRecordingEnabled;
      bool canStart() {
        if (!mounted ||
            ModalRoute.of(context)?.isCurrent != true ||
            AuthScope.maybeOf(context)?.userId != owner ||
            activity != _activity ||
            recordRoute !=
                (_activity.hasRouteToggle && _routeRecordingEnabled)) {
          return false;
        }
        if (recordRoute && !_location.hasFreshPosition) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.activityGpsRequired)),
          );
          return false;
        }
        return true;
      }

      if (ActivitySessionOverlay.isActive) {
        final saved = await ActivitySessionOverlay.confirmReplacement(
          context,
          owner,
          canStart: canStart,
        );
        if (!saved || !mounted || ActivitySessionOverlay.isActive) return;
      }
      if (!canStart()) return;
      _launchActivity(targetLoad, recordRoute);
    } finally {
      _starting = false;
    }
  }

  void _launchActivity(int? targetLoad, bool recordRoute) {
    _locationTransferred = true;
    ActivitySessionOverlay.show(
      context,
      location: _location,
      recordRoute: recordRoute,
      activityName: activityTypeLocalizedName(_activity, context.l10n),
      activity: _activity,
      workout: _workout?.copy(),
      targetLoad: targetLoad,
      ownerUserId: AuthScope.maybeOf(context)?.userId,
      onMinimized: () {
        // 准备页退出后由会话持有定位，悬浮入口回到开始运动前的页面。
        if (mounted &&
            ModalRoute.of(context)?.isCurrent == true &&
            Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      },
      onDisposed: () {
        // Overlay 的 dispose 发生在组件树卸载期间，此时通知准备页监听器会触发 tree locked。
        // 延至本帧结束再归还定位控制器，并重新检查准备页是否仍然存在。
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_disposed) {
            _location.dispose();
          } else {
            _locationTransferred = false;
            _location.clearRecording();
          }
        });
      },
    );
  }

  Future<void> _changeActivity() async {
    final selected = await ActivitySelectionSheet.show(
      context,
      selectedId: _activity.id,
      title: context.l10n.localeName.startsWith('pt')
          ? 'Trocar modalidade'
          : 'Change activity',
      waitForExit: true,
    );
    if (!mounted || selected == null || selected.id == _activity.id) return;

    // 呼吸训练有独立页面。在准备页里换活动时同样要按目录能力分流，
    // 否则换到呼吸类活动会落在通用准备页，记录也不会算成呼吸训练。
    if (selected.launchMode == ActivityLaunchMode.breathing) {
      await _location.disable();
      if (!mounted) return;
      await Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute<void>(
          builder: (_) => BreathingPage(activity: selected),
        ),
      );
      return;
    }

    // Changing modality inside preparation never opens a template sheet.
    await _location.disable();
    if (!mounted) return;
    _location.dispose();
    setState(() {
      _activity = selected;
      _workout = null;
      _routeRecordingEnabled = selected.hasRouteToggle;
      _location = ActivityLocationController(
        source: widget.locationSource,
        policy: ActivityLocationPolicy.forActivityId(selected.id),
      );
    });
    if (_routeRecordingEnabled) unawaited(_location.enable());
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final activityName = activityTypeLocalizedName(_activity, strings);
    final owner = AuthScope.maybeOf(context)?.userId;
    final showHeartRate = !(_activity.hasRouteToggle && _routeRecordingEnabled);
    final deviceController = DeviceScope.maybeOf(context);
    final device = deviceController?.device;
    final battery = device?.connectedBatteryPercent;
    final deviceLabel = device == null && deviceController?.loading == true
        ? strings.loading
        : device?.connected != true
        ? strings.activityBandDisconnected
        : '${strings.wristband} ${battery == null ? strings.settingsBandConnected : '$battery%'}${deviceController!.isDemo ? ' · ${strings.preparationDemoLabel}' : ''}';
    final hero = Column(
      children: [
        Expanded(
          child: showHeartRate
              ? ActivityPreparationHeartRate(
                  key: ValueKey((
                    owner,
                    device?.serialNumber,
                    _previewRevision,
                  )),
                  deviceSerial:
                      owner != null &&
                          device != null &&
                          device.connected &&
                          deviceController?.isDemo == false
                      ? device.serialNumber.trim()
                      : null,
                )
              : const SizedBox(),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (battery != null)
                BandBatteryIcon(level: battery)
              else
                const Icon(
                  Icons.watch_outlined,
                  color: AppColors.textMuted,
                  size: 19,
                ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  deviceLabel,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
    // The GPS and indoor layouts have different parents. Keep the goal and
    // weather state across layout changes, but never across accounts.
    if (_controlsOwner != owner) {
      _controlsOwner = owner;
      _controlsKey = GlobalKey();
    }
    final controls = ActivityPreparationControls(
      key: _controlsKey,
      revision: _previewRevision,
      owner: owner,
      activity: _activity,
      onStart: _startActivity,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF21303B),
                    Color(0xFF151E24),
                    Color(0xFF0F1519),
                  ],
                  stops: [0, .40, 1],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: showHeartRate
                  ? const SizedBox.expand(key: ValueKey('heart-background'))
                  : ActivityRouteMap(
                      key: const ValueKey('route-background'),
                      location: _location,
                    ),
            ),
          ),
          SafeArea(
            // 面板材质铺到底边，底部手势区由面板内部留出。
            bottom: false,
            child: Column(
              children: [
                // 导航栏独立于刷新区域，拖动时保持固定。
                _PreparationHeader(
                  activityName: activityName,
                  activity: _activity,
                  onClose: () => Navigator.of(context).pop(),
                  onChangeActivity: _changeActivity,
                ),
                Expanded(
                  child: ElasticRefreshContainer(
                    childIsScrollable: true,
                    onRefresh: () async {
                      if (deviceController == null || deviceController.isDemo) {
                        throw StateError('No real device refresh source');
                      }
                      await deviceController.refresh(throwOnFailure: true);
                      // 仅恢复本地空状态并不代表已读取设备数据。
                      if (deviceController.device?.transportId == null) {
                        throw StateError('No paired device to refresh');
                      }
                      if (mounted) {
                        setState(() => _previewRevision++);
                      }
                    },
                    child: Column(
                      children: [
                        if (_workout != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 8,
                            ),
                            child: Column(
                              children: [
                                Text(
                                  _workout!.name,
                                  style: AppTypography.title,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  strings.strengthExerciseCount(
                                    _workout!.exercises.length,
                                    _workout!.setCount,
                                  ),
                                  style: AppTypography.caption,
                                ),
                                Text(
                                  strings.workoutPlanPreview,
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (_activity.hasRouteToggle)
                          _RouteRecordingToggle(
                            location: _location,
                            enabled: _routeRecordingEnabled,
                            onChanged: _setRouteEnabled,
                          ),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              // 地图区域不截获指针，拖动、缩放由地图处理；面板独立响应手势。
                              if (!showHeartRate) {
                                return Column(
                                  children: [
                                    Expanded(child: IgnorePointer(child: hero)),
                                    ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxHeight: constraints.maxHeight * .75,
                                      ),
                                      child: SingleChildScrollView(
                                        physics:
                                            const AlwaysScrollableScrollPhysics(),
                                        child: controls,
                                      ),
                                    ),
                                  ],
                                );
                              }
                              // 空间不足时整页可滚动；常规高度时面板固定贴底。
                              if (constraints.maxHeight <
                                  520 *
                                      MediaQuery.textScalerOf(
                                        context,
                                      ).scale(1)) {
                                return SingleChildScrollView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  child: Column(
                                    children: [
                                      SizedBox(
                                        height: showHeartRate ? 300 : 200,
                                        child: hero,
                                      ),
                                      controls,
                                    ],
                                  ),
                                );
                              }

                              return SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: SizedBox(
                                  height: constraints.maxHeight,
                                  child: Column(
                                    children: [
                                      Expanded(child: hero),
                                      controls,
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PreparationHeader extends StatelessWidget {
  const _PreparationHeader({
    required this.activityName,
    required this.activity,
    required this.onClose,
    required this.onChangeActivity,
  });

  final String activityName;
  final ActivityType activity;
  final VoidCallback onClose;
  final VoidCallback onChangeActivity;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 62,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 56),
          child: Center(
            child: TextButton(
              onPressed: onChangeActivity,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                overlayColor: Colors.transparent,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ActivityTypeIcon(
                    type: activity,
                    fallback: Icons.fitness_center,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      activityName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(
                        fontSize: 17,
                        fontFamily: 'Urbanist',
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 8,
          child: IconButton(
            tooltip: context.l10n.preparationClose,
            onPressed: onClose,
            icon: const Icon(Icons.close, color: AppColors.textPrimary),
          ),
        ),
      ],
    ),
  );
}

class _RouteRecordingToggle extends StatelessWidget {
  const _RouteRecordingToggle({
    required this.location,
    required this.enabled,
    required this.onChanged,
  });

  final ActivityLocationController location;

  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.xxs,
      AppSpacing.lg,
      AppSpacing.xs,
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.routeRecording,
                style: AppTypography.body.copyWith(
                  fontFamily: 'Urbanist',
                  color: AppColors.textSecondary,
                ),
              ),
              if (enabled)
                ListenableBuilder(
                  listenable: location,
                  builder: (context, _) {
                    final s = context.l10n;
                    final label = activityGpsLabel(s, location.status);
                    final canRetry =
                        location.status != ActivityGpsStatus.ready &&
                        location.status != ActivityGpsStatus.locating;
                    final english = s.localeName.startsWith('en');
                    final accuracy = location.reportedAccuracy;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          onTap: canRetry ? location.enable : null,
                          child: Text(
                            canRetry ? '$label · ${s.activityRetryGps}' : label,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                        if (accuracy != null &&
                            accuracy.isFinite &&
                            accuracy >= 0)
                          Text(
                            english
                                ? 'Location accuracy: about ${accuracy.ceil()} m'
                                : 'Precisão da localização: cerca de ${accuracy.ceil()} m',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        if (location.canAcceptApproximateLocation)
                          TextButton(
                            onPressed: location.acceptApproximateLocation,
                            child: Text(
                              english
                                  ? 'Use approximate location (route and distance may be inaccurate)'
                                  : 'Usar localização aproximada (percurso e distância podem ser imprecisos)',
                            ),
                          ),
                        if (location.approximateLocationAccepted)
                          Text(
                            english
                                ? 'Approximate location enabled for this activity'
                                : 'Localização aproximada ativada para esta atividade',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
        ActivityPreparationSwitch(
          key: const ValueKey('route-recording-switch'),
          value: enabled,
          onChanged: onChanged,
        ),
      ],
    ),
  );
}
