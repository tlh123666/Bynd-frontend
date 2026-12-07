import 'profile_reference_icon.dart';
import '../../design_system/components/app_press_feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../design_system/components/app_reference_background.dart';
import '../../design_system/design_system.dart';
import 'profile_edit_widgets.dart';

typedef CycleSettingsSaver =
    Future<Map<String, dynamic>> Function(Map<String, dynamic>);

class CycleSettingsPage extends StatefulWidget {
  const CycleSettingsPage({
    super.key,
    required this.settings,
    required this.onSave,
  });
  final Map<String, dynamic> settings;
  final CycleSettingsSaver onSave;
  @override
  State<CycleSettingsPage> createState() => _CycleSettingsPageState();
}

class _CycleSettingsPageState extends State<CycleSettingsPage> {
  late final _settings = _Settings(widget.settings, widget.onSave);
  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _SettingsView(settings: _settings, page: 'home');
}

class _Settings extends ChangeNotifier {
  _Settings(Map<String, dynamic> initial, this.onSave)
    : value = {
        'trackingEnabled': false,
        'reproductiveStage': 'unspecified',
        'contraceptiveMethod': 'none',
        'cycleGoal': 'understand_body',
        'fertilePredictionEnabled': true,
        'periodReminderEnabled': true,
        'periodReminderDays': 2,
        'temperatureTracking': false,
        ...initial,
      };
  Map<String, dynamic> value;
  final CycleSettingsSaver onSave;
  bool saving = false, navigating = false;
  bool _disposed = false;
  Future<bool> save(BuildContext context, Map<String, dynamic> patch) async {
    if (saving || _disposed) return false;
    if (patch.entries.every((e) => value[e.key] == e.value)) return true;
    saving = true;
    notifyListeners();
    try {
      final saved = await onSave({...value, ...patch});
      if (_disposed) return false;
      value = {...value, ...saved};
      return true;
    } catch (error) {
      if (context.mounted) AppNotice.error(context, error.toString());
      return false;
    } finally {
      if (!_disposed) {
        saving = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

const _moments = [
  ('menstruating', 'Ciclo menstrual', 'fases, previsões e o que muda no corpo'),
  ('pregnant', 'Estou grávida', 'pausa tudo do ciclo enquanto durar'),
  ('perimenopause', 'Perimenopausa', 'ciclos irregulares, início da transição'),
  ('menopause', 'Menopausa', '12 meses ou mais sem menstruar'),
];
const _methods = [
  ('none', 'Nenhum', 'ciclo natural, com fases e ovulação'),
  ('copper_iud', 'DIU de cobre', 'você continua ovulando normalmente'),
  ('barrier', 'Camisinha ou tabelinha', 'usa a tela do ciclo natural'),
  ('combined_pill', 'Pílula combinada', 'cartela com pausa'),
  (
    'patch_ring',
    'Adesivo ou anel vaginal',
    'troca semanal ou mensal, com pausa',
  ),
  ('mini_pill', 'Minipílula', 'todo dia, sem pausa'),
  ('injection', 'Injeção', 'mensal ou trimestral'),
  (
    'hormonal_iud_implant',
    'DIU hormonal ou implante',
    'dura anos; o sangramento muda',
  ),
  ('prefer_not_to_say', 'Prefiro não dizer', 'usa a tela do ciclo natural'),
];
const _goals = [
  (
    'understand_body',
    'Entender o meu corpo',
    'fases, previs\u00f5es e como o ciclo mexe no seu dia',
  ),
  (
    'trying_to_conceive',
    'Tentar engravidar',
    'destaca os dias f\u00e9rteis estimados',
  ),
];

class _SettingsView extends StatelessWidget {
  const _SettingsView({required this.settings, required this.page});
  final _Settings settings;
  final String page;
  Map<String, dynamic> get data => settings.value;
  String _label(List<(String, String, String)> choices, String key) =>
      choices.where((e) => e.$1 == data[key]).map((e) => e.$2).firstOrNull ??
      'Adicionar';
  Future<void> _open(BuildContext context, String next) async {
    if (settings.navigating || settings.saving) return;
    settings.navigating = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => _SettingsView(settings: settings, page: next),
        ),
      );
    } finally {
      settings.navigating = false;
    }
  }

  Future<void> _number(
    BuildContext context,
    String key,
    String title,
    int min,
    int max,
    int fallback,
  ) async {
    final selected = await showProfileNumberWheel(
      context,
      title: title,
      initial: (data[key] as num?)?.toInt() ?? fallback,
      min: min,
      max: max,
      unit: 'dias',
      format: (n) => '$n',
    );
    if (selected != null && context.mounted) {
      await settings.save(context, {key: selected});
    }
  }

  Future<void> _date(BuildContext context) async {
    final selected = await showProfileDateWheel(
      context,
      DateTime.tryParse(data['lastPeriodStartedOn']?.toString() ?? '') ??
          DateTime.now(),
      title: 'Última menstruação',
    );
    if (selected != null && context.mounted) {
      await settings.save(context, {
        'lastPeriodStartedOn':
            '${selected.year.toString().padLeft(4, '0')}-${selected.month.toString().padLeft(2, '0')}-${selected.day.toString().padLeft(2, '0')}',
      });
    }
  }

  Widget _choices(
    BuildContext context,
    List<(String, String, String)> choices,
    String key,
  ) => _Card(
    children: [
      for (final choice in choices)
        _Row(
          label: choice.$2,
          subtitle: choice.$3,
          trailing: data[key] == choice.$1
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: ProfileReferenceGlyph('check'),
                )
              : const SizedBox(width: 18),
          onTap: () async {
            final saved = await settings.save(context, {key: choice.$1});
            if (saved && context.mounted) FocusScope.of(context).unfocus();
          },
        ),
    ],
  );
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: settings,
    builder: (context, _) {
      final title = switch (page) {
        'moment' => 'Seu momento',
        'method' => 'Método',
        'cycle' => 'Seu ciclo',
        'goal' => 'Seu objetivo',
        'notices' => 'Avisos',
        _ => 'Ajustes',
      };
      final active = ![
        'pregnant',
        'menopause',
      ].contains(data['reproductiveStage']);
      final natural = [
        'none',
        'copper_iud',
        'barrier',
        'prefer_not_to_say',
      ].contains(data['contraceptiveMethod']);
      final children = <Widget>[];
      switch (page) {
        case 'moment':
          children.add(_choices(context, _moments, 'reproductiveStage'));
        case 'method':
          children.addAll([
            const _Heading('Sem hormônio', first: true),
            _choices(context, _methods.sublist(0, 3), 'contraceptiveMethod'),
            const _Heading('Hormonal com pausa'),
            _choices(context, _methods.sublist(3, 5), 'contraceptiveMethod'),
            const _Heading('Hormonal contínuo'),
            _choices(context, _methods.sublist(5, 8), 'contraceptiveMethod'),
            const _Heading('Outros'),
            _choices(context, _methods.sublist(8), 'contraceptiveMethod'),
          ]);
        case 'goal':
          children.addAll([
            _choices(context, _goals, 'cycleGoal'),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                'Para evitar gravidez, use um m\u00e9todo. O app n\u00e3o serve para isso.',
                style: _text(13, color: const Color(0x80F4F5F7)),
              ),
            ),
          ]);
        case 'cycle':
          final date = DateTime.tryParse(
            data['lastPeriodStartedOn']?.toString() ?? '',
          );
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
          children.addAll([
            const _Heading('Ponto de partida', first: true),
            _Card(
              children: [
                _Row(
                  label: 'Última menstruação',
                  subtitle: 'o dia em que começou',
                  trailing: _Number(
                    date == null ? '—' : '${date.day}',
                    date == null ? '' : months[date.month - 1],
                  ),
                  onTap: () => _date(context),
                ),
                _Row(
                  label: 'Ciclo',
                  subtitle: 'de um início ao outro',
                  trailing: _Number(
                    '${data['typicalCycleDays'] ?? '—'}',
                    'dias',
                  ),
                  onTap: () =>
                      _number(context, 'typicalCycleDays', 'Ciclo', 15, 90, 28),
                ),
                _Row(
                  label: 'Menstruação',
                  subtitle: 'quantos dias dura',
                  trailing: _Number(
                    '${data['typicalPeriodDays'] ?? '—'}',
                    'dias',
                  ),
                  onTap: () => _number(
                    context,
                    'typicalPeriodDays',
                    'Menstruação',
                    1,
                    20,
                    5,
                  ),
                ),
              ],
            ),
            if (active && natural) ...[
              const _Heading('Previsões'),
              _Card(
                children: [
                  _Row(
                    label: 'Dias férteis',
                    subtitle: 'estimativa · some do topo e dos números',
                    trailing: _Toggle(
                      value: data['fertilePredictionEnabled'] == true,
                      onChanged: (v) => settings.save(context, {
                        'fertilePredictionEnabled': v,
                      }),
                    ),
                  ),
                ],
              ),
            ],
            if (active) ...[
              const _Heading('Temperatura'),
              _Card(
                children: [
                  _Row(
                    label: 'Resumo da temperatura',
                    subtitle:
                        'usar as leituras registradas neste acompanhamento',
                    trailing: KeyedSubtree(
                      key: const ValueKey('cycle-temperature-tracking'),
                      child: _Toggle(
                        value: data['temperatureTracking'] == true,
                        onChanged: (value) => settings.save(context, {
                          'temperatureTracking': value,
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ]);
        case 'notices':
          children.addAll([
            const _Heading('Ciclo', first: true),
            _Card(
              children: [
                _Row(
                  label: 'Menstruação chegando',
                  trailing: _Toggle(
                    key: const Key('cycle-period-reminder'),
                    value: data['periodReminderEnabled'] == true,
                    onChanged: (v) =>
                        settings.save(context, {'periodReminderEnabled': v}),
                  ),
                ),
                if (data['periodReminderEnabled'] == true)
                  _Row(
                    label: 'Avisar com',
                    trailing: _Number(
                      '${data['periodReminderDays'] ?? 2}',
                      'dias antes',
                    ),
                    onTap: () => _number(
                      context,
                      'periodReminderDays',
                      'Avisar com',
                      1,
                      7,
                      2,
                    ),
                  ),
              ],
            ),
          ]);
        default:
          final moment = switch (data['reproductiveStage']) {
            'pregnant' => 'Grávida',
            'perimenopause' => 'Perimenopausa',
            'menopause' => 'Menopausa',
            _ => 'Ciclo',
          };
          children.addAll([
            const _Heading('Você', first: true),
            _Card(
              children: [
                _Row(
                  label: 'Seu momento',
                  icon: Icons.nightlight_outlined,
                  value: moment,
                  onTap: () => _open(context, 'moment'),
                ),
                _Row(
                  label: 'Método',
                  icon: Icons.medication_outlined,
                  value: _label(_methods, 'contraceptiveMethod'),
                  onTap: () => _open(context, 'method'),
                ),
                if (active && natural)
                  _Row(
                    label: 'Seu ciclo',
                    icon: Icons.circle_outlined,
                    value: data['typicalCycleDays'] == null
                        ? 'Adicionar'
                        : '${data['typicalCycleDays']} dias',
                    onTap: () => _open(context, 'cycle'),
                  ),
                if (active && natural)
                  _Row(
                    label: 'Seu objetivo',
                    icon: Icons.adjust,
                    value: _label(
                      _goals,
                      'cycleGoal',
                    ).replaceFirst('Entender o meu corpo', 'Entender o corpo'),
                    onTap: () => _open(context, 'goal'),
                  ),
              ],
            ),
            if (active) ...[
              const _Heading('Lembretes'),
              _Card(
                children: [
                  _Row(
                    label: 'Avisos',
                    icon: Icons.notifications_none,
                    value: data['periodReminderEnabled'] == true
                        ? '1 ligado'
                        : 'Desligados',
                    onTap: () => _open(context, 'notices'),
                  ),
                ],
              ),
            ],
          ]);
      }
      return PopScope(
        canPop: !settings.saving,
        child: Scaffold(
          backgroundColor: profileBg,
          body: AppReferenceBackground(
            child: SafeArea(
              minimum: const EdgeInsets.only(top: 50),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  ProfileReferenceHeader(
                    title: title,
                    onBack: settings.saving
                        ? null
                        : () => Navigator.of(context).maybePop(),
                    saving: settings.saving,
                  ),
                  Expanded(
                    child: AbsorbPointer(
                      absorbing: settings.saving,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 60),
                        children: children,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

TextStyle _text(
  double size, {
  Color color = AppColors.textPrimary,
  FontWeight weight = FontWeight.w400,
}) => TextStyle(
  fontFamily: AppFontFamilies.urbanist,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: 1.3,
);

class _Heading extends StatelessWidget {
  const _Heading(this.label, {this.first = false});
  final String label;
  final bool first;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(16, first ? 0 : 34, 16, 8),
    child: Text(label, style: _text(13, color: const Color(0x80F4F5F7))),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: profileCardGradient,
      borderRadius: BorderRadius.circular(20),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            const Divider(height: 0, thickness: 1, color: Color(0x14FFFFFF)),
          children[i],
        ],
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    this.subtitle,
    this.value,
    this.icon,
    this.trailing,
    this.onTap,
  });
  final String label;
  final String? subtitle, value;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => AppPressFeedback(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: subtitle == null ? 0 : 6),
        child: Row(
          children: [
            if (icon != null)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: _SettingsIcon(icon!),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label, style: _text(15)),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle!,
                        style: _text(13, color: const Color(0x80F4F5F7)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (trailing != null)
              trailing!
            else ...[
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * .46,
                ),
                child: Text(
                  value ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: _text(
                    15,
                    color: const Color(0x8CF4F5F7),
                    weight: FontWeight.w300,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const ProfileReferenceGlyph('next'),
            ],
          ],
        ),
      ),
    ),
  );
}

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final path = icon == Icons.nightlight_outlined
        ? '<path d="M20.5 13a8.5 8.5 0 0 1-9.5-9.5A8.5 8.5 0 1 0 20.5 13Z"/>'
        : icon == Icons.medication_outlined
        ? '<rect x="5" y="4" width="14" height="16" rx="4"/><circle cx="9.5" cy="9" r="1.2"/><circle cx="14.5" cy="9" r="1.2"/><circle cx="9.5" cy="14" r="1.2"/><circle cx="14.5" cy="14" r="1.2"/>'
        : icon == Icons.circle_outlined
        ? '<circle cx="12" cy="12" r="9"/>'
        : icon == Icons.adjust
        ? '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="5"/><circle cx="12" cy="12" r="1"/>'
        : '<path d="M4 17h16l-2-3V9a6 6 0 0 0-12 0v5zM10 20a2 2 0 0 0 4 0"/>';
    return SvgPicture.string(
      '<svg viewBox="0 0 24 24" fill="none" stroke="#b0b3b7" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">$path</svg>',
      width: 20,
      height: 20,
    );
  }
}

class _Number extends StatelessWidget {
  const _Number(this.number, this.unit);
  final String number, unit;
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: number,
      style: _text(24, weight: FontWeight.w300),
      children: [
        TextSpan(
          text: ' $unit',
          style: _text(13, color: const Color(0x80F4F5F7)),
        ),
      ],
    ),
  );
}

class _Toggle extends StatelessWidget {
  const _Toggle({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    button: true,
    child: GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        width: 54,
        height: 32,
        padding: const EdgeInsets.all(4),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: value ? const Color(0x4DFFFFFF) : const Color(0x29FFFFFF),
          ),
        ),
        decoration: BoxDecoration(
          color: value ? const Color(0x38FFFFFF) : const Color(0x0FFFFFFF),
          borderRadius: BorderRadius.circular(32),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 350),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x59000000),
                  offset: Offset(0, 2),
                  blurRadius: 6,
                ),
              ],
              color: value ? Colors.white : const Color(0xB3F4F5F7),
            ),
          ),
        ),
      ),
    ),
  );
}
