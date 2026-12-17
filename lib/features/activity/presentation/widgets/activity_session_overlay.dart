import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations_context.dart';
import '../../../../design_system/components/app_bottom_action_visibility.dart';
import '../../../../design_system/tokens/app_dimensions.dart';
import '../../application/activity_weather_controller.dart';
import '../../application/activity_location_controller.dart';
import '../../data/training_goal.dart';
import '../../data/local_workout_store.dart';
import '../../domain/models/activity_type.dart';
import '../../data/activity_type_directory_service.dart';
import '../pages/activity_live_session_page.dart';
import '../format_activity_time.dart';
import 'activity_type_icon.dart';

/// 会话在最小化期间保持挂载，避免重建计时器、训练草稿及定位订阅。
class ActivitySessionOverlay {
  ActivitySessionOverlay._();
  static OverlayEntry? _entry;
  static GlobalKey<_SessionOverlayState>? _key;

  static bool get isActive => _entry != null;

  /// Only the session shown in the confirmation may be closed.
  static Future<bool> confirmReplacement(
    BuildContext context,
    String? owner, {
    required Future<bool> Function() canStart,
  }) async {
    final current = _key?.currentState;
    if (current == null ||
        current._open ||
        current.widget.ownerUserId != owner ||
        current._replacing) {
      return false;
    }
    final strings = context.l10n;
    final replace = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: const Color(0xff14191f),
        title: Text(
          strings.activityInProgress,
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          '${current.widget.activityName} · ${formatActivityTime(current._elapsed)}',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(strings.activityResume),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(strings.activityFinishAndStart),
          ),
        ],
      ),
    );
    if (replace == null ||
        !context.mounted ||
        !current.mounted ||
        !identical(_key?.currentState, current) ||
        current._open ||
        current._replacing) {
      return false;
    }
    if (!replace) {
      if (ModalRoute.of(context)?.isCurrent == true &&
          Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      current.restore();
      return false;
    }
    if (!await canStart() ||
        !context.mounted ||
        !current.mounted ||
        !identical(_key?.currentState, current) ||
        current._open ||
        current._replacing) {
      return false;
    }
    current._replacing = true;
    try {
      if (await current._liveKey.currentState?.finishForReplacement() == true) {
        return true;
      }
    } catch (_) {
      // The live page resumes timing if the local save failed.
    } finally {
      current._replacing = false;
    }
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.activitySaveError)));
    }
    return false;
  }

  static void restore() => _key?.currentState?.restore();

  /// Removes the app-level activity overlay when its authenticated host ends.
  /// The checkpoint stays in local storage and can be recovered after sign-in.
  static void dismiss() => _key?.currentState?.dismiss();

  static Future<void> restoreActive(
    BuildContext context,
    Map<String, dynamic> session,
    String? ownerUserId,
  ) async {
    final activity = resolveActivityType('${session['activityId'] ?? ''}');
    if (activity == null) throw const FormatException('Unknown activity');
    final workout = await LocalWorkoutPlan.fromJson(session['workout']);
    if (!context.mounted) return;
    final location = ActivityLocationController(
      policy: ActivityLocationPolicy.forActivityId(activity.id),
    );
    show(
      context,
      location: location,
      recordRoute: session['recordRoute'] == true,
      activityName: session['activityName'] is String
          ? session['activityName'] as String
          : activity.id,
      activity: activity,
      workout: workout,
      ownerUserId: ownerUserId,
      initialSession: session,
      onMinimized: () {},
      onDisposed: location.dispose,
    );
  }

  static void show(
    BuildContext context, {
    required ActivityLocationController location,
    required bool recordRoute,
    required String activityName,
    required ActivityType activity,
    required LocalWorkoutPlan? workout,
    String? ownerUserId,
    int? targetLoad,
    TrainingGoal? plan,
    ActivityWeatherController? weather,
    Map<String, dynamic>? initialSession,
    required VoidCallback onMinimized,
    required VoidCallback onDisposed,
  }) {
    if (isActive) {
      restore();
      return;
    }
    final overlay = Overlay.of(context, rootOverlay: true);
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    final key = GlobalKey<_SessionOverlayState>();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _SessionOverlay(
        key: key,
        location: location,
        recordRoute: recordRoute,
        activityName: activityName,
        activity: activity,
        workout: workout,
        ownerUserId: ownerUserId,
        targetLoad: targetLoad,
        plan: plan,
        weather: weather,
        initialSession: initialSession,
        rootNavigator: rootNavigator,
        raiseEntry: () {
          if (identical(_entry, entry) && overlay.mounted) {
            entry.remove();
            overlay.insert(entry);
          }
        },
        onMinimized: onMinimized,
        onEnd: () {
          if (!identical(_entry, entry)) return;
          AppBottomActionVisibility.replaced.value = false;
          _entry = null;
          _key = null;
          entry.remove();
          entry.dispose();
        },
        onDisposed: () {
          if (identical(_entry, entry)) {
            _entry = null;
            _key = null;
            AppBottomActionVisibility.replaced.value = false;
          }
          onDisposed();
        },
      ),
    );
    _entry = entry;
    _key = key;
    overlay.insert(entry);
  }
}

