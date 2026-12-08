import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/auth/auth_session.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../shared/widgets/app_sheet_controls.dart';
import '../data/demo_diary_repository.dart';
import '../data/remote_diary_repository.dart';
import '../domain/diary_models.dart';
import 'diary_capture_sheet.dart';
import 'diary_moment_editor.dart';
import 'diary_page.dart';
import 'diary_widgets.dart';

class DiaryQuickMealSheet extends StatefulWidget {
  const DiaryQuickMealSheet({
    required this.repository,
    this.initialDate,
    super.key,
  });

  final DiaryRepository repository;
  final DateTime? initialDate;

  static Future<DiaryDay?> show(
    BuildContext context, {
    bool? demo,
    DiaryRepository? repository,
    DateTime? initialDate,
  }) async {
    final token = AuthSession.instance.accessToken;
    final repo =
        repository ??
        ((demo ?? AppConfig.current.demoData)
            ? DemoDiaryRepository()
            : RemoteDiaryRepository(
                ApiClient.configured(),
                session: AuthSession.instance,
              ));
    try {
      return await showAppContentSheet<DiaryDay>(
        context,
        glass: true,
        (_) => DiarySessionGuard(
          token: token,
          child: DiaryQuickMealSheet(
            repository: repo,
            initialDate: initialDate,
          ),
        ),
      );
    } finally {
      if (repository == null) repo.dispose();
    }
  }

  @override
  State<DiaryQuickMealSheet> createState() => _DiaryQuickMealSheetState();
}

class _DiaryQuickMealSheetState extends State<DiaryQuickMealSheet> {
  final _text = TextEditingController();
  final _token = AuthSession.instance.accessToken;
  final _today = DateUtils.dateOnly(DateTime.now());
  late DateTime _date = DateUtils.dateOnly(widget.initialDate ?? _today);
  TimeOfDay _time = TimeOfDay.now();
  late final _catalog = widget.repository.catalog();
  final _selected = <String, DiaryMoment>{};
  final _drafts = <DiaryMoment>[];
  bool _saving = false, _drinks = false;
  (DateTime, String)? _parsedInput;
  List<DiaryMoment> _parsed = const [];

