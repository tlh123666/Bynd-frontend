import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/localization/app_locale_controller.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/utils/local_timezone.dart';
import '../../design_system/design_system.dart';
import '../diary/presentation/diary_page.dart';
import 'profile_edit_widgets.dart';
import 'cycle_calendar_page.dart';

class WomenHealthPage extends StatefulWidget {
  const WomenHealthPage({
    super.key,
    required this.onSettings,
    this.openSettingsInitially = false,
    this.api,
  });
  final ApiClient? api;
  final Future<bool> Function() onSettings;
  final bool openSettingsInitially;
  @override
  State<WomenHealthPage> createState() => _WomenHealthPageState();
}

class _WomenHealthPageState extends State<WomenHealthPage> {
  late final _api = widget.api ?? ApiClient.configured();
  Map<String, dynamic> _overview = {};
  String? _lastLoadedDate;
  List<Map<String, dynamic>> _symptoms = [];
  Map<String, dynamic> _settings = {},
      _trends = {},
      _insight = {},
      _summary = {},
      _direction = {};
  List<Map<String, dynamic>> _history = [];
  final Map<String, Map<String, dynamic>> _summaryCache = {};
  int? _selectedTemperatureIndex;
  bool _loading = true, _expanded = false, _all = false;
  bool _settingsOpen = false, _calendarOpen = false;
  int _dayOffset = 0, _generation = 0;
  String? _error;