class _SessionOverlay extends StatefulWidget {
  const _SessionOverlay({
    super.key,
    required this.location,
    required this.recordRoute,
    required this.activityName,
    required this.activity,
    required this.workout,
    required this.ownerUserId,
    required this.initialSession,
    required this.targetLoad,
    required this.plan,
    required this.weather,
    required this.rootNavigator,
    required this.raiseEntry,
    required this.onMinimized,
    required this.onEnd,
    required this.onDisposed,
  });
  final ActivityLocationController location;
  final bool recordRoute;
  final String activityName;
  final ActivityType activity;
  final LocalWorkoutPlan? workout;
  final String? ownerUserId;
  final int? targetLoad;
  final TrainingGoal? plan;
  final ActivityWeatherController? weather;
  final Map<String, dynamic>? initialSession;
  final NavigatorState rootNavigator;
  final VoidCallback raiseEntry;
  final VoidCallback onMinimized, onEnd, onDisposed;
  @override
  State<_SessionOverlay> createState() => _SessionOverlayState();
}

class _SessionOverlayState extends State<_SessionOverlay> {
  final _liveKey = GlobalKey<ActivityLiveSessionPageState>();
  bool _replacing = false;
  final _navigatorKey = GlobalKey<NavigatorState>();
  Route<void>? _backRoute;
  bool _open = true;
  late Duration _elapsed = Duration(
    milliseconds: widget.initialSession?['elapsedMilliseconds'] is int
        ? widget.initialSession!['elapsedMilliseconds'] as int
        : 0,
  );
  late bool _running = widget.initialSession == null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open) _installBackRoute();
    });
  }

  void _installBackRoute() {
    if (_backRoute != null || !widget.rootNavigator.mounted) return;
    // 根导航器负责接收系统返回，具体弹窗或会话退出交给内部导航器。
    final route = PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (_, _, _) => PopScope<void>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop || !mounted || !_open) return;
          final handled = await _navigatorKey.currentState?.maybePop() ?? false;
          if (!handled && mounted && _open) widget.onEnd();
        },
        child: const SizedBox.expand(),
      ),
    );
    _backRoute = route;
    widget.rootNavigator.push(route);
    widget.raiseEntry();
  }

  void _removeBackRoute() {
    final route = _backRoute;
    _backRoute = null;
    if (route != null && route.isActive && widget.rootNavigator.mounted) {
      widget.rootNavigator.removeRoute(route);
    }
  }

  void restore() {
    if (_open || _replacing) return;
    AppBottomActionVisibility.replaced.value = false;
    setState(() => _open = true);
    _installBackRoute();
  }

  void dismiss() {
    widget.onEnd();
  }

  void _minimize() {
    _removeBackRoute();
    AppBottomActionVisibility.replaced.value = true;
    setState(() => _open = false);
    widget.onMinimized();
  }

  @override
  void dispose() {
    _removeBackRoute();
    widget.onDisposed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final time = formatActivityTime(_elapsed, compactMinutes: true);
    return Stack(
      children: [
        Positioned.fill(
          child: Offstage(
            offstage: !_open,
            child: TickerMode(
              enabled: _open,
              // 会话自己的导航器确保结束确认等弹层始终位于会话上方。
              child: Navigator(
                key: _navigatorKey,
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (_) => ActivityLiveSessionPage(
                    key: _liveKey,
                    location: widget.location,
                    recordRoute: widget.recordRoute,
                    activityName: widget.activityName,
                    activity: widget.activity,
                    workout: widget.workout,
                    ownerUserId: widget.ownerUserId,
                    initialSession: widget.initialSession,
                    targetLoad: widget.targetLoad,
                    plan: widget.plan,
                    weather: widget.weather,
                    onMinimize: _minimize,
                    onSessionEnded: widget.onEnd,
                    onSessionChanged: (elapsed, running) {
                      if (mounted &&
                          (elapsed.inSeconds != _elapsed.inSeconds ||
                              running != _running)) {
                        setState(() {
                          _elapsed = elapsed;
                          _running = running;
                        });
                      }
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        if (!_open)
          Positioned(
            // 与公共底栏的最大宽度和 SafeArea 保持同一几何位置。
            right: math.max(
              16.0,
              (MediaQuery.sizeOf(context).width - AppSizes.navMaxWidth) / 2,
            ),
            bottom: math.max(
              MediaQuery.paddingOf(context).bottom,
              AppSizes.navBottomInset,
            ),
            child: Material(
              color: const Color(0xfff1f2f4),
              shape: const CircleBorder(),
              child: InkWell(
                key: const ValueKey('activity-session-bubble'),
                onTap: restore,
                customBorder: const CircleBorder(),
                child: Semantics(
                  button: true,
                  label: '${widget.activityName} · $time',
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ActivityTypeIcon(
                          type: widget.activity,
                          fallback: Icons.fitness_center,
                          size: 16,
                          color: const Color(0xff171b1f),
                        ),
                        Text(
                          time,
                          style: const TextStyle(
                            color: Color(0xff171b1f),
                            fontSize: 10,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