  String _tr(String pt, String en) => diaryText(context, pt, en);
  String get _clock =>
      '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<T?> _open<T>(Widget child) => showAppContentSheet<T>(
    context,
    glass: true,
    (_) => DiarySessionGuard(token: _token, child: child),
  );

  DiaryMoment _timed(DiaryMoment event) => event.copy({
    'occurredAt': DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    ).toIso8601String(),
    'details': {...event.details, 'answer': true},
  });

  Future<void> _edit(DiaryTracker tracker) async {
    final result = await _open<DiaryMoment>(
      DiaryMomentEditor(
        moment: _timed(DiaryMoment.forTracker(tracker, _date)),
        tracker: tracker,
        repository: widget.repository,
        date: _date,
        includeNutrition: _drinks,
      ),
    );
    if (mounted && result != null) {
      setState(() {
        _drafts.add(result);
        _drinks = false;
      });
    }
  }

  Future<void> _voice() async {
    final result = await _open<List<DiaryMoment>>(
      DiaryCaptureSheet(
        repository: widget.repository,
        date: _date,
        startVoice: true,
      ),
    );
    if (mounted && result != null) setState(() => _drafts.addAll(result));
  }

  Future<void> _calories(DiaryTracker meal) async {
    var calories = 300;
    final value = await AppFrostedModalSheet.show<int>(
      context,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, update) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppSheetHeader(title: _tr('Só as calorias', 'Calories only')),
            Slider(
              value: calories.toDouble(),
              min: 10,
              max: 1500,
              divisions: 149,
              label: '$calories kcal',
              onChanged: (next) => update(() => calories = next.round()),
            ),
            Text('$calories kcal', style: AppTypography.body),
            AppSheetSaveButton(
              label: sheet.l10n.registrationSave,
              onPressed: () => Navigator.pop(sheet, calories),
            ),
          ],
        ),
      ),
    );
    if (mounted && value != null) {
      final moment = DiaryMoment.forTracker(meal, _date);
      setState(
        () => _drafts.add(
          moment.copy({
            'details': {...moment.details, 'calories': value},
          }),
        ),
      );
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final sourceText = _text.text.trim();
    setState(() => _saving = true);
    try {
      final additions = [..._selected.values, ..._drafts];
      if (sourceText.isNotEmpty) {
        final input = (_date, sourceText);
        if (input != _parsedInput) {
          _parsed = await widget.repository.parse(
            sourceText,
            _date,
            Localizations.localeOf(context).toLanguageTag(),
          );
          _parsedInput = input;
        }
        additions.addAll(_parsed);
      }
      if (!mounted) return;
      if (additions.isEmpty || AuthSession.instance.accessToken != _token) {
        throw StateError('No records or account changed');
      }
      final base = await widget.repository.load(_date);
      if (!mounted || AuthSession.instance.accessToken != _token) return;
      if (!base.editable) throw StateError('Diary is read-only');
      final newEvents = additions.map(_timed).toList();
      final existingIds = base.events.map((moment) => moment.id).toSet();
      final missing = newEvents.where(
        (moment) => !existingIds.contains(moment.id),
      );
      final saved = missing.isEmpty
          ? base
          : await widget.repository.save(
              base,
              [...base.events, ...missing],
              base.note,
              diaryId(),
            );
      if (mounted) Navigator.pop(context, saved);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppNotice.showGlassToast(
        context,
        context.l10n.diaryUiCouldNotSaveYourDraftIsStillHere,
      );
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _catalog,
    builder: (context, snapshot) {
      final catalog = snapshot.data ?? const <DiaryTracker>[];
      DiaryTracker? lookup(String key) =>
          catalog.where((t) => t.key == key).firstOrNull;
      final drinks = catalog.where(
        (t) => t.group == 'Bebidas' && t.key == diaryCanonicalKey(t.key),
      );
      final meal =
          catalog
              .where((t) => t.meal && t.key.contains('lanche'))
              .firstOrNull ??
          lookup('almoco');
      final suggestions = [
        if (lookup('agua') case final water?)
          (
            water,
            'Água',
            'Water',
            'Copo de 250 ml',
            '250 ml glass',
            Icons.water_drop_outlined,
          ),
        if ((lookup('cafe') ?? lookup('c_cafe')) case final coffee?)
          (
            coffee,
            'Café com leite',
            'Coffee with milk',
            'Uma porção',
            'One serving',
            Icons.coffee_outlined,
          ),
        if (meal != null)
          (
            meal,
            'Lanche',
            'Snack',
            'Selecionar refeição',
            'Select meal',
            Icons.restaurant_outlined,
          ),
      ];
      return PopScope(
        canPop: !_saving,
        child: Column(
          children: [
            AppSheetHeader(
              title: _drinks
                  ? _tr('Outra bebida', 'Another drink')
                  : _tr('Adicionar', 'Add'),
              leadingIcon: _drinks ? Icons.chevron_left : Icons.close,
              canClose: !_saving,
              onClose: _drinks ? () => setState(() => _drinks = false) : null,
            ),
            Expanded(
              child: AbsorbPointer(
                absorbing: _saving,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
                  children: [
                    if (snapshot.hasError)
                      Text(context.l10n.activitySaveError)
                    else if (!snapshot.hasData)
                      const Center(child: AppLoadingIndicator())
                    else if (_drinks)
                      for (final drink in drinks)
                        AppHealthRow(
                          label: drink.label,
                          icon: Icons.water_drop_outlined,
                          onTap: () => _edit(drink),
                        )
                    else ...[
                      TextField(
                        controller: _text,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: _tr(
                            'O que você comeu ou bebeu?',
                            'What did you eat or drink?',
                          ),
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: _tr('Falar', 'Speak'),
                                icon: const Icon(Icons.mic_none),
                                onPressed: _voice,
                              ),
                              IconButton(
                                tooltip: _tr('Foto do prato', 'Meal photo'),
                                icon: const Icon(Icons.camera_alt_outlined),
                                onPressed: meal == null
                                    ? null
                                    : () => _edit(meal),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _heading(_tr('Para agora', 'For now')),
                          Text(_clock, style: AppTypography.caption),
                        ],
                      ),
                      for (final (tracker, pt, en, subPt, subEn, icon)
                          in suggestions)
                        AppHealthRow(
                          label: _tr(pt, en),
                          subtitle: _tr(subPt, subEn),
                          icon: icon,
                          value: _selected.containsKey(tracker.key)
                              ? '✓'
                              : null,
                          onTap: tracker.meal
                              ? () => _edit(tracker)
                              : () => setState(() {
                                  if (_selected.remove(tracker.key) == null) {
                                    final moment = DiaryMoment.forTracker(
                                      tracker,
                                      _date,
                                    );
                                    _selected[tracker.key] =
                                        tracker.key == 'agua'
                                        ? moment.copy({'numericValue': 250})
                                        : moment;
                                  }
                                }),
                        ),
                      for (final draft in _drafts)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(draft.label),
                          trailing: IconButton(
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).deleteButtonTooltip,
                            onPressed: () =>
                                setState(() => _drafts.remove(draft)),
                            icon: const Icon(Icons.close),
                          ),
                        ),
                      const SizedBox(height: 18),
                      _heading(_tr('Quando', 'When')),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (var i = 0; i < 3; i++)
                            ChoiceChip(
                              label: Text(
                                i == 0
                                    ? context.l10n.today
                                    : i == 1
                                    ? context.l10n.yesterday
                                    : DateFormat.MMMEd(
                                        Localizations.localeOf(
                                          context,
                                        ).toString(),
                                      ).format(
                                        DateUtils.addDaysToDate(_today, -i),
                                      ),
                              ),
                              selected:
                                  _date == DateUtils.addDaysToDate(_today, -i),
                              onSelected: (_) => setState(
                                () =>
                                    _date = DateUtils.addDaysToDate(_today, -i),
                              ),
                            ),
                        ],
                      ),
                      AppHealthRow(
                        label: _tr('Horário', 'Time'),
                        value: _clock,
                        onTap: () async {
                          final result = await showTimePicker(
                            context: context,
                            initialTime: _time,
                          );
                          if (mounted && result != null) {
                            setState(() => _time = result);
                          }
                        },
                      ),
                      const SizedBox(height: 18),
                      _heading(_tr('Outras formas', 'Other ways')),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          AppGlassPill(
                            label: _tr('Outra bebida', 'Another drink'),
                            height: 36,
                            onPressed: () => setState(() => _drinks = true),
                          ),
                          AppGlassPill(
                            label: _tr('Código', 'Barcode'),
                            height: 36,
                            onPressed: () => AppNotice.showGlassToast(
                              context,
                              _tr(
                                'Código de barras chega na próxima parte',
                                'Barcodes are coming in the next update',
                              ),
                            ),
                          ),
                          if (meal != null)
                            AppGlassPill(
                              label: _tr('Só calorias', 'Calories only'),
                              height: 36,
                              onPressed: () => _calories(meal),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (!_drinks)
              AppSheetSaveButton(
                label: context.l10n.registrationSave,
                loading: _saving,
                onPressed:
                    _text.text.trim().isEmpty &&
                        _selected.isEmpty &&
                        _drafts.isEmpty
                    ? null
                    : _save,
              ),
          ],
        ),
      );
    },
  );

  Widget _heading(String label) =>
      Text(label.toUpperCase(), style: AppTypography.kicker);
}
