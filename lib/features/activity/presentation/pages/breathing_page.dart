import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../core/auth/auth_scope.dart';
import '../../../../core/utils/local_timezone.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../../shared/widgets/app_sheet_controls.dart';
import '../../data/local_activity_session_store.dart';
import '../../domain/models/activity_type.dart';
import '../../data/activity_workout_upload_service.dart';
import '../../application/activity_weather_controller.dart';
import '../widgets/activity_weather_badge.dart';
import '../widgets/activity_saved_session_sheet.dart';

const _hills = 'assets/images/resp-colinas.webp';
const _mountain = 'assets/images/resp-montanha.webp';
const _cardTint = Color(0x0BFFFFFF);

String _tr(BuildContext context, String pt, String en) =>
    Localizations.localeOf(context).languageCode == 'en' ? en : pt;

enum _BreathPhase {
  inhale('Inspire', 'Inhale', 0, 1),
  firstInhale('Inspire', 'Inhale', 0, .72),
  more('Mais um pouco', 'A little more', .72, 1),
  hold('Segure', 'Hold', 1, 1),
  empty('Segure', 'Hold', 0, 0),
  exhale('Expire', 'Exhale', 1, 0);

  const _BreathPhase(this.pt, this.en, this.from, this.to);

  final String pt, en;
  final double from, to;
}

enum _BreathingMode {
  balance(
    'Equilíbrio do dia',
    'Daily balance',
    '5-5',
    Icons.waves_rounded,
    30,
    [(_BreathPhase.inhale, 5), (_BreathPhase.exhale, 5)],
  ),
  anxiety(
    'Ansiedade agora',
    'Anxious right now',
    'suspiro duplo',
    Icons.water_drop_outlined,
    13,
    [
      (_BreathPhase.firstInhale, 2),
      (_BreathPhase.more, 1),
      (_BreathPhase.exhale, 6),
    ],
  ),
  focus(
    'Nervoso ou sem foco',
    'Nervous or unfocused',
    '4-4-4-4',
    Icons.crop_square_rounded,
    11,
    [
      (_BreathPhase.inhale, 4),
      (_BreathPhase.hold, 4),
      (_BreathPhase.exhale, 4),
      (_BreathPhase.empty, 4),
    ],
  ),
  sleep(
    'Desligar a cabeça',
    'Switch off your mind',
    '4-7-8',
    Icons.dark_mode_outlined,
    4,
    [
      (_BreathPhase.inhale, 4),
      (_BreathPhase.hold, 7),
      (_BreathPhase.exhale, 8),
    ],
  ),
  workout(
    'Acalmar depois do treino',
    'Cool down after training',
    '4-6',
    Icons.bolt_outlined,
    18,
    [(_BreathPhase.inhale, 4), (_BreathPhase.exhale, 6)],
  );

  const _BreathingMode(
    this.pt,
    this.en,
    this.rhythm,
    this.icon,
    this.cycles,
    this.phases,
  );

  final String pt, en, rhythm;
  final IconData icon;
  final int cycles;
  final List<(_BreathPhase, int)> phases;

  int get cycleSeconds => phases.fold(0, (sum, phase) => sum + phase.$2);
  int get totalSeconds => cycleSeconds * cycles;
  String title(BuildContext context) => _tr(context, pt, en);
}

class BreathingPage extends StatefulWidget {
  const BreathingPage({super.key, this.clock = DateTime.now, this.activity});

  final DateTime Function() clock;

  /// 触发本次呼吸训练的活动目录项。
  ///
  /// 保存记录时必须落这个活动的稳定 ID：运营新增的呼吸类活动各自是独立类型，
  /// 一律写死 `respiracao` 会让它们的记录永远归错类别。
  final ActivityType? activity;

  static Future<void> show(
    BuildContext context, {
    DateTime Function()? clock,
    ActivityType? activity,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) =>
          BreathingPage(clock: clock ?? DateTime.now, activity: activity),
    ),
  );

  @override
  State<BreathingPage> createState() => _BreathingPageState();
}

