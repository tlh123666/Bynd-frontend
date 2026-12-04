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
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => reset();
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
  });
  final RootExitController controller;
  final Widget child;
  @override
  State<RootExitGuard> createState() => _RootExitGuardState();
}

class _RootExitGuardState extends State<RootExitGuard>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) widget.controller.reset();
  }

  @override
  Widget build(BuildContext context) {
    final blocked =
        context
            .dependOnInheritedWidgetOfExactType<RootExitBlocker>()
            ?.blocked ??
        false;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || blocked || ModalRoute.of(context)?.isCurrent != true) {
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
            final pt = Localizations.localeOf(context).languageCode == 'pt';
            AppNotice.show(
              context,
              kind: AppNoticeKind.info,
              message: pt
                  ? 'Deslize para voltar novamente para sair'
                  : 'Swipe back again to exit',
            );
        }
      },
      child: Listener(
        onPointerDown: (event) {
          final width = MediaQuery.sizeOf(context).width;
          // Ordinary taps/scrolls break the sequence; either screen edge may
          // start the next Android back gesture.
          if (event.localPosition.dx > 28 &&
              event.localPosition.dx < width - 28) {
            widget.controller.reset();
          }
        },
        child: _RootExitScope(
          controller: widget.controller,
          child: widget.child,
        ),
      ),
    );
  }
}

class _RootExitScope extends InheritedWidget {
  const _RootExitScope({required this.controller, required super.child});
  final RootExitController controller;
  @override
  bool updateShouldNotify(_RootExitScope oldWidget) =>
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
        .dependOnInheritedWidgetOfExactType<_RootExitScope>()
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
