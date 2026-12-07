import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/storage/account_cache.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/utils/local_timezone.dart';
import '../../design_system/components/app_reference_background.dart';
import '../../design_system/design_system.dart';
import '../../l10n/app_localizations_context.dart';
import 'profile_edit_widgets.dart';
import 'cycle_settings_page.dart';
import 'profile_reference_icon.dart';
import 'biological_sex_page.dart';
import 'women_health_page.dart';

/// Personal profile styled after the BYND web profile screen.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    this.api,
    this.cache,
    this.openCycleSettings = false,
  });
  final ApiClient? api;
  final AccountCache? cache;
  final bool openCycleSettings;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final _api = widget.api ?? ApiClient.configured();
  late final _cache = widget.cache ?? AccountCache('profile.v1');
  bool _restored = false;
  final _refresh = ElasticRefreshController();
  Map<String, dynamic> _profile = {};
  Map<String, dynamic> _measurements = {};
  Map<String, dynamic> _cycleSettings = {};
  bool _cycleTracking = false;
  bool _loading = true;
  bool _saving = false;
  bool _savingCycle = false;
  int _cycleSettingsRevision = 0;
  String? _loadError;

  String t(String zh, String en, String pt) =>
      context.l10n.localeName.startsWith('zh')
      ? zh
      : context.l10n.localeName.startsWith('en')
      ? en
      : pt;

  @override
  void initState() {
    super.initState();
    final cached = _cache.peek;
    if (cached != null) _applyCache(cached);
    unawaited(_restore());
  }

  void _applyCache(Map<String, dynamic> value) {
    _profile = Map<String, dynamic>.from(value['profile'] as Map? ?? {});
    _measurements = Map<String, dynamic>.from(
      value['measurements'] as Map? ?? {},
    );
    _cycleSettings = Map<String, dynamic>.from(
      value['cycleSettings'] as Map? ?? {},
    );
    _cycleTracking = _cycleSettings['trackingEnabled'] == true;
    _restored = _profile.isNotEmpty;
    if (_restored) _loading = false;
  }

  Future<void> _remember() => _cache.merge({
    'profile': _profile,
    'measurements': _measurements,
    'cycleSettings': _cycleSettings,
  });

  Future<void> _restore() async {
    final cached = await _cache.read();
    if (!mounted) return;
    if (cached != null) setState(() => _applyCache(cached));
    if (!_restored) await _load();
    if (mounted && widget.openCycleSettings && _restored) {
      await _openCycleSettings();
    }
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _load({bool throwOnError = false}) async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final results = await Future.wait([
        _api.request('GET', ApiEndpoints.userProfile),
        _api.request(
          'GET',
          ApiEndpoints.bodyMeasurements,
          queryParameters: const {'pageSize': '30'},
        ),
        _api.request('GET', ApiEndpoints.femaleHealthSettings),
      ]);
      final items = (results[1]['items'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      Map<String, dynamic>? latest(String key) {
        for (final item in items) {
          if (item[key] is num) return item;
        }
        return null;
      }

      final height = latest('heightCm');
      final weight = latest('weightKg');
      if (!mounted) return;
      setState(() {
        _profile = results[0];
        _cycleSettings = results[2];
        _measurements = {
          if (height != null) 'heightCm': height['heightCm'],
          if (weight != null) 'weightKg': weight['weightKg'],
          if (weight?['recordedAt'] != null)
            'weightRecordedAt': weight!['recordedAt'],
        };
        _cycleTracking = results[2]['trackingEnabled'] == true;
        _loading = false;
        _restored = true;
      });
      await _remember();
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = error.toString();
        });
      }
      if (throwOnError) rethrow;
    }
  }

  Future<void> _saveProfile(
    Map<String, dynamic> values, {
    bool notify = true,
  }) async {
    if (values.entries.every((entry) => _profile[entry.key] == entry.value)) {
      return;
    }
    setState(() => _saving = true);
    try {
      final result = await _api.request(
        'PATCH',
        ApiEndpoints.userUpdate,
        body: values,
      );
      if (!mounted) return;
      setState(() {
        _profile = {..._profile, ...result};
        _saving = false;
      });
      await _remember();
      if (!mounted) return;
      if (notify) {
        AppNotice.success(context, t('资料已保存', 'Profile saved', 'Perfil salvo'));
      }
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
      }
      rethrow;
    }
  }

  Future<void> _saveMeasurement({double? heightCm, double? weightKg}) async {
    if ((heightCm == null || heightCm == _measurements['heightCm']) &&
        (weightKg == null || weightKg == _measurements['weightKg'])) {
      return;
    }
    setState(() => _saving = true);
    try {
      await _api.request(
        'POST',
        ApiEndpoints.bodyMeasurements,
        body: {
          'heightCm': ?heightCm,
          'weightKg': ?weightKg,
          'recordedAt': DateTime.now().toUtc().toIso8601String(),
          'timezone': localIanaTimezone(),
          'source': 'manual',
        },
      );
      if (mounted) {
        setState(() {
          _saving = false;
          _measurements = {
            ..._measurements,
            'heightCm': ?heightCm,
            if (weightKg != null) ...{
              'weightKg': weightKg,
              'weightRecordedAt': DateTime.now().toUtc().toIso8601String(),
            },
          };
        });
        await _remember();
        if (mounted) {
          AppNotice.success(
            context,
            t('身体资料已更新', 'Body details saved', 'Dados corporais atualizados'),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        _notice(error.toString());
      }
    }
  }

  Future<void> _toggleCycle(bool value) async {
    if (_loading || _savingCycle || value == _cycleTracking) return;
    final previous = _cycleTracking;
    setState(() {
      _cycleTracking = value;
      _savingCycle = true;
    });
    try {
      final saved = await _api.request(
        'PUT',
        ApiEndpoints.femaleHealthSettings,
        body: {..._cycleSettings, 'trackingEnabled': value},
      );
      if (mounted) {
        setState(() {
          _cycleSettings = {
            ..._cycleSettings,
            'trackingEnabled': value,
            ...saved,
          };
          _cycleTracking = _cycleSettings['trackingEnabled'] == true;
        });
        await _remember();
        if (!mounted) return;
        AppNotice.success(
          context,
          t('设置已保存', 'Settings saved', 'Ajustes salvos'),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _cycleTracking = previous);
        _notice(error.toString());
      }
    } finally {
      if (mounted) setState(() => _savingCycle = false);
    }
  }

  Future<void> _openCycleSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CycleSettingsPage(
          settings: _cycleSettings,
          onSave: (values) async {
            const fields = [
              'trackingEnabled',
              'reproductiveStage',
              'typicalCycleDays',
              'typicalPeriodDays',
              'lastPeriodStartedOn',
              'temperatureTracking',
              'contraceptiveMethod',
              'cycleGoal',
              'fertilePredictionEnabled',
              'periodReminderEnabled',
              'periodReminderDays',
            ];
            final body = {
              for (final field in fields)
                if (values.containsKey(field)) field: values[field],
            };
            final saved = await _api.request(
              'PUT',
              ApiEndpoints.femaleHealthSettings,
              body: body,
            );
            if (body.entries.any((e) => saved[e.key] != e.value)) {
              throw const ApiException(
                'Não foi possível salvar este ajuste. Tente novamente.',
              );
            }
            if (!mounted) return saved;
            setState(() {
              _cycleSettings = saved;
              _cycleTracking = saved['trackingEnabled'] == true;
              _cycleSettingsRevision++;
            });
            await _remember();
            return saved;
          },
        ),
      ),
    );
  }

  Future<void> _editName() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ProfileEditPage(
          profile: _profile,
          onName: (value) => _saveProfile({'fullName': value}, notify: false),
          onCommunityName: (value) =>
              _saveProfile({'communityName': value}, notify: false),
          onPhoto: (file) async {
            final result = await _api.uploadFile(
              ApiEndpoints.userAvatar,
              bytes: await file.readAsBytes(),
              filename: file.name,
            );
            if (mounted) setState(() => _profile = {..._profile, ...result});
            if (mounted) {
              AppNotice.success(
                context,
                t('头像已更新', 'Photo updated', 'Foto atualizada'),
              );
            }
            await _remember();
            return result['avatarUrl'] as String?;
          },
        ),
      ),
    );
  }

  Future<void> _editBirthDate() async {
    final current = DateTime.tryParse(_profile['birthDate'] as String? ?? '');
    final value = await showProfileDateWheel(
      context,
      current ?? DateTime(1992, 4, 17),
    );
    if (value == null) return;
    try {
      await _saveProfile({
        'birthDate':
            '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}',
      });
    } catch (error) {
      if (mounted) _notice(error.toString());
    }
  }

  Future<void> _editMeasurement({required bool height}) async {
    if (height) {
      final value = await showProfileNumberWheel(
        context,
        title: t('身高', 'Height', 'Altura'),
        initial: (_measurements['heightCm'] as num?)?.round() ?? 168,
        min: 100,
        max: 230,
        unit: 'm',
      );
      if (value != null) await _saveMeasurement(heightCm: value.toDouble());
      return;
    }
    final value = await showProfileWeightWheel(
      context,
      (_measurements['weightKg'] as num?)?.toDouble() ?? 62,
    );
    if (value != null) await _saveMeasurement(weightKg: value);
  }

  Future<void> _editSex() async {
    final selected = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => BiologicalSexPage(
          selected: _profile['biologicalSex'] as String?,
          onChanged: (value) =>
              _saveProfile({'biologicalSex': value}, notify: false),
        ),
      ),
    );
    if (selected != null && mounted) {
      try {
        await _saveProfile({'biologicalSex': selected});
      } catch (error) {
        if (mounted) _notice(error.toString());
      }
    }
  }

  Future<void> _openWomenHealth() async {
    final destination = await Navigator.push(
      context,
      MaterialPageRoute<int>(
        builder: (_) => WomenHealthPage(
          openSettingsInitially: true,
          onSettings: () async {
            final before = _cycleSettingsRevision;
            await _openCycleSettings();
            return before != _cycleSettingsRevision;
          },
        ),
      ),
    );
    if (!mounted) return;
    if (destination is int) {
      Navigator.pop(context, destination);
    }
  }

  String _dateLabel(Object? raw) {
    final date = DateTime.tryParse(raw?.toString() ?? '');
    if (date == null) {
      return t('添加出生日期', 'Add birth date', 'Adicionar data de nascimento');
    }
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  int? get _age {
    final date = DateTime.tryParse(_profile['birthDate'] as String? ?? '');
    if (date == null) return null;
    final now = DateTime.now();
    return now.year -
        date.year -
        ((now.month < date.month ||
                (now.month == date.month && now.day < date.day))
            ? 1
            : 0);
  }

  String _sexLabel(Object? value) => switch (value) {
    'female' => t('女性', 'Female', 'Feminino'),
    'male' => t('男性', 'Male', 'Masculino'),
    'intersex' => t('间性', 'Intersex', 'Intersexo'),
    _ => t('未填写', 'Not set', 'Não informado'),
  };

  String _memberSince() {
    final date = DateTime.tryParse(_profile['createdAt']?.toString() ?? '');
    if (date == null) return t('BYND 成员', 'BYND member', 'membro BYND');
    return t(
      '自 ${date.year}年${date.month}月加入 BYND',
      'BYND member since ${date.month}/${date.year}',
      'membro desde ${const ['jan.', 'fev.', 'mar.', 'abr.', 'mai.', 'jun.', 'jul.', 'ago.', 'set.', 'out.', 'nov.', 'dez.'][date.month - 1]} ${date.year} · BYND ONE',
    );
  }

  String? _weightUpdatedLabel() {
    final date = DateTime.tryParse(
      _measurements['weightRecordedAt']?.toString() ?? '',
    );
    if (date == null) return null;
    final days = DateTime.now().difference(date).inDays;
    if (days <= 0) return t('今天更新', 'updated today', 'atualizado hoje');
    if (days == 1) return t('昨天更新', 'updated yesterday', 'atualizado ontem');
    return t(
      '$days 天前更新',
      'updated $days days ago',
      'atualizado há $days dias',
    );
  }

  String _decimal(String value) => context.l10n.localeName.startsWith('en')
      ? value
      : value.replaceAll('.', ',');

  void _notice(String message) => AppNotice.error(context, message);

  @override
  Widget build(BuildContext context) {
    final name = (_profile['fullName'] as String?)?.trim();
    final avatar = _profile['avatarUrl'] as String?;
    final height = _measurements['heightCm'];
    final weight = _measurements['weightKg'];
    final insets = MediaQuery.viewPaddingOf(context);
    final headerTop = math.max(AppSpacing.xl, insets.top);
    final headerBottom = headerTop + AppSizes.touchTarget;

    return Scaffold(
      backgroundColor: profileBg,
      body: AppReferenceBackground(
        child: Stack(
          fit: StackFit.expand,
          children: [
            ElasticRefreshContainer(
              controller: _refresh,
              childIsScrollable: true,
              onRefresh: () => _load(throwOnError: true),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  headerBottom + AppSpacing.lg,
                  AppSpacing.md,
                  60 + insets.bottom,
                ),
                children: [
                  if (!_restored && _loading)
                    const AppLoadingIndicator(size: 28, showLabel: false),
                  if (_loadError != null && !_restored)
                    _LoadError(message: _loadError!, onRetry: _load),
                  if (_restored) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        children: [
                          ProfileReferenceAvatar(
                            name: name ?? '',
                            photo: avatar,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name?.isNotEmpty == true ? name! : 'BYND',
                                  style: const TextStyle(
                                    fontFamily: AppFontFamilies.urbanist,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w400,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(_memberSince(), style: _profileCaption),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _ProfileGroup(
                      child: _ProfileRow(
                        label: t('姓名和头像', 'Name and photo', 'Nome e foto'),
                        icon: Icons.person_outline,
                        onTap: _editName,
                      ),
                    ),
                    _SectionTitle(t('身体资料', 'Your body', 'Seu corpo')),
                    _ProfileGroup(
                      child: Column(
                        children: [
                          _ProfileRow(
                            label: t(
                              '出生日期',
                              'Birth date',
                              'Data de nascimento',
                            ),
                            value: _dateLabel(_profile['birthDate']),
                            subtitle: _age == null
                                ? null
                                : '$_age ${t('岁', 'years', 'anos')}',
                            icon: Icons.cake_outlined,
                            onTap: _editBirthDate,
                          ),
                          _ProfileRow(
                            label: t('身高', 'Height', 'Altura'),
                            value: height is! num
                                ? t('添加身高', 'Add height', 'Adicionar altura')
                                : '${_decimal((height / 100).toStringAsFixed(2))} m',
                            icon: Icons.straighten,
                            divider: true,
                            onTap: () => _editMeasurement(height: true),
                          ),
                          _ProfileRow(
                            label: t('体重', 'Weight', 'Peso'),
                            value: weight is! num
                                ? t('添加体重', 'Add weight', 'Adicionar peso')
                                : '${_decimal(weight.toStringAsFixed(1))} kg',
                            subtitle: _weightUpdatedLabel(),
                            icon: Icons.monitor_weight_outlined,
                            divider: true,
                            onTap: () => _editMeasurement(height: false),
                          ),
                          _ProfileRow(
                            label: t(
                              '生理性别',
                              'Biological sex',
                              'Sexo biológico',
                            ),
                            value: _sexLabel(_profile['biologicalSex']),
                            icon: Icons.person_outline,
                            divider: true,
                            onTap: _editSex,
                          ),
                        ],
                      ),
                    ),
                    _ProfileFootnote(
                      t(
                        'BYND 使用这些数据计算热量、最大摄氧量和你的正常范围。',
                        'BYND uses these numbers to calculate calories, VO₂ max and your normal ranges.',
                        'A BYND usa esses números para calcular calorias, VO₂ máx. e as suas faixas do normal.',
                      ),
                    ),
                    if (_profile['biologicalSex'] == 'female') ...[
                      _SectionTitle(
                        t('女性健康', 'Women’s health', 'Saúde da mulher'),
                      ),
                      _ProfileGroup(
                        child: Column(
                          children: [
                            _ProfileRow(
                              label: t(
                                '跟踪月经周期',
                                'Track your cycle',
                                'Acompanhar o ciclo',
                              ),
                              icon: Icons.schedule_outlined,
                              trailing: _ProfileCycleSwitch(
                                label: t(
                                  '跟踪月经周期',
                                  'Track your cycle',
                                  'Acompanhar o ciclo',
                                ),
                                value: _cycleTracking,
                                onChanged: _loading || _savingCycle
                                    ? null
                                    : _toggleCycle,
                              ),
                            ),
                            _ProfileRow(
                              label: t(
                                '周期与避孕方式',
                                'Cycle and method',
                                'Ciclo e método',
                              ),
                              subtitle: t(
                                '在女性健康设置中管理',
                                'In Women’s health settings',
                                'nos Ajustes da Saúde da mulher',
                              ),
                              icon: Icons.calendar_today_outlined,
                              divider: true,
                              onTap: _savingCycle ? null : _openWomenHealth,
                            ),
                          ],
                        ),
                      ),
                      _ProfileFootnote(
                        t(
                          'BYND 会据此预测周期阶段。你可以在日记中记录月经开始的日期。',
                          'BYND uses this to predict your cycle phases. Mark its start in your Diary.',
                          'Com isso a BYND prevê as fases do ciclo. O dia em que ele começa você marca no Diário.',
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: headerBottom + 34,
              child: const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x80000000),
                        Color(0x52000000),
                        Colors.transparent,
                      ],
                      stops: [0, .6, 1],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: headerTop,
              left: 0,
              right: 0,
              child: ProfileReferenceHeader(
                title: t('个人资料', 'Profile', 'Perfil'),
                onBack: () => Navigator.of(context).maybePop(),
                saving: _saving,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _retryLabel(BuildContext context) =>
    context.l10n.localeName.startsWith('zh')
    ? '重试'
    : context.l10n.localeName.startsWith('en')
    ? 'Retry'
    : 'Tentar novamente';

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            message,
            style: const TextStyle(color: AppColors.error, fontSize: 12),
          ),
        ),
        TextButton(onPressed: onRetry, child: Text(_retryLabel(context))),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      34,
      AppSpacing.md,
      AppSpacing.xs,
    ),
    child: Text(title, style: _profileCaption),
  );
}

const _profileCaption = TextStyle(
  fontFamily: AppFontFamilies.urbanist,
  fontSize: 13,
  fontWeight: FontWeight.w400,
  color: AppColors.textHalf,
);

class _ProfileGroup extends StatelessWidget {
  const _ProfileGroup({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      gradient: profileCardGradient,
      borderRadius: AppRadii.detailCardBorder,
    ),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    child: child,
  );
}

class _ProfileFootnote extends StatelessWidget {
  const _ProfileFootnote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.xs,
      AppSpacing.md,
      0,
    ),
    child: Text(text, style: _profileCaption.copyWith(height: 1.45)),
  );
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.label,
    this.value,
    this.subtitle,
    required this.icon,
    this.divider = false,
    this.onTap,
    this.trailing,
  });
  final String label;
  final String? value;
  final String? subtitle;
  final IconData icon;
  final bool divider;
  final VoidCallback? onTap;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSizes.buttonRegular),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          border: divider ? const Border(top: AppBorders.divider) : null,
        ),
        child: Row(
          children: [
            ProfileReferenceIcon(icon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontFamily: AppFontFamilies.urbanist,
                      fontSize: 15,
                      height: 1.2,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        subtitle!,
                        style: _profileCaption.copyWith(height: 1.3),
                      ),
                    ),
                ],
              ),
            ),
            if (value case final value?)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * .45,
                ),
                child: Text(
                  value,
                  maxLines: 1,
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppFontFamilies.urbanist,
                    fontSize: 15,
                    height: 1.25,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              trailing!,
            ] else ...[
              const SizedBox(width: 6),
              const ProfileReferenceGlyph('next'),
            ],
          ],
        ),
      ),
    ),
  );
}

class _ProfileCycleSwitch extends StatelessWidget {
  const _ProfileCycleSwitch({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    toggled: value,
    enabled: onChanged != null,
    child: GestureDetector(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        width: 54,
        height: 32,
        padding: const EdgeInsets.all(4),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: value ? const Color(0x4DFFFFFF) : const Color(0x29FFFFFF),
          ),
        ),
        decoration: BoxDecoration(
          color: value ? const Color(0x38FFFFFF) : const Color(0x0FFFFFFF),

          borderRadius: BorderRadius.circular(999),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 400),
          curve: const Cubic(.3, 1.3, .5, 1),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: value ? Colors.white : const Color(0xB3F4F5F7),
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x59000000),
                  offset: Offset(0, 2),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
