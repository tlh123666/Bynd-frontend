import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../components/app_notice.dart';

enum RootBackAttempt { first, duplicate, exit }

/// Only two distinct root back gestures within two seconds may exit.
class RootExitController extends NavigatorObserver {
  DateTime? _armed;
  int _blockers = 0;
  void block() {
    _blockers++;
    reset();
  }

  void unblock() {
    if (_blockers > 0) _blockers--;
    reset();
  }

  RootBackAttempt attempt(DateTime now) {
    if (_blockers > 0) {
      reset();
      return RootBackAttempt.duplicate;
    }
    final previous = _armed;
    if (previous != null) {
      final elapsed = now.difference(previous);
      if (elapsed < const Duration(milliseconds: 350)) {
        return RootBackAttempt.duplicate;
      }
      if (elapsed < const Duration(seconds: 2)) {
        reset();
        return RootBackAttempt.exit;
      }
    }
    _armed = now;
    return RootBackAttempt.first;
  }

  void reset() => _armed = null;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => reset();
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    reset();
    // A departing page is still on screen during its reverse animation.
    // Repeated back events at that point must not arm an exit on the home below.
    if (route is TransitionRoute && route.navigator != null) {
      block();
      route.completed.then(
        (_) => unblock(),
        onError: (Object error, StackTrace stack) => unblock(),
      );
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      reset();
}

class RootExitBlocker extends InheritedWidget {
  const RootExitBlocker({
    super.key,
    required this.blocked,
    required super.child,
  });
  final bool blocked;
  @override
  bool updateShouldNotify(RootExitBlocker oldWidget) =>
      oldWidget.blocked != blocked;
}

class RootExitGuard extends StatefulWidget {
  const RootExitGuard({
    super.key,
    required this.controller,
    required this.child,
    this.enabled = true,
  });
  final bool enabled;
  final RootExitController controller;
  final Widget child;
  @override
  State<RootExitGuard> createState() => _RootExitGuardState();
}

class _RootExitGuardState extends State<RootExitGuard>
    with WidgetsBindingObserver {
  Timer? _tipTimer;
  bool _tipVisible = false;
  void _clearTip() {
    _tipTimer?.cancel();
    _tipTimer = null;
    _tipVisible = false;
    widget.controller.reset();
  }

  void _hideTip() {
    if (!mounted) return;
    if (_tipVisible) {
      setState(_clearTip);
    } else {
      _clearTip();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) != true) _clearTip();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(RootExitGuard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled ||
        oldWidget.controller != widget.controller) {
      oldWidget.controller.reset();
      _clearTip();
    }
  }

  @override
  void dispose() {
    _clearTip();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _hideTip();
  }

  @override
  Widget build(BuildContext context) {
    final blocked =
        context
            .dependOnInheritedWidgetOfExactType<RootExitBlocker>()
            ?.blocked ??
        false;
    final isCurrent = ModalRoute.isCurrentOf(context) == true;
    final pt = Localizations.localeOf(context).languageCode == 'pt';
    final message = pt
        ? 'Deslize para voltar novamente para sair'
        : 'Swipe back again to exit';
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop ||
            !widget.enabled ||
            blocked ||
            ModalRoute.of(context)?.isCurrent != true) {
          widget.controller.reset();
          return;
        }
        switch (widget.controller.attempt(DateTime.now())) {
          case RootBackAttempt.duplicate:
            return;
          case RootBackAttempt.exit:
            SystemNavigator.pop();
            return;
          case RootBackAttempt.first:
            _tipTimer?.cancel();
            setState(() => _tipVisible = true);
            _tipTimer = Timer(const Duration(seconds: 2), _hideTip);
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            onPointerDown: (event) {
              final width = MediaQuery.sizeOf(context).width;
              // Ordinary taps/scrolls break the sequence; either screen edge may
              // start the next Android back gesture.
              if (event.localPosition.dx > 28 &&
                  event.localPosition.dx < width - 28) {
                _hideTip();
              }
            },
            child: RootExitScope(
              controller: widget.controller,
              child: widget.child,
            ),
          ),
          if (_tipVisible && widget.enabled && isCurrent)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: AppNotice(
                        kind: AppNoticeKind.info,
                        message: message,
                        onDismiss: _hideTip,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class RootExitScope extends InheritedWidget {
  const RootExitScope({
    super.key,
    required this.controller,
    required super.child,
  });
  static RootExitController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RootExitScope>()?.controller;
  final RootExitController controller;
  @override
  bool updateShouldNotify(RootExitScope oldWidget) =>
      controller != oldWidget.controller;
}

/// Inline menus don't push routes. Reserve back handling while one is open.
class RootExitLease extends StatefulWidget {
  const RootExitLease({super.key, required this.active, required this.child});
  final bool active;
  final Widget child;
  @override
  State<RootExitLease> createState() => _RootExitLeaseState();
}

class _RootExitLeaseState extends State<RootExitLease> {
  RootExitController? _controller;
  bool _held = false;
  void _update() {
    if (widget.active && !_held) {
      _controller?.block();
      _held = true;
    }
    if (!widget.active && _held) {
      _controller?.unblock();
      _held = false;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = context
        .dependOnInheritedWidgetOfExactType<RootExitScope>()
        ?.controller;
    if (next != _controller) {
      if (_held) _controller?.unblock();
      _held = false;
      _controller = next;
    }
    _update();
  }

  @override
  void didUpdateWidget(RootExitLease oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update();
  }

  @override
  void dispose() {
    if (_held) _controller?.unblock();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
