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
import 'profile_inline_editors.dart';
import 'package:image_picker/image_picker.dart';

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
  bool _measurementsLoaded = false;
  bool _cycleSettingsLoaded = false;
  final _refresh = ElasticRefreshController();
  Map<String, dynamic> _profile = {};
  Map<String, dynamic> _measurements = {};
  Map<String, dynamic> _cycleSettings = {};
  bool _cycleTracking = false;
  bool _loading = true;
  bool _saving = false;
  bool _savingCycle = false;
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
    _measurementsLoaded =
        value['measurementsLoaded'] as bool? ?? value['measurements'] is Map;
    _cycleSettingsLoaded =
        value['cycleSettingsLoaded'] as bool? ?? value['cycleSettings'] is Map;
    _cycleTracking = _cycleSettings['trackingEnabled'] == true;
    _restored = _profile.isNotEmpty;
    if (_restored) _loading = false;
  }

  Future<void> _remember() => _cache.merge({
    'profile': _profile,
    'measurements': _measurements,
    'cycleSettings': _cycleSettings,
    'measurementsLoaded': _measurementsLoaded,
    'cycleSettingsLoaded': _cycleSettingsLoaded,
  });

  Future<void> _restore() async {
    final cached = await _cache.read();
    if (!mounted) return;
    if (cached != null) setState(() => _applyCache(cached));
    if (!_restored || !_measurementsLoaded || !_cycleSettingsLoaded) {
      await _load();
    }
    if (mounted && widget.openCycleSettings && _restored) {
      await _openCycleSettings();
    }
  }

  @override
  void dispose() {
    if (widget.api == null) _api.close();
    super.dispose();
  }

  Future<void> _load({bool throwOnError = false}) async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      Object? partialError;
      Future<Map<String, dynamic>> read(
        String path,
        Map<String, dynamic> fallback, {
        Map<String, String>? query,
      }) async {
        try {
          final data = await _api.request('GET', path, queryParameters: query);
          if (path == ApiEndpoints.bodyMeasurements) _measurementsLoaded = true;
          if (path == ApiEndpoints.femaleHealthSettings) {
            _cycleSettingsLoaded = true;
          }
          return data;
        } catch (error) {
          partialError ??= error;
          return fallback;
        }
      }

      final results = await Future.wait([
        read(ApiEndpoints.userProfile, _profile),
        read(
          ApiEndpoints.bodyMeasurements,
          {
            'items': [
              {
                ..._measurements,
                'recordedAt': _measurements['weightRecordedAt'],
              },
            ],
          },
          query: const {'pageSize': '30'},
        ),
        read(ApiEndpoints.femaleHealthSettings, _cycleSettings),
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
        _restored = _profile.isNotEmpty;
        _loadError = partialError?.toString();
      });
      await _remember();
      if (partialError != null && throwOnError) throw partialError!;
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
        _profile = {..._profile, ...values, ...result};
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
        body: _cyclePayload({'trackingEnabled': value}),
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
            });
            await _remember();
            return saved;
          },
        ),
      ),
    );
  }

  Future<void> _editName() => showProfileNameSheet(
    context,
    title: t('你的姓名', 'Your name', 'Seu nome'),
    initial: _profile['fullName'] as String? ?? '',
    caption: t(
      '显示在个人主页和医生报告中。',
      'Appears on your profile and your report for your doctor.',
      'Aparece no seu perfil e no relatório para o médico.',
    ),
    onSave: (value) => _saveProfile({'fullName': value}, notify: false),
  );

  Future<void> _editPhoto() async {
    final action = await AppFrostedModalSheet.show<String>(
      context,
      waitForExit: true,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              t('个人头像', 'Profile photo', 'Foto do perfil'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(t('拍照', 'Take photo', 'Tirar foto')),
              onTap: () => Navigator.pop(sheet, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(
                t('从相册选择', 'Choose from gallery', 'Escolher da galeria'),
              ),
              onTap: () => Navigator.pop(sheet, 'gallery'),
            ),
            if ((_profile['avatarUrl'] as String?)?.isNotEmpty == true)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: Text(t('移除头像', 'Remove photo', 'Remover foto')),
                onTap: () => Navigator.pop(sheet, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (action == null || !mounted || _saving) return;
    setState(() => _saving = true);
    try {
      if (action == 'remove') {
        await _api.request('DELETE', ApiEndpoints.userAvatar);
        if (!mounted) return;
        setState(() => _profile = {..._profile, 'avatarUrl': null});
      } else {
        final photo = await ImagePicker().pickImage(
          source: action == 'camera' ? ImageSource.camera : ImageSource.gallery,
          maxWidth: 512,
          maxHeight: 512,
          imageQuality: 85,
          requestFullMetadata: false,
        );
        if (photo == null || !mounted) return;
        final data = await _api.uploadFile(
          ApiEndpoints.userAvatar,
          bytes: await photo.readAsBytes(),
          filename: photo.name,
        );
        if (!mounted) return;
        setState(() => _profile = {..._profile, ...data});
      }
      await _remember();
    } catch (error) {
      if (mounted) _notice(error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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

  Future<void> _editSex() => showProfileChoiceSheet(
    context,
    title: t('生理性别', 'Biological sex', 'Sexo biológico'),
    selected: _profile['biologicalSex'] as String?,
    choices: [
      ProfileChoice('female', t('女性', 'Female', 'Feminino')),
      ProfileChoice('male', t('男性', 'Male', 'Masculino')),
    ],
    onSave: (value) => _saveProfile({'biologicalSex': value}, notify: false),
  );

  Map<String, dynamic> _cyclePayload(Map<String, dynamic> changes) {
    const keys = [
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
    return {
      'trackingEnabled': _cycleTracking,
      'reproductiveStage': 'menstruating',
      'temperatureTracking': false,
      for (final key in keys)
        if (_cycleSettings[key] != null) key: _cycleSettings[key],
      ...changes,
    };
  }

  Future<void> _saveCycleValues(Map<String, dynamic> values) async {
    if (values.entries.every(
      (entry) => _cycleSettings[entry.key] == entry.value,
    )) {
      return;
    }
    if (_savingCycle) throw const ApiException('Aguarde o ajuste terminar.');
    setState(() => _savingCycle = true);
    try {
      final data = await _api.request(
        'PUT',
        ApiEndpoints.femaleHealthSettings,
        body: _cyclePayload(values),
      );
      if (!mounted) return;
      setState(() => _cycleSettings = {..._cycleSettings, ...values, ...data});
      await _remember();
    } finally {
      if (mounted) setState(() => _savingCycle = false);
    }
  }

  Future<void> _editCycleLength() async {
    final selected = await showProfileNumberWheel(
      context,
      title: t('周期长度', 'Cycle duration', 'Duração do ciclo'),
      initial: (_cycleSettings['typicalCycleDays'] as num?)?.toInt() ?? 28,
      min: 21,
      max: 45,
      unit: t('天', 'days', 'dias'),
      format: (value) => '$value',
    );
    if (selected == null) return;
    try {
      await _saveCycleValues({'typicalCycleDays': selected});
    } catch (error) {
      if (mounted) _notice(error.toString());
    }
  }

  static const _profileMethods = [
    ('none', 'Nenhum', 'None', 'Sem hormônio', 'Non-hormonal'),
    (
      'copper_iud',
      'DIU de cobre',
      'Copper IUD',
      'Sem hormônio',
      'Non-hormonal',
    ),
    (
      'barrier',
      'Camisinha ou tabelinha',
      'Condom or calendar',
      'Sem hormônio',
      'Non-hormonal',
    ),
    (
      'combined_pill',
      'Pílula combinada',
      'Combined pill',
      'Hormonal com pausa',
      'Hormonal with breaks',
    ),
    (
      'patch_ring',
      'Adesivo ou anel vaginal',
      'Patch or vaginal ring',
      'Hormonal com pausa',
      'Hormonal with breaks',
    ),
    (
      'mini_pill',
      'Minipílula',
      'Progestin-only pill',
      'Hormonal contínuo',
      'Continuous hormonal',
    ),
    (
      'injection',
      'Injeção',
      'Injection',
      'Hormonal contínuo',
      'Continuous hormonal',
    ),
    (
      'hormonal_iud_implant',
      'DIU hormonal ou implante',
      'Hormonal IUD or implant',
      'Hormonal contínuo',
      'Continuous hormonal',
    ),
    (
      'prefer_not_to_say',
      'Prefiro não dizer',
      'Prefer not to say',
      'Outros',
      'Other',
    ),
  ];
  String _methodLabel() {
    for (final row in _profileMethods) {
      if (row.$1 == (_cycleSettings['contraceptiveMethod'] ?? 'none')) {
        return t(row.$3, row.$3, row.$2);
      }
    }
    return t('未设置', 'Not set', 'Não informado');
  }

  Future<void> _editMethod() => showProfileChoiceSheet(
    context,
    title: t('避孕方式', 'Method', 'Método'),
    selected: _cycleSettings['contraceptiveMethod'] as String? ?? 'none',
    choices: [
      for (final row in _profileMethods)
        ProfileChoice(
          row.$1,
          t(row.$3, row.$3, row.$2),
          group: t(row.$5, row.$5, row.$4),
        ),
    ],
    onSave: (value) => _saveCycleValues({'contraceptiveMethod': value}),
  );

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
    return [
      if (_age != null) '$_age ${t('岁', 'years', 'anos')}',
      if (date != null) profileSinceLabel(context, date),
    ].join(' · ');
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
                  headerBottom + 14,
                  AppSpacing.md,
                  60 + insets.bottom,
                ),
                children: [
                  if (!_restored && _loading)
                    const AppLoadingIndicator(size: 28, showLabel: false),
                  if (_loadError != null && !_restored)
                    _LoadError(message: _loadError!, onRetry: _load),
                  if (_restored) ...[
                    Column(
                      children: [
                        Semantics(
                          button: true,
                          label: t('更换头像', 'Change photo', 'Trocar a foto'),
                          child: InkWell(
                            key: const Key('profile-edit-photo'),
                            onTap: _saving ? null : _editPhoto,
                            borderRadius: BorderRadius.circular(48),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                ProfileReferenceAvatar(
                                  name: name ?? '',
                                  photo: avatar,
                                  size: 96,
                                ),
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0xE6182026),
                                      border: Border.all(
                                        color: const Color(0xFF182026),
                                        width: 2,
                                      ),
                                    ),
                                    child: const Center(
                                      child: SizedBox.square(
                                        dimension: 16,
                                        child: ProfileReferenceIcon(
                                          Icons.camera_alt_outlined,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        InkWell(
                          key: const Key('profile-edit-name'),
                          onTap: _saving ? null : _editName,
                          borderRadius: BorderRadius.circular(8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  name?.isNotEmpty == true ? name! : 'BYND',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: AppFontFamilies.urbanist,
                                    fontSize: 26,
                                    height: 34 / 26,
                                    fontWeight: FontWeight.w300,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: ProfileReferenceIcon(
                                  Icons.edit_outlined,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _memberSince(),
                          style: _profileCaption.copyWith(
                            color: const Color(0xB8F4F5F7),
                          ),
                        ),
                      ],
                    ),
                    _SectionTitle(t('身体资料', 'Your body', 'Seu corpo')),
                    _ProfileGroup(
                      child: Column(
                        children: [
                          _ProfileRow(
                            label: t('出生日期', 'Birth date', 'Nascimento'),
                            value: _dateLabel(_profile['birthDate']),
                            icon: Icons.cake_outlined,
                            chevron: false,
                            onTap: _saving ? null : _editBirthDate,
                          ),
                          _ProfileRow(
                            label: t('身高', 'Height', 'Altura'),
                            value: height is! num
                                ? t('添加身高', 'Add height', 'Adicionar altura')
                                : '${_decimal((height / 100).toStringAsFixed(2))} m',
                            icon: Icons.straighten,
                            divider: true,
                            onTap: _saving
                                ? null
                                : () => _editMeasurement(height: true),
                          ),
                          _ProfileRow(
                            label: t('体重', 'Weight', 'Peso'),
                            value: weight is! num
                                ? t('添加体重', 'Add weight', 'Adicionar peso')
                                : '${_decimal(weight.toStringAsFixed(1))} kg',
                            subtitle: _weightUpdatedLabel(),
                            icon: Icons.monitor_weight_outlined,
                            divider: true,
                            onTap: _saving
                                ? null
                                : () => _editMeasurement(height: false),
                          ),
                          _ProfileRow(
                            label: t(
                              '生理性别',
                              'Biological sex',
                              'Sexo biológico',
                            ),
                            value: _sexLabel(_profile['biologicalSex']),
                            icon: Icons.biotech_outlined,
                            divider: true,
                            chevron: false,
                            onTap: _saving ? null : _editSex,
                          ),
                        ],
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
                              icon: Icons.loop_outlined,
                              trailing: _ProfileCycleSwitch(
                                label: t(
                                  '跟踪月经周期',
                                  'Track your cycle',
                                  'Acompanhar o ciclo',
                                ),
                                value: _cycleTracking,
                                onChanged: _savingCycle ? null : _toggleCycle,
                              ),
                            ),
                            if (_cycleTracking) ...[
                              _ProfileRow(
                                label: t(
                                  '周期长度',
                                  'Cycle duration',
                                  'Duração do ciclo',
                                ),
                                value:
                                    '${_cycleSettings['typicalCycleDays'] ?? 28} ${t('天', 'days', 'dias')}',
                                icon: Icons.water_drop_outlined,
                                divider: true,
                                onTap: _saving || _savingCycle
                                    ? null
                                    : _editCycleLength,
                              ),
                              _ProfileRow(
                                label: t('避孕方式', 'Method', 'Método'),
                                value: _methodLabel(),
                                icon: Icons.medication_outlined,
                                divider: true,
                                onTap: _saving || _savingCycle
                                    ? null
                                    : _editMethod,
                              ),
                            ],
                          ],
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
                title: t('个人资料', 'Your profile', 'Seu perfil'),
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

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.label,
    this.value,
    this.subtitle,
    required this.icon,
    this.divider = false,
    this.onTap,
    this.trailing,
    this.chevron = true,
  });
  final bool chevron;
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
            ] else if (chevron) ...[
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
