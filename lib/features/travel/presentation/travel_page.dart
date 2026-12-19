import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/auth/auth_scope.dart';
import '../../../design_system/design_system.dart';
import '../../../shared/widgets/app_sheet_controls.dart';
import '../data/travel_plan.dart';

const _photo = 'assets/images/viagem-asa.webp';
const _popular = ['GRU', 'LIS', 'MIA', 'BSB', 'JFK', 'CDG'];
const _travelTitle = TextStyle(
  fontFamily: AppFontFamilies.urbanist,
  fontSize: 26,
  height: 1.2,
  fontWeight: FontWeight.w300,
  color: AppColors.textPrimary,
);

String _tr(BuildContext context, String pt, String en) =>
    Localizations.localeOf(context).languageCode == 'en' ? en : pt;
String _locale(BuildContext context) =>
    Localizations.localeOf(context).toString();
String _time(DateTime date) => DateFormat.Hm().format(date);
String _offset(Duration value) {
  final minutes = value.inMinutes.abs();
  final sign = value.isNegative
      ? '−'
      : minutes == 0
      ? ''
      : '+';
  final fraction = minutes % 60;
  return '$sign${minutes ~/ 60}h${fraction == 0 ? '' : fraction.toString().padLeft(2, '0')}';
}

class TravelPage extends StatelessWidget {
  const TravelPage({required this.store, this.initial, super.key});
  final TravelPlanStore store;
  final TravelPlan? initial;

  static Future<void> show(BuildContext context) async {
    final store = TravelPlanStore(AuthScope.maybeOf(context)?.userId);
    final plan = await _wizard(context, store);
    if (context.mounted && plan != null) await openPlan(context, store, plan);
  }

  static Future<TravelPlan?> _wizard(
    BuildContext context,
    TravelPlanStore store, [
    TravelPlan? plan,
  ]) => Navigator.of(context).push<TravelPlan>(
    MaterialPageRoute(
      fullscreenDialog: Theme.of(context).platform != TargetPlatform.iOS,
      builder: (_) => TravelPage(store: store, initial: plan),
    ),
  );

  static Future<void> openPlan(
    BuildContext context,
    TravelPlanStore store,
    TravelPlan plan, {
    Widget Function(Widget)? wrapRoute,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) {
        final page = _TripOverview(store, plan);
        return wrapRoute?.call(page) ?? page;
      },
    ),
  );

  @override
  Widget build(BuildContext context) => _TravelBackground(
    child: FutureBuilder<List<TravelAirport>>(
      future: TravelAirport.load(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Column(
            children: [
              AppSheetHeader(title: _tr(context, 'Nova viagem', 'New trip')),
              Expanded(
                child: Center(
                  child: Text(
                    _tr(
                      context,
                      'Não foi possível carregar os aeroportos.',
                      'Could not load airports.',
                    ),
                  ),
                ),
              ),
            ],
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: AppLoadingIndicator());
        }
        return _TripEditor(store, snapshot.data!, initial);
      },
    ),
  );
}

class TravelHomeCard extends StatelessWidget {
  const TravelHomeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = AuthScope.maybeOf(context)?.userId;
    final store = TravelPlanStore(userId);
    return ValueListenableBuilder(
      key: ValueKey(userId),
      valueListenable: TravelPlanStore.revision,
      builder: (context, _, _) => FutureBuilder(
        future: store.load(),
        builder: (context, snapshot) {
          final trip = snapshot.data;
          if (trip == null) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => TravelPage.openPlan(context, store, trip),
                child: _Ticket(trip, compact: true),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TravelBackground extends StatelessWidget {
  const _TravelBackground({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeCanvas,
    body: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(_photo, fit: BoxFit.cover, alignment: Alignment.topCenter),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x440E1014), Color(0xB80E1014), Color(0xFF0E1014)],
              stops: [0, .63, 1],
            ),
          ),
        ),
        SafeArea(child: child),
      ],
    ),
  );
}

class _TripEditor extends StatefulWidget {
  const _TripEditor(this.store, this.airports, this.initial);
  final TravelPlanStore store;
  final List<TravelAirport> airports;
  final TravelPlan? initial;

  @override
  State<_TripEditor> createState() => _TripEditorState();
}

class _TripEditorState extends State<_TripEditor> {
  var _step = 0;
  var _saving = false;
  var _query = '';
  late TravelAirport _from;
  TravelAirport? _to;
  var _oneWay = false;
  late DateTime _departure, _arrival, _returnDeparture, _returnArrival;