class _BreathingPageState extends State<BreathingPage> {
  final _weather = ActivityWeatherController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _weather.loadIfAuthorized(
          Localizations.localeOf(context).toLanguageTag(),
        );
      }
    });
  }

  @override
  void dispose() {
    _weather.dispose();
    super.dispose();
  }

  Future<void> _start(BuildContext context, _BreathingMode mode) async {
    final ownerUserId = AuthScope.maybeOf(context)?.userId;
    final session = await Navigator.of(context).push<Map<String, Object?>>(
      MaterialPageRoute(
        builder: (_) => _BreathingSession(
          mode,
          ownerUserId: ownerUserId,
          clock: widget.clock,
          activityId: widget.activity?.id ?? 'respiracao',
        ),
      ),
    );
    if (!context.mounted || session == null) return;
    if (AuthScope.maybeOf(context)?.userId == ownerUserId) {
      await ActivitySavedSessionSheet.show(context, session);
    }
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeCanvas,
    body: Stack(
      children: [
        Positioned(
          top: -65,
          left: 0,
          right: 0,
          child: ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.black, Colors.black, Colors.transparent],
              stops: [0, .68, 1],
            ).createShader(bounds),
            blendMode: BlendMode.dstIn,
            child: Image.asset(_hills, fit: BoxFit.fitWidth),
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              AppSheetHeader(title: _tr(context, 'Respirar', 'Breathe')),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, limits) => SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(12, 16, 12, 28),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: math.max(0, limits.maxHeight - 44),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 110),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              _tr(
                                context,
                                'Como você está agora?',
                                'How are you feeling now?',
                              ),
                              style: AppTypography.title.copyWith(
                                fontSize: 26,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          ActivityWeatherBadge(controller: _weather),
                          _card(context, _BreathingMode.balance),
                          for (final (first, second) in [
                            (_BreathingMode.anxiety, _BreathingMode.focus),
                            (_BreathingMode.sleep, _BreathingMode.workout),
                          ]) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(child: _card(context, first)),
                                const SizedBox(width: 6),
                                Expanded(child: _card(context, second)),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _card(BuildContext context, _BreathingMode mode) {
    final name = mode == _BreathingMode.workout
        ? _tr(context, 'Pós-treino', 'Post-workout')
        : mode.title(context);
    final rhythm = mode == _BreathingMode.anxiety
        ? _tr(context, 'suspiro duplo', 'double sigh')
        : mode.rhythm;
    return AppFrostedSurface(
      fit: StackFit.loose,
      borderRadius: BorderRadius.circular(18),
      blurSigma: 14,
      saturation: 1.5,
      tintColor: _cardTint,
      borderColor: Colors.transparent,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _start(context, mode),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 112),
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(mode.icon, size: 18, color: AppColors.textSecondary),
                const SizedBox(height: 12),
                Text(
                  name,
                  style: AppTypography.detailBody.copyWith(fontSize: 15),
                ),
                Text(
                  '$rhythm · ${(mode.totalSeconds / 60).round()} min',
                  style: AppTypography.caption.copyWith(
                    fontSize: 13,
                    color: AppColors.textHalf,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BreathingSession extends StatefulWidget {
  const _BreathingSession(
    this.mode, {
    required this.ownerUserId,
    required this.clock,
    required this.activityId,
  });
  final _BreathingMode mode;
  final String? ownerUserId;
  final DateTime Function() clock;
  final String activityId;

  @override
  State<_BreathingSession> createState() => _BreathingSessionState();
}

class _BreathingSessionState extends State<_BreathingSession>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _timer = AnimationController(
    vsync: this,
    duration: Duration(seconds: widget.mode.totalSeconds),
    animationBehavior: AnimationBehavior.preserve,
  );
  late final _startedAt = _timestamp();
  DateTime? _activeSegmentStartedAt;
  String _activeSegmentStartReason = 'start';
  final _timingSegments =
      <
        ({DateTime start, DateTime end, String startReason, String endReason})
      >[];
  bool _wasInterrupted = false;
  bool _foreground = true;
  bool _paused = false;
  bool _finishing = false;
  _BreathPhase? _lastPhase;

  double get _seconds => _timer.value * widget.mode.totalSeconds;

  (_BreathPhase phase, int remaining, double shape) get _state {
    var inCycle =
        math.min(_seconds, widget.mode.totalSeconds - .001) %
        widget.mode.cycleSeconds;
    for (final (phase, length) in widget.mode.phases) {
      if (inCycle < length) {
        final blend = .5 - math.cos(math.pi * inCycle / length) / 2;
        return (
          phase,
          math.max(1, (length - inCycle).ceil()),
          phase.from + (phase.to - phase.from) * blend,
        );
      }
      inCycle -= length;
    }
    return (_BreathPhase.exhale, 1, 0);
  }

  @override
  void initState() {
    super.initState();
    _activeSegmentStartedAt = _startedAt;
    WidgetsBinding.instance.addObserver(this);
    _timer.addListener(() {
      final phase = _state.$1;
      if (_lastPhase != null && _lastPhase != phase) {
        HapticFeedback.selectionClick();
      }
      _lastPhase = phase;
    });
    _timer.addStatusListener((status) {
      if (status == AnimationStatus.completed) _finish();
    });
    _timer.forward();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground && _timer.isAnimating) {
      _pause(reason: 'interruption');
      _wasInterrupted = true;
    }
  }

  void _pause({String reason = 'pause'}) {
    _timer.stop();
    _closeTimingSegment(_timestamp(), reason);
    if (mounted) setState(() => _paused = true);
  }

  void _resume() {
    setState(() => _paused = false);
    _activeSegmentStartedAt = _timestamp();
    _activeSegmentStartReason = _wasInterrupted
        ? 'recovery_resume'
        : 'manual_resume';
    _wasInterrupted = false;
    _timer.forward();
  }

  DateTime _timestamp() => DateTime.fromMillisecondsSinceEpoch(
    widget.clock().millisecondsSinceEpoch,
    isUtc: true,
  );

  bool _closeTimingSegment(DateTime endedAt, String reason) {
    final startedAt = _activeSegmentStartedAt;
    _activeSegmentStartedAt = null;
    if (startedAt == null || !endedAt.isAfter(startedAt)) return false;
    _timingSegments.add((
      start: startedAt,
      end: endedAt,
      startReason: _activeSegmentStartReason,
      endReason: reason,
    ));
    return true;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer.dispose();
    super.dispose();
  }

  String _clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  Future<void> _finish() async {
    if (_finishing) return;
    final paused = _paused;
    final guidedElapsed = (_seconds * 1000).round();
    final complete = _timer.isCompleted;
    final endedAt = _timestamp();
    final closedActiveSegment = _closeTimingSegment(endedAt, 'pause');
    _timer.stop();
    setState(() => _finishing = true);
    final ownerUserId = widget.ownerUserId;
    final store = LocalActivitySessionStore(ownerUserId);
    final elapsed = _timingSegments.fold<int>(
      0,
      (total, segment) =>
          total + segment.end.difference(segment.start).inMilliseconds,
    );
    final session = <String, Object?>{
      'activityId': widget.activityId,
      'activityName': widget.mode.title(context),
      'startedAt': _startedAt.toIso8601String(),
      'endedAt': endedAt.toIso8601String(),
      'durationMilliseconds': elapsed,
      'timezone': localIanaTimezone(_startedAt.toLocal()),
      'segments': [
        for (final (index, segment) in _timingSegments.indexed)
          {
            'index': index,
            'startAt': segment.start.toIso8601String(),
            'endAt': segment.end.toIso8601String(),
            'startReason': segment.startReason,
            'endReason':
                closedActiveSegment && index == _timingSegments.length - 1
                ? 'finish'
                : segment.endReason,
          },
      ],
    };
    Map<String, dynamic>? savedSession;
    final result = await AppFrostedModalSheet.show<bool>(
      context,
      barrierDismissible: !complete,
      enableDrag: !complete,
      builder: (sheet) {
        var saving = false;
        var failed = false;
        return StatefulBuilder(
          builder: (sheet, update) => PopScope(
            canPop: !saving && !complete,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppSheetHeader(
                    title: complete
                        ? _tr(
                            sheet,
                            'Respiração concluída',
                            'Breathing complete',
                          )
                        : _tr(sheet, 'Encerrar a sessão?', 'End the session?'),
                    canClose: !saving && !complete,
                  ),
                  AppHealthPanel(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            _stat(
                              _tr(sheet, 'Tempo', 'Time'),
                              _clock(elapsed ~/ 1000),
                            ),
                            _stat(
                              _tr(sheet, 'Ciclos', 'Cycles'),
                              '${guidedElapsed ~/ (widget.mode.cycleSeconds * 1000)}',
                            ),
                            _stat(
                              _tr(sheet, 'Ritmo', 'Rhythm'),
                              widget.mode.phases.map((p) => p.$2).join('-'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        AppHealthRow(
                          label: widget.mode.title(sheet),
                          value:
                              '${sheet.l10n.today}, ${DateFormat.Hm().format(_startedAt.toLocal())}',
                        ),
                      ],
                    ),
                  ),
                  if (failed)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _tr(
                          sheet,
                          'Não foi possível salvar.',
                          'Could not save.',
                        ),
                        style: AppTypography.caption.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      AppButton(
                        label: _tr(sheet, 'Descartar', 'Discard'),
                        variant: AppButtonVariant.secondary,
                        onPressed: saving
                            ? null
                            : () => Navigator.pop(sheet, false),
                      ),
                      AppButton(
                        label: sheet.l10n.registrationSave,
                        loading: saving,
                        onPressed: saving || elapsed < 1000
                            ? null
                            : () async {
                                update(() {
                                  saving = true;
                                  failed = false;
                                });
                                try {
                                  savedSession = await store.save(session);
                                  if (mounted &&
                                      ownerUserId != null &&
                                      AuthScope.maybeOf(context)?.userId ==
                                          ownerUserId) {
                                    unawaited(
                                      ActivityWorkoutUploadService()
                                          .syncOne(ownerUserId, savedSession!)
                                          .catchError((Object _) {
                                            // The saved session can retry later.
                                          }),
                                    );
                                  }
                                  if (sheet.mounted) Navigator.pop(sheet, true);
                                } catch (_) {
                                  if (sheet.mounted) {
                                    update(() {
                                      saving = false;
                                      failed = true;
                                    });
                                  }
                                }
                              },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (!mounted) return;
    if (result != null) {
      Navigator.of(context).pop(result ? savedSession : null);
    } else {
      setState(() => _finishing = false);
      if (!paused && !complete) {
        if (_foreground) {
          _resume();
        } else {
          setState(() {
            _paused = true;
            _wasInterrupted = true;
          });
        }
      }
    }
  }

  Widget _stat(String title, String value) => Expanded(
    child: Column(
      children: [
        Text(title, style: AppTypography.caption),
        Text(
          value,
          style: AppTypography.title.copyWith(
            fontSize: 21,
            fontWeight: FontWeight.w300,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _finish();
    },
    child: Scaffold(
      backgroundColor: AppColors.homeCanvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            widget.mode == _BreathingMode.sleep ? _mountain : _hills,
            fit: BoxFit.cover,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  Color(0x520C0F14),
                  Color(0x330C0F14),
                  Colors.transparent,
                ],
                stops: [0, .48, 1],
              ),
            ),
          ),
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _timer,
              builder: (context, _) {
                final (phase, remaining, shape) = _state;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(painter: _BreathParticles(shape, _seconds)),
                    Align(
                      alignment: const Alignment(0, .038),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$remaining',
                            style: AppTypography.title.copyWith(
                              fontSize: 48,
                              fontWeight: FontWeight.w300,
                              height: 1,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _tr(context, phase.pt, phase.en),
                            style: AppTypography.detailBody.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          SafeArea(
            minimum: const EdgeInsets.only(bottom: 16),
            child: Column(
              children: [
                AppSheetHeader(
                  title: widget.mode.title(context),
                  onClose: _finish,
                ),
                AnimatedBuilder(
                  animation: _timer,
                  builder: (context, _) {
                    final time = _clock(
                      (widget.mode.totalSeconds - _seconds).ceil(),
                    );
                    return Text(
                      _tr(context, '$time restantes', '$time remaining'),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    );
                  },
                ),
                const Spacer(),
                if (!_finishing)
                  SizedBox(
                    width: 272,
                    child: Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: _tr(context, 'Encerrar', 'End'),
                            variant: AppButtonVariant.secondary,
                            onPressed: _finish,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AppGlassPill(
                            label: _paused
                                ? _tr(context, 'Continuar', 'Resume')
                                : _tr(context, 'Pausar', 'Pause'),
                            onPressed: () {
                              if (_paused) {
                                _resume();
                              } else {
                                _pause();
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _BreathParticles extends CustomPainter {
  _BreathParticles(this.shape, this.time);
  final double shape, time;

  static final _points = _makePoints();

  static List<(double, double, double, double, double, double)> _makePoints() {
    final random = math.Random(11);
    return List.generate(
      900,
      (index) => (
        index * math.pi * 2 / 900,
        110 + 16 * random.nextDouble(),
        140 + 150 * random.nextDouble(),
        (random.nextDouble() - .5) * 1.1,
        .45 + 1.5 * math.pow(random.nextDouble(), 2.4).toDouble(),
        random.nextDouble() * math.pi * 2,
      ),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 390;
    final center = Offset(size.width / 2, size.height * .519);
    final paths = List.generate(10, (_) => Path());
    for (final (angle, ring, drift, spread, dot, pulse) in _points) {
      final a = angle + time * .035;
      final x =
          math.cos(a) * ring * shape +
          (math.cos(angle + spread) * drift +
                  math.sin(time * .35 + pulse) * 12) *
              (1 - shape);
      final y =
          math.sin(a) * ring * shape +
          (math.sin(angle + spread) * drift +
                  math.cos(time * .28 + pulse) * 12) *
              (1 - shape);
      final distance = math.sqrt(x * x + y * y);
      final opacity =
          (.3 + .62 * shape) *
          (.55 + .35 * math.sin(time + pulse)) *
          ((distance - 44) / 40).clamp(0, 1);
      if (opacity < .05) continue;
      paths[(opacity * 10).floor().clamp(0, 9)].addOval(
        Rect.fromCircle(
          center: center + Offset(x, y) * scale,
          radius: dot * scale,
        ),
      );
    }
    for (var i = 0; i < paths.length; i++) {
      canvas.drawPath(
        paths[i],
        Paint()..color = Colors.white.withValues(alpha: (i + .5) / 10),
      );
    }
  }

  @override
  bool shouldRepaint(_BreathParticles oldDelegate) =>
      oldDelegate.shape != shape || oldDelegate.time != time;
}
