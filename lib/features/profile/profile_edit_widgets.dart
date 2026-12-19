import 'dart:async';
import 'profile_reference_icon.dart';
import '../../design_system/components/app_reference_background.dart';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../design_system/design_system.dart';

Future<T?> _showProfileWheel<T>(BuildContext context, WidgetBuilder builder) =>
    showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 340),
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionBuilder: (context, animation, secondaryAnimation, child) =>
          child,
    );

class _WheelSheet extends StatefulWidget {
  const _WheelSheet({
    required this.title,
    required this.onSave,
    required this.children,
  });
  final String title;
  final VoidCallback onSave;
  final List<Widget> children;

  @override
  State<_WheelSheet> createState() => _WheelSheetState();
}

class _WheelSheetState extends State<_WheelSheet> {
  bool _closing = false;
  String get title => widget.title;
  List<Widget> get children => widget.children;
  void _finish(VoidCallback action) {
    if (_closing || ModalRoute.of(context)?.isCurrent != true) return;
    setState(() => _closing = true);
    action();
  }

  void _close() => _finish(() => Navigator.pop(context));
  void _save() => _finish(widget.onSave);

  @override
  Widget build(BuildContext context) {
    final animation = ModalRoute.of(context)!.animation!;
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: FadeTransition(
              opacity: animation,
              child: GestureDetector(
                onTap: _close,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: Container(color: const Color(0x59080A0E)),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: const Cubic(.32, .72, 0, 1),
                    ),
                  ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: Container(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      20,
                      16,
                      24 + MediaQuery.paddingOf(context).bottom,
                    ),
                    decoration: const BoxDecoration(
                      color: Color(0x5714181E),
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                      border: Border(top: BorderSide(color: Color(0x1AFFFFFF))),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          top: -12,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Container(
                              width: 38,
                              height: 5,
                              decoration: BoxDecoration(
                                color: const Color(0x47FFFFFF),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              height: 44,
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 44,
                                    child: IconButton(
                                      tooltip: 'Fechar',
                                      onPressed: _closing ? null : _close,
                                      icon: const ProfileReferenceGlyph(
                                        'close',
                                      ),
                                      padding: EdgeInsets.zero,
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
                                    child: IconButton(
                                      tooltip: 'Pronto',
                                      onPressed: _closing ? null : _save,
                                      icon: const ProfileReferenceGlyph(
                                        'check',
                                      ),
                                      padding: EdgeInsets.zero,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              height: 176,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: const Color(0x12FFFFFF),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  Row(children: children),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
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

class _PickerColumn extends StatefulWidget {
  const _PickerColumn({
    required this.count,
    required this.initial,
    required this.label,
    required this.onChanged,
    this.unit,
    this.flex = 5,
  });
  final int count, initial;
  final String Function(int) label;
  final ValueChanged<int> onChanged;
  final String? unit;
  final int flex;
  @override
  State<_PickerColumn> createState() => _PickerColumnState();
}

class _PickerColumnState extends State<_PickerColumn> {
  late int selected = widget.initial;
  late final controller = FixedExtentScrollController(
    initialItem: widget.initial.clamp(0, widget.count - 1),
  );
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Expanded(
    flex: widget.flex,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          alignment: Alignment.center,
          children: [
            ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.white,
                  Colors.white,
                  Colors.white,
                  Colors.transparent,
                ],
                stops: [0, .3, .5, .7, 1],
              ).createShader(rect),
              child: ListWheelScrollView(
                controller: controller,
                itemExtent: 32,
                diameterRatio: 100,
                squeeze: 1,
                physics: const FixedExtentScrollPhysics(),
                overAndUnderCenterOpacity: 1,
                onSelectedItemChanged: (i) {
                  setState(() => selected = i);
                  widget.onChanged(i);
                },
                children: [
                  for (var i = 0; i < widget.count; i++)
                    Center(
                      child: Text(
                        widget.label(i),
                        style: TextStyle(
                          fontFamily: AppFontFamilies.urbanist,
                          fontSize: 24,
                          fontWeight: FontWeight.w300,
                          height: 1.1,
                          color: i == selected
                              ? AppColors.textPrimary
                              : const Color(0x59F4F5F7),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (widget.unit != null)
              Positioned(
                left: box.maxWidth / 2 + 34,
                top: 64,
                height: 32,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    widget.unit!,
                    style: const TextStyle(
                      fontFamily: AppFontFamilies.urbanist,
                      fontSize: 13,
                      color: Color(0x80F4F5F7),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

Future<int?> showProfileNumberWheel(
  BuildContext context, {
  required String title,
  required int initial,
  required int min,
  required int max,
  required String unit,
  String Function(int)? format,
}) {
  var selected = initial.clamp(min, max);
  return _showProfileWheel<int>(
    context,
    (sheet) => _WheelSheet(
      title: title,
      onSave: () => Navigator.pop(sheet, selected),
      children: [
        _PickerColumn(
          count: max - min + 1,
          initial: selected - min,
          label: (i) =>
              format?.call(i + min) ??
              ((i + min) / 100).toStringAsFixed(2).replaceAll('.', ','),
          onChanged: (i) => selected = i + min,
          unit: unit,
        ),
      ],
    ),
  );
}

Future<double?> showProfileWeightWheel(BuildContext context, double initial) {
  final grams = (initial * 1000).round();
  var kg = (grams ~/ 1000).clamp(1, 999);
  var fraction = ((grams % 1000) ~/ 100) * 100;
  return _showProfileWheel<double>(
    context,
    (sheet) => _WheelSheet(
      title: 'Peso',
      onSave: () => Navigator.pop(sheet, kg + fraction / 1000),
      children: [
        _PickerColumn(
          count: 999,
          initial: kg - 1,
          label: (i) => '${i + 1}',
          onChanged: (i) => kg = i + 1,
          unit: 'kg',
        ),
        _PickerColumn(
          count: 10,
          initial: fraction ~/ 100,
          label: (i) => '${i * 100}',
          onChanged: (i) => fraction = i * 100,
          unit: 'g',
        ),
      ],
    ),
  );
}

Future<DateTime?> showProfileDateWheel(
  BuildContext context,
  DateTime initial, {
  String title = 'Data de nascimento',
}) {
  final now = DateTime.now();
  var day = initial.day,
      month = initial.month,
      year = initial.year.clamp(1900, now.year);
  const months = [
    'jan',
    'fev',
    'mar',
    'abr',
    'mai',
    'jun',
    'jul',
    'ago',
    'set',
    'out',
    'nov',
    'dez',
  ];
  return _showProfileWheel<DateTime>(
    context,
    (sheet) => _WheelSheet(
      title: title,
      onSave: () {
        final selected = DateTime(
          year,
          month,
          day.clamp(1, DateUtils.getDaysInMonth(year, month)),
        );
        Navigator.pop(
          sheet,
          selected.isAfter(now) ? DateUtils.dateOnly(now) : selected,
        );
      },
      children: [
        _PickerColumn(
          count: 31,
          initial: day - 1,
          label: (i) => '${i + 1}',
          onChanged: (i) => day = i + 1,
        ),
        _PickerColumn(
          count: 12,
          flex: 6,
          initial: month - 1,
          label: (i) => months[i],
          onChanged: (i) => month = i + 1,
        ),
        _PickerColumn(
          count: now.year - 1900 + 1,
          initial: year - 1900,
          label: (i) => '${i + 1900}',
          onChanged: (i) => year = i + 1900,
        ),
      ],
    ),
  );
}

const profileBg = Color(0xFF11161A);
const profileCard = Color(0xFF1B2227);
const profileCardGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0x0BFFFFFF), Color(0x04FFFFFF)],
);
const profileMuted = Color(0xFF92979B);

class ProfileEditPage extends StatefulWidget {
  const ProfileEditPage({
    super.key,
    required this.profile,
    required this.onName,
    required this.onCommunityName,
    required this.onPhoto,
  });
  final Map<String, dynamic> profile;
  final Future<void> Function(String) onName;
  final Future<void> Function(String) onCommunityName;
  final Future<String?> Function(XFile) onPhoto;
  @override
  State<ProfileEditPage> createState() => _ProfileEditPageState();
}

/// Owns its input for the entire route lifetime, including dismissal animation.
class ProfileNameEditor extends StatefulWidget {
  const ProfileNameEditor({
    super.key,
    required this.title,
    required this.initial,
    required this.onSave,
  });
  final String title, initial;
  final Future<void> Function(String) onSave;
  @override
  State<ProfileNameEditor> createState() => _ProfileNameEditorState();
}

class _ProfileNameEditorState extends State<ProfileNameEditor> {
  late final _controller = TextEditingController(text: widget.initial);
  final _focus = FocusNode();
  late String _saved = widget.initial.trim();
  Timer? _debounce;
  Future<bool>? _pending;
  bool _saving = false, _leaving = false;
  bool get _canLeave {
    final value = _controller.text.trim();
    return !_saving && !_leaving && (value.isEmpty || value == _saved);
  }

  String? _error;
  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
  }

  void _focusChanged() {
    if (!_focus.hasFocus) {
      final value = _controller.text.trim();
      _controller.text = value.isEmpty ? _saved : value;
      if (!_leaving) unawaited(_persist());
    }
  }

  void _changed(String _) {
    setState(() {}); // Re-evaluate back gestures while edits are pending.
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 650),
      () => unawaited(_persist()),
    );
  }

  Future<bool> _persist() {
    _debounce?.cancel();
    return _pending ??= _flush().whenComplete(() => _pending = null);
  }

  Future<bool> _flush() async {
    while (mounted) {
      final value = _controller.text.trim();
      if (value.isEmpty || value == _saved) return true;
      setState(() {
        _saving = true;
        _error = null;
      });
      try {
        await widget.onSave(value);
        if (!mounted) return false;
        _saved = value;
      } catch (error) {
        if (mounted) setState(() => _error = error.toString());
        return false;
      } finally {
        if (mounted) setState(() => _saving = false);
      }
    }
    return false;
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    _focus.unfocus();
    final saved = await _persist();
    if (!mounted) return;
    setState(() => _leaving = false);
    if (!saved) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _canLeave && ModalRoute.isCurrentOf(context) == true) {
        Navigator.maybePop(context);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _focus.removeListener(_focusChanged);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: _canLeave,
    // Match the guard from this frame even if focus loss finishes a save
    // between the pointer event and the next build.
    onPopInvokedWithResult: _canLeave
        ? null
        : (didPop, _) {
            if (!didPop) unawaited(_leave());
          },
    child: Scaffold(
      backgroundColor: profileBg,
      body: AppReferenceBackground(
        child: SafeArea(
          minimum: const EdgeInsets.only(top: 50),
          child: Column(
            children: [
              const SizedBox(height: 12),
              ProfileReferenceHeader(
                title: widget.title,
                onBack: () => Navigator.maybePop(context),
                saving: _saving,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 60),
                  children: [
                    Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        gradient: profileCardGradient,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: TextField(
                        controller: _controller,
                        focusNode: _focus,
                        maxLength: 40,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        onChanged: _changed,
                        onTapOutside: (_) => _focus.unfocus(),
                        onSubmitted: (_) {
                          _focus.unfocus();
                          unawaited(_persist());
                        },
                        style: const TextStyle(
                          fontFamily: AppFontFamilies.urbanist,
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: widget.title,
                          counterText: '',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 16,
                          ),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Text(
                        widget.title == 'Nome'
                            ? 'O seu nome completo, como aparece no Perfil.'
                            : 'Como os amigos dos seus grupos veem voc\u00ea.',
                        style: const TextStyle(
                          fontFamily: AppFontFamilies.urbanist,
                          fontSize: 13,
                          height: 1.45,
                          color: Color(0x80F4F5F7),
                        ),
                      ),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: GestureDetector(
                          onTap: () => unawaited(_persist()),
                          child: AppNotice(
                            kind: AppNoticeKind.error,
                            message: _error!,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ProfileEditPageState extends State<ProfileEditPage> {
  late String name = widget.profile['fullName'] as String? ?? '';
  late String community = widget.profile['communityName'] as String? ?? '';
  late String? photo = widget.profile['avatarUrl'] as String?;
  bool busy = false;
  Future<void> edit(
    String title,
    String initial,
    Future<void> Function(String) save,
  ) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            ProfileNameEditor(title: title, initial: initial, onSave: save),
      ),
    );
  }

  Future<void> pick() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      final url = await widget.onPhoto(file);
      if (mounted) setState(() => photo = url ?? photo);
    } catch (error) {
      if (mounted) AppNotice.error(context, error.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: profileBg,
    body: AppReferenceBackground(
      child: SafeArea(
        minimum: const EdgeInsets.only(top: 50),
        child: Column(
          children: [
            const SizedBox(height: 12),
            ProfileReferenceHeader(
              title: 'Nome e foto',
              onBack: () => Navigator.maybePop(context),
            ),
            const SizedBox(height: 34),
            GestureDetector(
              onTap: busy ? null : pick,
              child: ProfileReferenceAvatar(
                name: name,
                photo: photo,
                size: 110,
              ),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: busy ? null : pick,
              child: const Text(
                'Trocar foto',
                style: TextStyle(
                  fontFamily: AppFontFamilies.urbanist,
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  height: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 34),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Como voc\u00ea aparece',
                      style: TextStyle(
                        fontFamily: AppFontFamilies.urbanist,
                        color: Color(0x80F4F5F7),
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      gradient: profileCardGradient,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        editRow(
                          'Nome',
                          name,
                          () => edit('Nome', name, (value) async {
                            await widget.onName(value);
                            if (mounted) setState(() => name = value);
                          }),
                        ),
                        const Divider(
                          height: 0,
                          thickness: 1,
                          color: Color(0x14FFFFFF),
                        ),
                        editRow(
                          'Nome na Comunidade',
                          community.isEmpty ? name : community,
                          () => edit('Nome na Comunidade', community, (
                            value,
                          ) async {
                            await widget.onCommunityName(value);
                            if (mounted) setState(() => community = value);
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Os amigos dos seus grupos veem o nome da Comunidade e a foto.',
                      style: TextStyle(
                        fontFamily: AppFontFamilies.urbanist,
                        color: Color(0x80F4F5F7),
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget editRow(String label, String value, VoidCallback tap) => InkWell(
    onTap: busy ? null : tap,
    child: SizedBox(
      height: 52,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: AppFontFamilies.urbanist,
                color: AppColors.textPrimary,
                fontSize: 15,
              ),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * .32,
            ),
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: AppFontFamilies.urbanist,
                color: Color(0x8CF4F5F7),
                fontSize: 15,
                fontWeight: FontWeight.w300,
              ),
            ),
          ),
          const SizedBox(width: 5),
          const ProfileReferenceGlyph('next'),
        ],
      ),
    ),
  );
}
