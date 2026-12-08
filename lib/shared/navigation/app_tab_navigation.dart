import 'package:flutter/widgets.dart';

import '../../features/atlas/presentation/pages/atlas_chat_page.dart';

/// Shares the selected bottom tab across the authenticated route stack.
class AppTabNavigation extends InheritedNotifier<ValueNotifier<int>> {
  const AppTabNavigation({
    required ValueNotifier<int> selection,
    required super.child,
    super.key,
  }) : super(notifier: selection);

  static ValueNotifier<int>? selectionOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppTabNavigation>()?.notifier;

  static void open(
    BuildContext context,
    int index, {
    required String origin,
    String? pageKey,
  }) {
    if (index == 1) {
      if (context.getInheritedWidgetOfExactType<AtlasOverlayScope>() != null) {
        AtlasOverlayScope.show(context, origin: origin, pageKey: pageKey);
      }
      return;
    }

    final navigator = Navigator.of(context);
    final selection = context
        .getInheritedWidgetOfExactType<AppTabNavigation>()
        ?.notifier;
    if (selection == null) {
      if (index == 0) navigator.maybePop();
      return;
    }
    navigator.popUntil((route) => route.isFirst);
    selection.value = index;
  }
}
