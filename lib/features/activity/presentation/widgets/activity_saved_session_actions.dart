part of 'activity_saved_session_sheet.dart';

/// 处理真实本地记录的编辑、删除和模板保存。
mixin _ActivitySavedSessionActions on State<ActivitySavedSessionSheet> {
  late Map<String, dynamic> session = Map.of(widget.session);
  bool _busy = false;
  bool _loadingRoute = false;
  bool _ownerCaptured = false;
  String? _ownerId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_ownerCaptured) {
      _ownerId = AuthScope.maybeOf(context)?.userId;
      _ownerCaptured = true;
    }
  }

  bool get _sameOwner => AuthScope.maybeOf(context)?.userId == _ownerId;

  void _notice(String message) {
    // 总结页位于浮层中，根 Scaffold 的 SnackBar 会被遮罩盖住。
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(dialogContext.l10n.close),
          ),
        ],
      ),
    );
  }

  Future<void> _perform(ActivityDetailAction action) async {
    if (_busy || _loadingRoute) return;
    final s = context.l10n;
    final userId = AuthScope.maybeOf(context)?.userId;
    if (!_sameOwner) {
      _notice(s.activitySaveError);
      return;
    }
    if (action == ActivityDetailAction.share) {
      await ActivityShareSheet.show(
        context,
        ActivityShareData.fromSession(context, session),
      );
      return;
    }
    if (action == ActivityDetailAction.edit ||
        action == ActivityDetailAction.editExercises) {
      // 详情页首屏的轨迹是服务端抽稀过的副本。直接拿它进编辑器，保存时就会把
      // 几千个原始点写成几百个——所以编辑前先把全量换回来。换不回来就不进
      // 编辑器：让用户重试一次，好过静默降低数据质量。
      if (session['routeSampled'] == true) {
        final loader = widget.routeLoader;
        if (loader == null) {
          _notice(s.activitySaveError);
          return;
        }
        setState(() => _loadingRoute = true);
        try {
          final parts = await loader();
          if (!mounted || !_sameOwner) return;
          if (parts == null || parts.isEmpty) {
            _notice(s.activitySaveError);
            return;
          }
          setState(() {
            session = {
              ...session,
              'routeSegments': parts,
              'routeSampled': false,
            };
          });
        } catch (_) {
          if (mounted) _notice(s.activitySaveError);
          return;
        } finally {
          if (mounted) setState(() => _loadingRoute = false);
        }
      }
    }
    if (action == ActivityDetailAction.edit) {
      final edited = await ActivityEditSheet.show(
        context,
        session: session,
        onSave: (next) async {
          if (!mounted || !_sameOwner) {
            throw StateError('Activity owner changed');
          }
          await _persist(next, userId);
        },
      );
      if (!mounted || !_sameOwner || edited == null) return;
      setState(() => session = Map<String, dynamic>.from(edited));
      return;
    }
    if (action == ActivityDetailAction.delete) {
      final name = session['activityName'];
      final started = DateTime.tryParse(
        '${session['startedAt'] ?? ''}',
      )?.toLocal();
      final locale = Localizations.localeOf(context).toString();
      final today = DateTime.now();
      final date = started == null
          ? null
          : DateUtils.isSameDay(started, today)
          ? s.diaryUiToday.toLowerCase()
          : DateUtils.isSameDay(
              started,
              DateTime(today.year, today.month, today.day - 1),
            )
          ? s.diaryUiYesterday.toLowerCase()
          : DateFormat.yMMMd(locale).format(started).toLowerCase();
      // 旧记录可能缺少名称或开始时间，不能编造删除对象和日期。
      final message = name is String && name.trim().isNotEmpty && date != null
          ? s.activityDetailDeleteContextMessage(
              name.trim(),
              date,
              DateFormat.Hm(locale).format(started!),
            )
          : s.activityDetailDeleteRealMessage;
      final confirmed = await ActivityCompactConfirmationSheet.show(
        context,
        title: s.activityDetailDeleteRealConfirm,
        message: message,
        confirmLabel: s.activityDetailDeleteShort,
      );
      if (!mounted || !confirmed || _busy) return;
      if (!_sameOwner) {
        _notice(s.activitySaveError);
        return;
      }
      setState(() => _busy = true);
      try {
        final uploads = ActivityWorkoutUploadService();
        if (session['remoteOnly'] == true) {
          await uploads.deleteRemoteSession(userId, session);
        } else {
          await uploads.deleteSession(userId, session);
        }
        // 异步删除期间可能已打开其他叶片，不能误关闭新路由。
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop();
        }
      } catch (_) {
        if (mounted) _notice(s.activitySaveError);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }
    if (action == ActivityDetailAction.editExercises) {
      try {
        if (session['remoteOnly'] != true) {
          final refreshed = await ActivityWorkoutUploadService()
              .refreshSessionDetails(userId, session);
          if (refreshed != null && mounted && _sameOwner) {
            setState(() => session = refreshed);
          }
        }
      } catch (_) {
        if (mounted) _notice(s.activitySaveError);
        return;
      }
      if (!mounted || !_sameOwner) return;
      try {
        await WorkoutBuilderSheet.editActivity(context, session, (next) async {
          if (!mounted || !_sameOwner) {
            throw StateError('Activity owner changed');
          }
          await _persist(next, userId);
          if (mounted && _sameOwner) {
            setState(() => session = Map<String, dynamic>.from(next));
          }
        });
      } catch (_) {
        if (mounted) _notice(s.activitySaveError);
      }
      return;
    }
    if (action == ActivityDetailAction.saveWorkout) {
      setState(() => _busy = true);
      try {
        final raw = session['workout'];
        final rows = raw is Map && raw['exercises'] is List
            ? raw['exercises'] as List
            : const [];
        final catalog = {
          for (final item in await ExerciseCatalogItem.load()) item.id: item,
        };
        final exercises = <WorkoutDraftExercise>[];
        for (final row in rows) {
          if (row is! Map || row['id'] is! String || row['sets'] is! List) {
            throw const FormatException('Invalid exercise');
          }
          final item = catalog[row['id']];
          if (item == null) throw const FormatException('Unknown exercise');
          final sets = <WorkoutDraftSet>[];
          for (final set in row['sets'] as List) {
            if (set is! Map ||
                set['amount'] is! int ||
                (set['amount'] as int) < 1 ||
                set['weight'] is! num ||
                !(set['weight'] as num).isFinite ||
                (set['weight'] as num) < 0) {
              throw const FormatException('Invalid set');
            }
            sets.add(
              WorkoutDraftSet(
                amount: set['amount'] as int,
                weight: (set['weight'] as num).toDouble(),
              ),
            );
          }
          if (sets.isEmpty) throw const FormatException('Empty exercise');
          exercises.add(WorkoutDraftExercise.withSets(item, sets));
        }
        if (exercises.isEmpty) throw const FormatException('Empty workout');
        final name =
            raw is Map &&
                raw['name'] is String &&
                (raw['name'] as String).trim().isNotEmpty
            ? raw['name'] as String
            : s.workoutBuilderNameHint;
        final store = LocalWorkoutStore(userId);
        final existing = await store.load();
        final matching = existing
            .where(
              (plan) =>
                  plan.name.trim().toLowerCase() == name.trim().toLowerCase(),
            )
            .toList();
        if (!mounted) return;
        if (!_sameOwner) {
          _notice(s.activitySaveError);
          return;
        }
        if (matching.length > 1) throw StateError('Ambiguous workout name');
        if (matching.isEmpty) {
          await store.add(LocalWorkoutPlan(name: name, exercises: exercises));
        } else {
          final previous = matching.single;
          final replace = await ActivityCompactConfirmationSheet.choose(
            context,
            title: s.activityDetailWorkoutExists,
            message:
                '${previous.name} · ${s.strengthExerciseCount(previous.exercises.length, previous.setCount)}',
            alternative: s.activityDetailCreateAnother,
            confirmLabel: s.activityDetailReplaceWorkout,
          );
          if (!mounted || replace == null) return;
          if (!_sameOwner) {
            _notice(s.activitySaveError);
            return;
          }
          if (replace) {
            await store.replaceIfUnchanged(
              matching.single,
              LocalWorkoutPlan(
                id: matching.single.id,
                clientRequestId: matching.single.clientRequestId,
                name: matching.single.name,
                exercises: exercises,
                // 覆盖的是哪一类模板，保存时就走哪条路：丢了来源会把服务器
                // 模板当成新模板重新 POST 一份。
                origin: matching.single.origin,
              ),
            );
          } else {
            final names = existing
                .map((plan) => plan.name.trim().toLowerCase())
                .toSet();
            var index = 2;
            var candidate = '$name ($index)';
            while (names.contains(candidate.toLowerCase())) {
              candidate = '$name (${++index})';
            }
            await store.add(
              LocalWorkoutPlan(name: candidate, exercises: exercises),
            );
          }
        }
        if (mounted) {
          // Saving an account-owned template goes through the authenticated API
          // before the local cache is updated. Guests keep a device-only copy.
          _notice(
            userId == null
                ? s.activityDetailWorkoutSaved
                : s.activityDetailWorkoutSynced,
          );
        }
      } catch (_) {
        if (mounted) _notice(s.workoutSaveError);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  Future<void> _persist(Map<String, Object?> next, String? userId) async {
    final uploads = ActivityWorkoutUploadService();
    if (session['remoteOnly'] == true) {
      await uploads.updateRemoteSession(userId, session, next);
    } else {
      await uploads.updateSession(userId, session, next);
    }
  }
}
