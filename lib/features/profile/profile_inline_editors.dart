import 'package:flutter/material.dart';
import '../../design_system/design_system.dart';
import 'profile_reference_icon.dart';

Future<void> showProfileNameSheet(
  BuildContext context, {
  required String title,
  required String initial,
  required String caption,
  required Future<void> Function(String) onSave,
}) => AppFrostedModalSheet.show<void>(
  context,
  waitForExit: true,
  constrainContentHeight: true,
  builder: (_) => SingleChildScrollView(
    child: _NameSheet(
      title: title,
      initial: initial,
      caption: caption,
      onSave: onSave,
    ),
  ),
);

class _NameSheet extends StatefulWidget {
  const _NameSheet({
    required this.title,
    required this.initial,
    required this.caption,
    required this.onSave,
  });
  final String title, initial, caption;
  final Future<void> Function(String) onSave;
  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late final _text = TextEditingController(text: widget.initial);
  bool _saving = false;
  String? _error;
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final value = _text.text.trim();
    if (value.isEmpty) {
      setState(() => _error = widget.title);
      return;
    }
    if (value == widget.initial.trim()) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(value);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SheetTitle(
          title: widget.title,
          onSave: _saving ? null : _save,
          saving: _saving,
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key('profile-name-input'),
          controller: _text,
          autofocus: true,
          readOnly: _saving,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
          style: const TextStyle(
            fontFamily: AppFontFamilies.urbanist,
            fontSize: 17,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            counterText: '',
            filled: true,
            fillColor: const Color(0x14FFFFFF),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            widget.caption,
            style: const TextStyle(
              fontFamily: AppFontFamilies.urbanist,
              fontSize: 13,
              height: 1.45,
              color: AppColors.textHalf,
            ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: AppNotice(kind: AppNoticeKind.error, message: _error!),
          ),
      ],
    ),
  );
}

class ProfileChoice {
  const ProfileChoice(this.value, this.label, {this.caption, this.group});
  final String value, label;
  final String? caption, group;
}

Future<void> showProfileChoiceSheet(
  BuildContext context, {
  required String title,
  required String? selected,
  required List<ProfileChoice> choices,
  required Future<void> Function(String) onSave,
}) => AppFrostedModalSheet.show<void>(
  context,
  waitForExit: true,
  constrainContentHeight: true,
  showHandle: false,
  topInset: MediaQuery.paddingOf(context).top + 64,
  surfaceTint: const Color(0xF211151B),
  builder: (_) => _ChoicesSheet(
    title: title,
    selected: selected,
    choices: choices,
    onSave: onSave,
  ),
);

class _ChoicesSheet extends StatefulWidget {
  const _ChoicesSheet({
    required this.title,
    required this.selected,
    required this.choices,
    required this.onSave,
  });
  final String title;
  final String? selected;
  final List<ProfileChoice> choices;
  final Future<void> Function(String) onSave;
  @override
  State<_ChoicesSheet> createState() => _ChoicesSheetState();
}

class _ChoicesSheetState extends State<_ChoicesSheet> {
  bool _saving = false;
  String? _error;
  Future<void> _choose(String value) async {
    if (_saving) return;
    if (value == widget.selected) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(value);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = <List<ProfileChoice>>[];
    for (final choice in widget.choices) {
      if (groups.isEmpty || groups.last.first.group != choice.group) {
        groups.add(<ProfileChoice>[]);
      }
      groups.last.add(choice);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 8),
        Container(
          width: 38,
          height: 5,
          decoration: BoxDecoration(
            color: const Color(0xFF606367),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: _SheetTitle(title: widget.title, saving: _saving),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var g = 0; g < groups.length; g++) ...[
                  if (groups[g].first.group != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, g == 0 ? 8 : 18, 16, 8),
                      child: Text(
                        groups[g].first.group!,
                        style: const TextStyle(
                          fontFamily: AppFontFamilies.urbanist,
                          color: AppColors.textHalf,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  Material(
                    key: ValueKey('profile-choice-group-$g'),
                    color: const Color(0xED252A30),
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < groups[g].length; i++) ...[
                          if (i > 0)
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16),
                              child: Divider(
                                height: 1,
                                thickness: .5,
                                color: Color(0x24FFFFFF),
                              ),
                            ),
                          InkWell(
                            key: ValueKey(
                              'profile-choice-${groups[g][i].value}',
                            ),
                            onTap: _saving
                                ? null
                                : () => _choose(groups[g][i].value),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 52),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            groups[g][i].label,
                                            style: const TextStyle(
                                              fontFamily:
                                                  AppFontFamilies.urbanist,
                                              fontSize: 15,
                                              height: 1.3,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          if (groups[g][i].caption != null)
                                            Text(
                                              groups[g][i].caption!,
                                              style: const TextStyle(
                                                fontFamily:
                                                    AppFontFamilies.urbanist,
                                                fontSize: 13,
                                                color: AppColors.textHalf,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    SizedBox(
                                      width: 18,
                                      child:
                                          groups[g][i].value == widget.selected
                                          ? const ProfileReferenceGlyph('check')
                                          : null,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: AppNotice(
                      kind: AppNoticeKind.error,
                      message: _error!,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle({required this.title, this.onSave, this.saving = false});
  final String title;
  final VoidCallback? onSave;
  final bool saving;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: Row(
      children: [
        SizedBox(
          width: 44,
          child: IconButton(
            onPressed: saving ? null : () => Navigator.pop(context),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            icon: const ProfileReferenceGlyph('close'),
          ),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppFontFamilies.urbanist,
              fontSize: 17,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        SizedBox(
          width: 44,
          child: saving
              ? const Center(
                  child: AppLoadingIndicator(size: 18, showLabel: false),
                )
              : onSave == null
              ? null
              : IconButton(
                  key: const Key('profile-inline-save'),
                  onPressed: onSave,
                  icon: const ProfileReferenceGlyph('check'),
                ),
        ),
      ],
    ),
  );
}