  DateTime get _date =>
      DateUtils.dateOnly(DateTime.now()).subtract(Duration(days: _dayOffset));
  String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _load();
    if (widget.openSettingsInitially) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openSettings();
      });
    }
  }

  Future<void> _openSettings() async {
    if (_settingsOpen || !mounted) return;
    _settingsOpen = true;
    var changed = false;
    try {
      changed = await widget.onSettings();
    } finally {
      _settingsOpen = false;
    }
    if (mounted && changed) await _load();
  }

  @override
  void dispose() {
    _generation++;
    if (widget.api == null) _api.close();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final generation = ++_generation;
    final date = _date;
    setState(() {
      _loading = true;
      _error = null;
      if (_lastLoadedDate != _key(date)) {
        _summary = {};
        _history = [];
        _symptoms = [];
        _overview = {};
        _direction = {};
        _trends = {};
      }
    });
    try {
      final result = await _api.request(
        'GET',
        ApiEndpoints.cycleOverview,
        queryParameters: {
          'statDate': _key(date),
          'timezone': localIanaTimezone(),
          'days': '14',
        },
      );
      if (!mounted || generation != _generation) return;
      Map<String, dynamic> object(Object? value) =>
          value is Map ? Map<String, dynamic>.from(value) : {};
      final history = (result['history'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      setState(() {
        _lastLoadedDate = _key(date);
        _overview = result;
        _settings = object(result['settings']);
        _trends = object(result['trends']);
        _insight = object(result['temperatureInsight']);
        _summary = object(result['reading']);
        _history = history;
        _symptoms = (result['symptoms'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        for (final entry
            in (result['diaryObservations'] as List? ?? []).whereType<Map>()) {
          final label = entry['label']?.toString() ?? '';
          if (label.isNotEmpty) _symptoms.add({'symptom': label});
        }
        _selectedTemperatureIndex = null;
        _loading = false;
      });
      try {
        final direction = await _api.request(
          'GET',
          '/api/v1/me/health-data/today-direction',
          queryParameters: {
            'statDate': _key(date),
            'timezone': localIanaTimezone(),
            'locale': AppLocaleController.instance.value.toLanguageTag(),
          },
        );
        if (mounted && generation == _generation) {
          setState(() => _direction = direction);
        }
      } catch (_) {
        if (mounted && generation == _generation) {
          setState(() => _direction = {});
        }
      }
    } on ApiException catch (error) {
      if (!mounted || generation != _generation) return;
      if (error.statusCode == 404) {
        _overview = {};
        await _loadLegacy();
        return;
      }
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _error = error.toString();
        });
      }
    }
  }

  Future<void> _loadLegacy() async {
    final generation = ++_generation;
    final date = _date;
    setState(() {
      _loading = true;
      _error = null;
    });
    String? partialError;
    Future<Map<String, dynamic>> get(
      String path, {
      Map<String, String>? query,
    }) async {
      try {
        return await _api.request('GET', path, queryParameters: query);
      } on ApiException catch (e) {
        // No daily record is a valid empty state, as on the home screen.
        if (e.statusCode != 404) partialError ??= e.toString();
        return {};
      } catch (e) {
        partialError ??= e.toString();
        return {};
      }
    }

    final responses = await Future.wait([
      get(ApiEndpoints.femaleHealthSettings),
      get(ApiEndpoints.cycleTrends),
      get(ApiEndpoints.cycleTemperatureInsights),
      get(
        '/api/v1/me/health-data/daily-summary',
        query: {'statDate': _key(date)},
      ),
      get(
        '/api/v1/me/health-data/today-direction',
        query: {
          'statDate': _key(date),
          'timezone': localIanaTimezone(),
          'locale': AppLocaleController.instance.value.toLanguageTag(),
        },
      ),
    ]);
    _summaryCache[_key(date)] = responses[3];
    final history = <Map<String, dynamic>>[];
    if (!mounted || generation != _generation) return;
    setState(() {
      _settings = responses[0];
      _trends = responses[1];
      _insight = responses[2];
      _summary = responses[3];
      _direction = responses[4];
      _error = partialError;
    });
    // Bound history requests and keep absent measurements as gaps.
    for (var start = 0; start < 14; start += 4) {
      final batch = await Future.wait([
        for (var i = start; i < math.min(start + 4, 14); i++)
          _summaryCache.containsKey(_key(date.subtract(Duration(days: 13 - i))))
              ? Future.value(
                  _summaryCache[_key(date.subtract(Duration(days: 13 - i)))]!,
                )
              : get(
                  '/api/v1/me/health-data/daily-summary',
                  query: {
                    'statDate': _key(date.subtract(Duration(days: 13 - i))),
                  },
                ),
      ]);
      history.addAll(batch);
      for (var i = 0; i < batch.length; i++) {
        _summaryCache[_key(date.subtract(Duration(days: 13 - start - i)))] =
            batch[i];
      }
      if (!mounted || generation != _generation) return;
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _settings = responses[0];
      _trends = responses[1];
      _insight = responses[2];
      _summary = responses[3];
      _direction = responses[4];
      _history = history;
      _selectedTemperatureIndex = null;
      _error = partialError;
      _loading = false;
    });
  }

  bool get _cyclePaused =>
      ['pregnant', 'menopause'].contains(_settings['reproductiveStage']);
  bool get _showFertile =>
      !_cyclePaused &&
      _settings['fertilePredictionEnabled'] != false &&
      [
        'none',
        'copper_iud',
        'barrier',
        'prefer_not_to_say',
      ].contains(_settings['contraceptiveMethod'] ?? 'none');

  int? get _cycleDay {
    if (_overview.containsKey('cycleDay')) {
      return (_overview['cycleDay'] as num?)?.toInt();
    }
    if (_cyclePaused) return null;
    if (_settings['trackingEnabled'] != true) return null;
    final last = DateTime.tryParse(
      _settings['lastPeriodStartedOn']?.toString() ?? '',
    );
    if (last == null || last.isAfter(_date)) return null;
    // Show elapsed recorded days without inventing a new period start.
    return _date.difference(DateUtils.dateOnly(last)).inDays + 1;
  }

  String _shortDate(String iso) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}';
  }

  String _number(Object? n, [int decimals = 0]) =>
      n is num ? n.toStringAsFixed(decimals).replaceAll('.', ',') : '—';
  String _temp(Object? n) =>
      n is num ? '${n > 0 ? '+' : ''}${_number(n, 1)}' : '—';
  TextStyle _style(
    double size, {
    Color color = AppColors.textPrimary,
    double height = 1.3,
  }) => TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: size,
    fontWeight: FontWeight.w400,
    color: color,
    height: height,
  );
  Future<void> _diary() async {
    var changed = false;
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => DiaryPage(
          date: _date,
          openRecord: true,
          onChanged: () => changed = true,
        ),
      ),
    );
    if (mounted && changed) {
      _summaryCache.clear();
      await _load();
    }
  }

  String get _phaseLabel => switch (_overview['phase']) {
    'menstrual_recorded' || 'menstruation_reported' => 'MENSTRUAÇÃO REGISTRADA',
    _ => _cycleDay == null ? 'SEM REGISTRO' : 'DIA DO CICLO',
  };

  Future<void> _pickDate() async {
    if (_calendarOpen) return;
    _calendarOpen = true;
    try {
      final picked = await showCycleCalendar(
        context: context,
        selectedDate: _date,
        api: _api,
        recordedStart: DateTime.tryParse(
          _settings['lastPeriodStartedOn']?.toString() ?? '',
        ),
      );
      if (picked == null || !mounted) return;
      if (picked.destination != null) {
        Navigator.pop(context, picked.destination);
        return;
      }
      if (picked.openDiary) {
        await _diary();
        return;
      }
      final selected = picked.date;
      if (selected == null || DateUtils.isSameDay(selected, _date)) return;
      final now = DateTime.now();
      setState(
        () => _dayOffset = DateTime.utc(now.year, now.month, now.day)
            .difference(
              DateTime.utc(selected.year, selected.month, selected.day),
            )
            .inDays,
      );
      await _load();
    } finally {
      _calendarOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final temperature = _summary['skinTemperatureDeviationCelsius'];
    final cycleLength =
        _trends['averageCycleDays'] ?? _settings['typicalCycleDays'];
    final insight = _insight['available'] == true
        ? _insight['message']?.toString()
        : null;
    return Scaffold(
      backgroundColor: profileBg,
      extendBody: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1D2D38), Color(0xFF141C21), profileBg],
            stops: [0, .38, 1],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const SizedBox(height: 12),
              AppPageHeader(
                title: Text('Saúde da mulher', style: _style(17)),
                leading: IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.chevron_left),
                ),
                trailing: IconButton(
                  onPressed: _openSettings,
                  icon: const Icon(Icons.settings_outlined, size: 23),
                ),
              ),
              Row(
                children: [
                  const SizedBox(width: 25),
                  TextButton(
                    onPressed: () {
                      setState(() => _dayOffset = 1);
                      _load();
                    },
                    child: Text(
                      'Ontem',
                      style: _style(
                        15,
                        color: _dayOffset == 1 ? Colors.white : profileMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  TextButton(
                    onPressed: _pickDate,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              _dayOffset <= 1
                                  ? 'Hoje'
                                  : '${_date.day}/${_date.month}/${_date.year}',
                              style: _style(
                                15,
                                color: _dayOffset == 0
                                    ? Colors.white
                                    : profileMuted,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.calendar_today_outlined, size: 12),
                          ],
                        ),
                        Container(
                          width: 110,
                          height: 1,
                          margin: const EdgeInsets.only(top: 5),
                          color: _dayOffset == 0
                              ? Colors.white
                              : Colors.transparent,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_loading && _summary.isEmpty && _settings.isEmpty)
                const AppLoadingIndicator(size: 24, showLabel: false),
              Expanded(
                child: ElasticRefreshContainer(
                  childIsScrollable: true,
                  onRefresh: () async {
                    _summaryCache.clear();
                    await _load();
                    if (_error != null) throw StateError(_error!);
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 120),
                    children: [
                      if (_error != null)
                        TextButton(
                          onPressed: _load,
                          child: Text(
                            'Alguns dados não foram carregados. Tentar novamente',
                            style: _style(13, color: profileMuted),
                          ),
                        ),
                      if (_cyclePaused) ...[
                        const SizedBox(height: 24),
                        Text(
                          _settings['reproductiveStage'] == 'pregnant'
                              ? 'Estou gr\u00e1vida'
                              : 'Menopausa',
                          style: _style(26),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'O acompanhamento e as previs\u00f5es do ciclo est\u00e3o pausados.',
                          style: _style(15, color: profileMuted),
                        ),
                        const SizedBox(height: 34),
                      ] else ...[
                        const SizedBox(
                          height: 220,
                          child: CustomPaint(painter: _CycleFlowerPainter()),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _cycleDay?.toString() ?? '—',
                              style: _style(44),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 8,
                                bottom: 9,
                              ),
                              child: Text(
                                'de ${_number(cycleLength)}',
                                style: _style(15, color: profileMuted),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Text(
                                _phaseLabel,
                                style: _style(
                                  12,
                                  color: const Color(0xFFAD91FF),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 34),
                        Text(
                          insight?.isNotEmpty == true
                              ? 'Acompanhe os sinais do seu corpo.'
                              : 'Seu ciclo, no seu ritmo.',
                          style: _style(26, height: 1.15),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          insight?.isNotEmpty == true
                              ? insight!
                              : 'Registre o início da menstruação no Diário para acompanhar o ciclo. As leituras aparecem conforme seus dados são coletados.',
                          maxLines: _expanded ? null : 3,
                          overflow: _expanded
                              ? TextOverflow.visible
                              : TextOverflow.fade,
                          style: _style(
                            15,
                            color: const Color(0xB8F4F5F7),
                            height: 1.55,
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () =>
                                setState(() => _expanded = !_expanded),
                            child: Text(
                              _expanded
                                  ? 'Mostrar menos  ⌃'
                                  : 'Mostrar mais  ⌄',
                              style: _style(15),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        _card([
                          _row(
                            'Marcar no Diário',
                            'Menstruação, sintomas, humor e libido',
                            '',
                            icon: Icons.description_outlined,
                            onTap: _diary,
                          ),
                        ]),
                        const SizedBox(height: 38),
                        Text('Principais métricas', style: _style(20)),
                        const SizedBox(height: 8),
                        Text(
                          'Baseado nos seus ${_trends['recordedCycles'] ?? 0} ciclos registrados.',
                          style: _style(13, color: profileMuted, height: 1.5),
                        ),
                        const SizedBox(height: 20),
                        _row(
                          'Duração do ciclo',
                          'Média dos ciclos registrados',
                          '${_number(cycleLength)} dias',
                        ),
                        _row(
                          'Regularidade',
                          _trends['cycleVariationDays'] is num
                              ? 'Variação observada: ${_number(_trends['cycleVariationDays'])} dias'
                              : 'Requer histórico suficiente de ciclos',
                          _trends['minCycleDays'] is num
                              ? '${_number(_trends['minCycleDays'])}–${_number(_trends['maxCycleDays'])} dias'
                              : '—',
                        ),
                        if (_showFertile)
                          _row('Próxima janela fértil', () {
                            final window = _overview['fertileWindow'];
                            if (_overview['fertilePredictionAvailable'] !=
                                    true ||
                                window is! Map) {
                              return 'Previsão ainda indisponível';
                            }
                            final start = window['startDate']?.toString();
                            final end = window['endDate']?.toString();
                            if (start == null || end == null) {
                              return 'Previsão ainda indisponível';
                            }
                            if (start == end) return _shortDate(start);
                            return '${_shortDate(start)} – ${_shortDate(end)}';
                          }(), 'estimativa'),
                        _row(
                          'Sintomas registrados',
                          'Registros deste dia no acompanhamento',
                          _symptoms.isEmpty
                              ? '—'
                              : _symptoms
                                    .map((e) => e['symptom']?.toString() ?? '')
                                    .where((e) => e.isNotEmpty)
                                    .join(', '),
                        ),
                        if (_all) ...[
                          _row(
                            'Duração da menstruação',
                            'Média dos registros',
                            '${_number(_trends['averagePeriodDays'])} dias',
                          ),
                          _row(
                            'Ciclos registrados',
                            '',
                            '${_trends['recordedCycles'] ?? 0}',
                          ),
                          _row(
                            'Dia do ciclo',
                            'Desde o último início registrado',
                            _cycleDay?.toString() ?? '—',
                          ),
                        ],
                        TextButton(
                          onPressed: () => setState(() => _all = !_all),
                          child: Text(
                            _all ? 'Mostrar menos  ⌃' : 'Ver todas as 7  ⌄',
                            style: _style(15, color: profileMuted),
                          ),
                        ),
                        const SizedBox(height: 40),
                        Text('◉  Direção do dia', style: _style(20)),
                        const SizedBox(height: 10),
                        _row(
                          _direction['recommendation']?.toString().isNotEmpty ==
                                  true
                              ? _direction['recommendation'].toString()
                              : 'Sua direção aparece com mais dados.',
                          '',
                          '',
                          icon: Icons.bolt_outlined,
                        ),
                        const SizedBox(height: 40),
                        Text(
                          'TEMPERATURA DA PELE',
                          style: _style(11, color: profileMuted),
                        ),
                        const SizedBox(height: 20),
                        Text.rich(
                          TextSpan(
                            text: _temp(temperature),
                            style: _style(30),
                            children: [
                              TextSpan(
                                text: ' °C em relação à sua base',
                                style: _style(13, color: profileMuted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 34),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${_date.subtract(const Duration(days: 13)).day}/${_date.subtract(const Duration(days: 13)).month}',
                              style: _style(11, color: profileMuted),
                            ),
                            Text(
                              '${_date.day}/${_date.month}',
                              style: _style(11, color: profileMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_selectedTemperatureIndex != null &&
                            _selectedTemperatureIndex! < _history.length)
                          Text(
                            '${_key(_date.subtract(Duration(days: 13 - _selectedTemperatureIndex!)))} · ${_temp(_history[_selectedTemperatureIndex!]['skinTemperatureDeviationCelsius'])} °C',
                            style: _style(13, color: profileMuted),
                          ),
                        LayoutBuilder(
                          builder: (context, constraints) => GestureDetector(
                            onTapDown: (details) => setState(
                              () => _selectedTemperatureIndex =
                                  (details.localPosition.dx /
                                          (constraints.maxWidth - 30) *
                                          _history.length)
                                      .floor()
                                      .clamp(
                                        0,
                                        math.max(0, _history.length - 1),
                                      ),
                            ),
                            child: SizedBox(
                              height: 260,
                              child: CustomPaint(
                                painter: _TemperaturePainter(
                                  _history
                                      .map(
                                        (e) =>
                                            (e['skinTemperatureDeviationCelsius']
                                                    as num?)
                                                ?.toDouble(),
                                      )
                                      .toList(),
                                  selectedIndex: _selectedTemperatureIndex,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          '▮ temperatura registrada',
                          style: _style(11, color: profileMuted, height: 1.8),
                        ),
                        const SizedBox(height: 56),
                      ],
                      Text('Sinais desta leitura', style: _style(20)),
                      const SizedBox(height: 14),
                      _card([
                        _row(
                          'Temperatura',
                          '',
                          '${_temp(temperature)} °C',
                          icon: Icons.thermostat_outlined,
                        ),
                        _row(
                          'FC repouso',
                          '',
                          '${_number(_summary['restingHeartRate'])} bpm',
                          icon: Icons.favorite_border,
                        ),
                        _row(
                          'VFC',
                          '',
                          '${_number(_summary['hrvMs'])} ms',
                          icon: Icons.monitor_heart_outlined,
                        ),
                        _row(
                          'Sono',
                          '',
                          _summary['sleepMinutes'] is num
                              ? '${(_summary['sleepMinutes'] as num).toInt() ~/ 60}h${((_summary['sleepMinutes'] as num).toInt() % 60).toString().padLeft(2, '0')}'
                              : '—',
                          icon: Icons.nightlight_outlined,
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        selectedIndex: null,
        onDestinationSelected: (index) => Navigator.pop(context, index),
        onMorePressed: _diary,
      ),
    );
  }

  Widget _card(List<Widget> children) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      gradient: profileCardGradient,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(children: children),
  );

  Widget _row(
    String label,
    String subtitle,
    String value, {
    IconData? icon,
    VoidCallback? onTap,
  }) => InkWell(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 62),
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0x14FFFFFF))),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: profileMuted),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: _style(15)),
                if (subtitle.isNotEmpty)
                  Text(subtitle, style: _style(13, color: profileMuted)),
              ],
            ),
          ),
          if (value.isNotEmpty) ...[
            const SizedBox(width: 12),
            Text(
              value,
              style: _style(
                icon == null ? 24 : 15,
                color: const Color(0xB8F4F5F7),
              ),
            ),
          ],
          if (onTap != null)
            const Icon(Icons.chevron_right, size: 16, color: profileMuted),
        ],
      ),
    ),
  );
}

class _CycleFlowerPainter extends CustomPainter {
  const _CycleFlowerPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    for (var i = 0; i < 7; i++) {
      canvas.save();
      canvas.rotate(i * math.pi * 2 / 7);
      final path = Path()
        ..moveTo(0, -28)
        ..cubicTo(-30, -44, -25, -77, 0, -95)
        ..cubicTo(25, -77, 30, -44, 0, -28);
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0x668E6FEA)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13),
      );
      canvas.drawPath(
        path,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.4, .3),
            colors: [Color(0xFFDFD0FF), Color(0xFFB299F2), Color(0xFF8764DE)],
          ).createShader(const Rect.fromLTWH(-30, -95, 60, 70)),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0x99E6D9FF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CycleFlowerPainter oldDelegate) => false;
}

class _TemperaturePainter extends CustomPainter {
  const _TemperaturePainter(this.values, {this.selectedIndex});
  final List<double?> values;
  final int? selectedIndex;
  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width - 30;
    final y0 = size.height * .6;
    for (final value in [-.4, -.2, 0, .2, .4, .6]) {
      final y = y0 - value * size.height;
      canvas.drawLine(
        Offset(0, y),
        Offset(width, y),
        Paint()..color = const Color(0x20FFFFFF),
      );
      final label = TextPainter(
        text: TextSpan(
          text: '${value > 0 ? '+' : ''}${value.toStringAsFixed(1)}',
          style: const TextStyle(color: profileMuted, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(width + 4, y - 10));
    }
    if (values.every((e) => e == null)) {
      final label = TextPainter(
        text: const TextSpan(
          text: 'Sem medições de temperatura neste período',
          style: TextStyle(color: profileMuted, fontSize: 12),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: width);
      label.paint(canvas, Offset(4, size.height / 2));
      return;
    }
    final step = width / math.max(values.length, 1);
    if (selectedIndex != null) {
      final x = (selectedIndex! + .5) * step;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        Paint()
          ..color = const Color(0x99FFFFFF)
          ..strokeWidth = 1,
      );
    }
    for (var i = 0; i < values.length; i++) {
      final value = values[i];
      if (value == null) continue;
      final y = (y0 - value * size.height).clamp(0.0, size.height);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            i * step + 2,
            math.min(y, y0),
            (i + 1) * step - 2,
            math.max(y, y0) + 1,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFFD6D2DA),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TemperaturePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.selectedIndex != selectedIndex;
}