  @override
  void initState() {
    super.initState();
    final trip = widget.initial;
    final now = DateTime.now();
    final preferred = [..._popular.map(_airport), ...widget.airports];
    _from =
        trip?.from ??
        preferred.firstWhere(
          (a) => a.at(now).timeZoneOffset == now.timeZoneOffset,
          orElse: () => preferred.first,
        );
    _to = trip?.to;
    _departure =
        trip?.departure ??
        DateTime.utc(now.year, now.month, now.day + 2, 22, 10);
    _arrival =
        trip?.arrival ?? DateTime.utc(now.year, now.month, now.day + 3, 11, 40);
    _returnDeparture =
        trip?.returnDeparture ??
        DateTime.utc(now.year, now.month, now.day + 13, 10, 5);
    _returnArrival =
        trip?.returnArrival ??
        DateTime.utc(now.year, now.month, now.day + 13, 17, 35);
    _oneWay = trip != null && trip.returnDeparture == null;
  }

  TravelAirport _airport(String code) =>
      widget.airports.firstWhere((a) => a.code == code);

  TravelPlan? get _plan => _to == null
      ? null
      : TravelPlan(
          from: _from,
          to: _to!,
          departure: _departure,
          arrival: _arrival,
          returnDeparture: _oneWay ? null : _returnDeparture,
          returnArrival: _oneWay ? null : _returnArrival,
        );

  bool get _valid => switch (_step) {
    0 => true,
    1 => _to != null && _to!.code != _from.code,
    2 => (_plan?.flightTime.inMinutes ?? 0) > 0,
    3 =>
      _oneWay ||
          (_to!.at(_returnDeparture).isAfter(_to!.at(_arrival)) &&
              _from.at(_returnArrival).isAfter(_to!.at(_returnDeparture))),
    _ => true,
  };

  void _back() {
    if (_saving) return;
    if (_step == 0) {
      Navigator.maybePop(context);
    } else {
      setState(() {
        _step--;
        _query = '';
      });
    }
  }

