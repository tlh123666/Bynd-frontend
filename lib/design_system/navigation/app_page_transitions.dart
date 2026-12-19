import 'package:flutter/material.dart';

import '../tokens/app_motion.dart';

/// Only the topmost navigator should handle Android's system back events.
/// A nested route can still be current in its own stack under a root dialog
/// or the live workout overlay.
class AppNavigatorVisibility extends InheritedWidget {
  const AppNavigatorVisibility({
    required this.active,
    required super.child,
    super.key,
  });

  final bool active;

  @override
  bool updateShouldNotify(AppNavigatorVisibility oldWidget) =>
      active != oldWidget.active;
}

class AppAndroidTransitionsBuilder
    extends PredictiveBackPageTransitionsBuilder {
  const AppAndroidTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final host = context
        .dependOnInheritedWidgetOfExactType<AppNavigatorVisibility>();
    return PopScope<T>(
      canPop: host?.active ?? true,
      child: super.buildTransitions(
        route,
        context,
        animation,
        secondaryAnimation,
        child,
      ),
    );
  }
}

/// Keep the original BYND slide transition on desktop and Fuchsia.
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppMotion.page;

  @override
  Duration get reverseTransitionDuration => AppMotion.page;

  @override
  Widget buildTransitions<T>(
    PageRoute<T>? route,
    BuildContext? context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (context != null && !AppMotion.enabled(context)) return child;

    final entering = Tween<Offset>(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: AppMotion.pageCurve));
    final retreating =
        Tween<Offset>(begin: Offset.zero, end: const Offset(-0.3, 0)).animate(
          CurvedAnimation(
            parent: secondaryAnimation,
            curve: AppMotion.pageCurve,
          ),
        );

    return SlideTransition(
      position: retreating,
      child: Stack(
        children: [
          SlideTransition(
            position: entering,
            child: FadeTransition(
              opacity: Tween<double>(begin: 0.75, end: 1).animate(animation),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x47000000),
                      blurRadius: 30,
                      offset: Offset(-10, 0),
                    ),
                  ],
                ),
                child: child,
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: FadeTransition(
                opacity: Tween<double>(
                  begin: 0,
                  end: 0.22,
                ).animate(secondaryAnimation),
                child: const ColoredBox(color: Colors.black),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