  Future<void> _confirm() async {
    if (_saving) return;
    final plan = _plan!;
    setState(() => _saving = true);
    try {
      await widget.store.save(plan);
      if (mounted) Navigator.pop(context, plan);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _tr(
              context,
              'Não foi possível salvar a viagem.',
              'Could not save the trip.',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      _tr(context, 'De onde você sai?', 'Where are you leaving from?'),
      _tr(context, 'Para onde você vai?', 'Where are you going?'),
      _tr(context, 'Quando é a ida?', 'When do you leave?'),
      _tr(context, 'Quando é a volta?', 'When do you return?'),
    ];
    final subtitles = [
      _tr(
        context,
        'O celular sugeriu pelo horário de agora.',
        'Your phone suggested this based on the current time.',
      ),
      _tr(
        context,
        'Escolha o aeroporto de chegada.',
        'Choose the arrival airport.',
      ),
      _tr(
        context,
        'Saída e chegada no horário de cada aeroporto, como na passagem.',
        'Enter each airport’s local time, as shown on your ticket.',
      ),
      _tr(
        context,
        'Quanto tempo você fica muda o plano.',
        'The length of your stay changes the plan.',
      ),
    ];
    final review = _step == titles.length;
    return PopScope(
      canPop: _step == 0 && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step != 0) _back();
      },
      child: Column(
        children: [
          AppSheetHeader(
            title: _tr(context, 'Nova viagem', 'New trip'),
            leadingIcon: _step == 0 ? Icons.close : Icons.chevron_left,
            canClose: !_saving,
            onClose: _back,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              children: [
                if (review) ...[
                  Text(
                    _tr(context, 'Sua viagem', 'Your trip').toUpperCase(),
                    style: AppTypography.kicker,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _tr(context, 'É isso mesmo?', 'Does this look right?'),
                    style: _travelTitle,
                  ),
                  const SizedBox(height: 18),
                  _Ticket(_plan!),
                  const SizedBox(height: 12),
                  AppGlassPill(
                    label: _tr(context, 'Editar', 'Edit'),
                    onPressed: () => setState(() => _step = 0),
                  ),
                ] else ...[
                  Row(
                    children: [
                      for (var i = 0; i < titles.length; i++) ...[
                        if (i > 0) const SizedBox(width: 4),
                        Expanded(
                          child: AnimatedContainer(
                            height: 3,
                            duration: AppMotion.enabled(context)
                                ? const Duration(milliseconds: 300)
                                : Duration.zero,
                            decoration: BoxDecoration(
                              color: i <= _step
                                  ? AppColors.textPrimary
                                  : AppColors.glassBorderStrong,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _tr(
                      context,
                      'Pergunta ${_step + 1} de 4',
                      'Question ${_step + 1} of 4',
                    ),
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(titles[_step], style: _travelTitle),
                  const SizedBox(height: 6),
                  Text(
                    subtitles[_step],
                    style: AppTypography.detailBody.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_step < 2)
                    _airports()
                  else if (_step == 2)
                    ..._outboundFields()
                  else
                    ..._returnFields(),
                  if (_step > 0 && _plan != null && _valid) ...[
                    const SizedBox(height: 18),
                    _insight(_plan!),
                  ],
                ],
              ],
            ),
          ),
          AppSheetSaveButton(
            label: review
                ? _tr(
                    context,
                    'Sim, é a viagem toda',
                    'Yes, that’s the whole trip',
                  )
                : _tr(context, 'Continuar', 'Continue'),
            loading: _saving,
            onPressed: _valid
                ? review
                      ? _confirm
                      : () {
                          FocusScope.of(context).unfocus();
                          setState(() {
                            _step++;
                            _query = '';
                          });
                        }
                : null,
          ),
        ],
      ),
    );
  }

  Widget _airports() {
    final selectingOrigin = _step == 0;
    final selected = selectingOrigin ? _from : _to;
    final excluded = selectingOrigin ? _to : _from;
    final suggested = <TravelAirport>{?selected, ..._popular.map(_airport)};
    final query = _normalize(_query);
    final results =
        (query.isEmpty
                ? suggested
                : widget.airports.where(
                    (a) => _normalize(
                      '${a.code} ${a.city} ${a.country}',
                    ).contains(query),
                  ))
            .where((a) => a.code != excluded?.code)
            .take(4);
    return Column(
      children: [
        TextField(
          key: ValueKey(_step),
          onChanged: (value) => setState(() => _query = value),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search, size: 18),
            hintText: _tr(
              context,
              'Buscar entre ${widget.airports.length} aeroportos',
              'Search ${widget.airports.length} airports',
            ),
            filled: true,
            fillColor: AppColors.sheetGlassTint,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
          ),
        ),
        const SizedBox(height: 8),
        AppHealthPanel(
          child: Column(
            children: [
              for (final airport in results)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: SizedBox(
                    width: 36,
                    child: Text(airport.code, style: AppTypography.label),
                  ),
                  title: Text(airport.city, style: AppTypography.detailBody),
                  subtitle: Text(
                    airport.country,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  trailing: Icon(
                    selected == airport
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    size: 20,
                  ),
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    setState(() {
                      if (selectingOrigin) {
                        _from = airport;
                      } else {
                        _to = airport;
                      }
                    });
                  },
                ),
              if (results.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _tr(
                      context,
                      'Nenhum aeroporto com “$_query”.',
                      'No airport matches “$_query”.',
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _outboundFields() => [
    _dateField(
      _tr(context, 'Sai de ${_from.code}', 'Leaves ${_from.code}'),
      _departure,
      (date) {
        _departure = date;
        if (TravelPlan.day(_arrival).isBefore(TravelPlan.day(date))) {
          _arrival = DateTime.utc(
            date.year,
            date.month,
            date.day,
            _arrival.hour,
            _arrival.minute,
          );
        }
      },
    ),
    const SizedBox(height: 8),
    _dateField(
      _tr(context, 'Chega em ${_to!.code}', 'Arrives in ${_to!.code}'),
      _arrival,
      (date) {
        _arrival = date;
        if (!_returnDeparture.isAfter(date)) {
          _returnDeparture = date.add(const Duration(days: 1));
          _returnArrival = _returnDeparture.add(const Duration(hours: 8));
        }
      },
    ),
  ];

  List<Widget> _returnFields() => [
    if (!_oneWay) ...[
      _dateField(
        _tr(context, 'Sai de ${_to!.code}', 'Leaves ${_to!.code}'),
        _returnDeparture,
        (date) => _returnDeparture = date,
      ),
      const SizedBox(height: 8),
      _dateField(
        _tr(context, 'Chega em ${_from.code}', 'Arrives in ${_from.code}'),
        _returnArrival,
        (date) => _returnArrival = date,
      ),
    ] else
      Text(
        _tr(context, 'Sem data de volta por enquanto.', 'No return date yet.'),
      ),
    TextButton(
      onPressed: () => setState(() => _oneWay = !_oneWay),
      child: Text(
        _oneWay
            ? _tr(context, 'Já tenho a volta', 'I know my return date')
            : _tr(
                context,
                'Ainda não sei a volta',
                'I don’t know my return date yet',
              ),
      ),
    ),
  ];

  Widget _dateField(
    String title,
    DateTime value,
    ValueChanged<DateTime> onChanged,
  ) => AppHealthPanel(
    child: AppHealthRow(
      label: title,
      value:
          '${DateFormat.MMMd(_locale(context)).format(value)} · ${_time(value)}',
      divider: false,
      onTap: () async {
        final today = DateTime.now();
        final date = await showDatePicker(
          context: context,
          initialDate: value,
          firstDate: DateTime(math.min(today.year - 1, value.year)),
          lastDate: DateTime(math.max(today.year + 2, value.year), 12, 31),
          helpText: title,
        );
        if (!mounted || date == null) return;
        final time = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.fromDateTime(value),
          helpText: title,
        );
        if (!mounted || time == null) return;
        setState(
          () => onChanged(
            DateTime.utc(
              date.year,
              date.month,
              date.day,
              time.hour,
              time.minute,
            ),
          ),
        );
      },
    ),
  );

  Widget _insight(TravelPlan trip) {
    final difference = _offset(trip.timezoneDifference);
    final days = trip.nights;
    final copy = switch (_step) {
      1 => _tr(
        context,
        '${trip.to.city} · Fuso $difference',
        '${trip.to.city} · Time difference $difference',
      ),
      2 => _tr(
        context,
        'O voo dura ${trip.flightTime.inHours}h${(trip.flightTime.inMinutes % 60).toString().padLeft(2, '0')}.',
        'Flight time is ${trip.flightTime.inHours}h ${trip.flightTime.inMinutes % 60}m.',
      ),
      _ =>
        days == null
            ? _tr(
                context,
                'Sem data de volta, o plano vira o seu relógio para ${trip.to.city}.',
                'With no return date, the plan uses local time in ${trip.to.city}.',
              )
            : _tr(
                context,
                '$days dias em ${trip.to.city}.',
                '$days days in ${trip.to.city}.',
              ),
    };
    return AppHealthPanel(
      child: AppHealthRow(
        label: copy,
        subtitle: _tr(
          context,
          'O que muda para você',
          'What changes for you',
        ).toUpperCase(),
        icon: Icons.auto_awesome_outlined,
        divider: false,
      ),
    );
  }
}

String _normalize(String value) {
  var text = value.toLowerCase().trim();
  for (final (pattern, letter) in [
    ('[áàãâä]', 'a'),
    ('[éèêë]', 'e'),
    ('[íìîï]', 'i'),
    ('[óòõôö]', 'o'),
    ('[úùûü]', 'u'),
    ('ç', 'c'),
    ('ñ', 'n'),
  ]) {
    text = text.replaceAll(RegExp(pattern), letter);
  }
  return text;
}

class _Ticket extends StatelessWidget {
  const _Ticket(this.trip, {this.compact = false});
  final TravelPlan trip;
  final bool compact;

  @override
  Widget build(BuildContext context) => AppFrostedSurface(
    fit: StackFit.loose,
    borderRadius: BorderRadius.circular(18),
    blurSigma: 14,
    saturation: 1.5,
    tintColor: AppColors.sheetGlassTint,
    borderColor: AppColors.glassBorderStrong,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (compact)
            Text(_tr(context, 'Viagem', 'Trip'), style: AppTypography.section),
          Row(
            children: [
              _airport(trip.from, trip.departure, false),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      DateFormat.MMMd(_locale(context)).format(trip.departure),
                      style: AppTypography.caption,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: AppSvgIcon(AppSvgAssets.planTrip, size: 18),
                    ),
                    Text(
                      '${trip.flightTime.inHours}h${(trip.flightTime.inMinutes % 60).toString().padLeft(2, '0')}',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              _airport(trip.to, trip.arrival, true),
            ],
          ),
          if (!compact) ...[
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _stat(
                  _tr(context, 'Fuso', 'Time difference'),
                  _offset(trip.timezoneDifference),
                ),
                _stat(
                  _tr(context, 'Volta', 'Return'),
                  trip.returnDeparture == null
                      ? '—'
                      : DateFormat.MMMd(
                          _locale(context),
                        ).format(trip.returnDeparture!),
                ),
                _stat(
                  _tr(context, 'Fica', 'Stay'),
                  trip.nights == null
                      ? '—'
                      : _tr(
                          context,
                          '${trip.nights} dias',
                          '${trip.nights} days',
                        ),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );

  Widget _airport(TravelAirport airport, DateTime at, bool end) => Expanded(
    child: Column(
      crossAxisAlignment: end
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(_time(at), style: AppTypography.caption),
        Text(airport.code, style: _travelTitle),
        Text(
          airport.city,
          maxLines: 2,
          textAlign: end ? TextAlign.end : TextAlign.start,
          style: AppTypography.caption,
        ),
      ],
    ),
  );

  Widget _stat(String label, String value) => Flexible(
    child: Column(
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
        Text(value, style: AppTypography.label),
      ],
    ),
  );
}

class _TripOverview extends StatefulWidget {
  const _TripOverview(this.store, this.trip);
  final TravelPlanStore store;
  final TravelPlan trip;

  @override
  State<_TripOverview> createState() => _TripOverviewState();
}

class _TripOverviewState extends State<_TripOverview> {
  late TravelPlan _trip = widget.trip;
  bool _saving = false;

  Future<void> _setPlan(TravelPlan? plan) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.store.save(plan);
      if (!mounted) return;
      if (plan == null) {
        Navigator.pop(context);
      } else {
        setState(() => _trip = plan);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _tr(
                context,
                'Não foi possível salvar a viagem.',
                'Could not save the trip.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _remove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_tr(context, 'Apagar a viagem?', 'Delete this trip?')),
        content: Text(
          _tr(
            context,
            'O plano e os passos da Jornada somem.',
            'The plan and its steps will be removed.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(_tr(context, 'Apagar', 'Delete')),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) await _setPlan(null);
  }

  @override
  Widget build(BuildContext context) {
    final from = _trip.from.code;
    final to = _trip.to.code;
    final itinerary = [
      (
        'outbound',
        _trip.departure,
        _tr(context, 'Embarque $from → $to', 'Board $from → $to'),
      ),
      (
        'arrival',
        _trip.arrival,
        _tr(
          context,
          'Chegada em ${_trip.to.city}',
          'Arrive in ${_trip.to.city}',
        ),
      ),
      if (_trip.returnDeparture case final at?)
        (
          'return',
          at,
          _tr(context, 'Embarque $to → $from', 'Board $to → $from'),
        ),
      if (_trip.returnArrival case final at?)
        (
          'home',
          at,
          _tr(
            context,
            'Chegada em ${_trip.from.city}',
            'Arrive in ${_trip.from.city}',
          ),
        ),
    ];
    return _TravelBackground(
      child: Column(
        children: [
          AppSheetHeader(
            title: _tr(context, 'Viagem', 'Trip'),
            leadingIcon: Icons.chevron_left,
            trailing: PopupMenuButton<String>(
              enabled: !_saving,
              icon: const Icon(Icons.more_horiz),
              onSelected: (action) async {
                if (action == 'delete') {
                  await _remove();
                } else {
                  final edited = await TravelPage._wizard(
                    context,
                    widget.store,
                    _trip,
                  );
                  if (mounted && edited != null) setState(() => _trip = edited);
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'edit',
                  child: Text(_tr(context, 'Editar viagem', 'Edit trip')),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(_tr(context, 'Apagar viagem', 'Delete trip')),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              children: [
                Text(
                  _tr(
                    context,
                    'Seu plano para ${_trip.to.city}',
                    'Your plan for ${_trip.to.city}',
                  ),
                  style: _travelTitle,
                ),
                const SizedBox(height: 10),
                Text(
                  _tr(
                    context,
                    '${_trip.to.city} · Fuso ${_offset(_trip.timezoneDifference)}',
                    '${_trip.to.city} · Time difference ${_offset(_trip.timezoneDifference)}',
                  ),
                  style: AppTypography.detailBody.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                _Ticket(_trip),
                const SizedBox(height: 20),
                for (final (id, at, label) in itinerary) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(1, 10, 1, 7),
                    child: Text(
                      DateFormat.MMMEd(_locale(context)).format(at),
                      style: AppTypography.caption,
                    ),
                  ),
                  AppHealthPanel(
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _trip.completed.contains(id),
                      title: Text(label, style: AppTypography.detailBody),
                      subtitle: Text(_time(at), style: AppTypography.caption),
                      onChanged: _saving
                          ? null
                          : (checked) {
                              final completion = {..._trip.completed};
                              if (checked == true) {
                                completion.add(id);
                              } else {
                                completion.remove(id);
                              }
                              _setPlan(_trip.withCompleted(completion));
                            },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
