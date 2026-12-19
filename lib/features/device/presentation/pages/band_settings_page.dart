import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/auth/auth_session.dart';
import '../../../../core/network/api_client.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../data/band_settings.dart';
import '../../domain/device_models.dart';

String bandText(BuildContext c, String zh, String en, String pt) =>
    switch (c.l10n.localeName.split(RegExp('[-_]')).first) {
      'zh' => zh,
      'en' => en,
      _ => pt,
    };
String bandTitle(BuildContext c) =>
    bandText(c, '健康监测设置', 'Health monitoring', 'Monitoramento de saúde');

class BandSettingsPage extends StatefulWidget {
  const BandSettingsPage(this.device, {super.key});
  final DeviceSnapshot device;
  @override
  State<BandSettingsPage> createState() => _BandSettingsPageState();
}

class _BandSettingsPageState extends State<BandSettingsPage> {
  final api = ApiClient.configured();
  late final settings = BandSettings(widget.device, api, AuthSession.instance);
  String t(String zh, String en, String pt) => bandText(context, zh, en, pt);
  final fields = {
    for (final k in ['age', 'height', 'weight', 'stride', 'sys', 'dia'])
      k: TextEditingController(),
  };
  int? sex;
  int type = 1, interval = 15;
  bool enabled = false, busy = false, loaded = false;
  bool protectedSchedule = false;
  String? summary;
  String? calibrationStatus;
  String confirmed(DateTime at) =>
      '${t("已回读并确认", "Verified on band", "Confirmado na pulseira")} · ${at.toLocal().toString().substring(0, 16)}';

  Future<void> checkCalibration() => run(() async {
    calibrationStatus = null;
    final state = await settings.calibration();
    if (!mounted) return;
    calibrationStatus = state == null
        ? t(
            "校准未确认，血压同步已暂停",
            "Unconfirmed. BP sync paused.",
            "Sem confirmação. Sincronização de pressão pausada.",
          )
        : confirmed(state.at);
  });
  final profileKey = GlobalKey<FormState>(),
      pressureKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) loadAuto();
    });
  }

  @override
  void dispose() {
    for (final f in fields.values) {
      f.dispose();
    }
    api.close();
    super.dispose();
  }

  Future<void> run(Future<void> Function() task) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await task();
    } catch (e) {
      if (!mounted) return;
      final text = e is FormatException
          ? t(
              '设备回读不一致，设置未确认。',
              'Readback mismatch. Settings unconfirmed.',
              'Leitura divergente. Configuração não confirmada.',
            )
          : e is PlatformException
          ? t(
              '设备忙或不支持此设置，请检查连接后重试。',
              'Band busy or unsupported. Check connection and retry.',
              'Pulseira ocupada ou incompatível. Verifique a conexão.',
            )
          : t(
              '无法确认设置，请检查登录和网络后重试。',
              'Could not confirm. Check sign-in and network.',
              'Falha na confirmação. Verifique a conta e a rede.',
            );
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String get kind => 'auto$type';
  Future<void> loadAuto() => run(() async {
    loaded = false;
    summary = null;
    final v = await settings.read(kind);
    if (!mounted) return;
    enabled = v['mode'] != 0;
    final n = v['interval']!;
    final supported = n >= 5 && n <= 60 && n % 5 == 0;
    protectedSchedule =
        v['allDay'] != 1 || (enabled && (v['mode'] != 2 || !supported));
    interval = supported ? n : 15;
    summary = !enabled
        ? t('已关闭', 'Off', 'Desativado')
        : v['mode'] == 2
        ? '$n min · ${v['allDay'] == 1 ? t("全天", "All day", "Dia inteiro") : t("自定义", "Custom", "Personalizado")}'
        : t('连续模式', 'Continuous', 'Contínuo');
    loaded = true;
  });

  Future<void> loadProfile() => run(() async {
    final values = await settings.profile();
    if (!mounted) return;
    sex = values['sex'];
    for (final k in ['age', 'height', 'weight']) {
      fields[k]!.text = values[k]?.toString() ?? '';
    }
  });

  Future<void> save(String key, BandValues values) async {
    if (busy) return;
    if (key == 'pressure') {
      final ok = await AppConfirmationSheet.show(
        context,
        title: t('确认校准', 'Confirm calibration', 'Confirmar calibração'),
        message: t(
          '写入后将停用旧校准。回读失败时血压同步将暂停。',
          'This replaces the previous calibration. Failed verification pauses BP sync.',
          'Substitui a calibração anterior. Falha na verificação pausa a sincronização de pressão.',
        ),
        confirmLabel: t('确认', 'Confirm', 'Confirmar'),
        cancelLabel: context.l10n.activityCancel,
      );
      if (!mounted || !ok) return;
      calibrationStatus = null;
    }
    if (key == kind) {
      final ok = await AppConfirmationSheet.show(
        context,
        title: t(
          '替换当前监测计划？',
          'Replace current schedule?',
          'Substituir horário atual?',
        ),
        message: enabled
            ? t(
                '每天 00:00–23:59，每 $interval 分钟监测一次。',
                'Daily 00:00–23:59, every $interval min.',
                'Todos os dias das 00:00 às 23:59, a cada $interval min.',
              )
            : t(
                '将关闭此项自动监测。',
                'Automatic monitoring for this metric will be disabled.',
                'O monitoramento desta métrica será desativado.',
              ),
        confirmLabel: t('确认替换', 'Replace', 'Substituir'),
        cancelLabel: context.l10n.activityCancel,
      );
      if (!mounted || !ok) return;
      loaded = false;
      summary = null;
    }
    await run(() async {
      final at = await settings.apply(key, values);
      if (!mounted) return;
      if (key == kind) {
        loaded = true;
        summary = enabled
            ? '$interval min · ${t("全天", "All day", "Dia inteiro")}'
            : t('已关闭', 'Off', 'Desativado');
      }
      if (key == 'pressure') calibrationStatus = confirmed(at);
      AppNotice.success(context, confirmed(at));
    });
  }

  int value(String k) => int.tryParse(fields[k]!.text) ?? 0;
  Widget number(String k, String label, int min, int max) => TextFormField(
    controller: fields[k],
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(3),
    ],
    decoration: InputDecoration(labelText: label),
    validator: (_) => value(k) < min || value(k) > max
        ? '$min – $max'
        : k == 'sys' && value(k) <= value('dia')
        ? t(
            '收缩压须高于舒张压',
            'Systolic must exceed diastolic',
            'Sistólica deve superar a diastólica',
          )
        : null,
  );
  Widget card(String title, List<Widget> children) => AppGradientCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        for (final child in children) ...[const SizedBox(height: 12), child],
      ],
    ),
  );
  Widget saveButton(VoidCallback? onTap) => AppButton(
    expanded: true,
    label: t('写入并验证', 'Apply and verify', 'Aplicar e verificar'),
    onPressed: onTap,
  );

  @override
  Widget build(BuildContext context) {
    final names = [
      t('心率', 'Heart rate', 'Frequência cardíaca'),
      t('血氧', 'Blood oxygen', 'Oxigênio no sangue'),
      t('皮温', 'Skin temperature', 'Temperatura da pele'),
      'HRV',
    ];
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(bandTitle(context))),
        body: AppDetailBackground(
          child: SafeArea(
            child: AppLoadingOverlay(
              loading: busy,
              label: t('正在同步…', 'Syncing…', 'Sincronizando…'),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  card(
                    t(
                      '自动监测',
                      'Automatic monitoring',
                      'Monitoramento automático',
                    ),
                    [
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButton<int>(
                              value: type,
                              isExpanded: true,
                              items: [
                                for (var i = 1; i <= 4; i++)
                                  DropdownMenuItem(
                                    value: i,
                                    child: Text(names[i - 1]),
                                  ),
                              ],
                              onChanged: (v) {
                                if (v != null && !busy) {
                                  setState(() => type = v);
                                  loadAuto();
                                }
                              },
                            ),
                          ),
                          IconButton(
                            onPressed: loadAuto,
                            icon: const Icon(Icons.refresh),
                            tooltip: t('重新读取', 'Read again', 'Ler novamente'),
                          ),
                        ],
                      ),
                      Text(
                        '${t("设备当前设置", "Current setting", "Configuração atual")} · ${summary ?? "—"}',
                      ),
                      if (loaded && protectedSchedule) ...[
                        Text(
                          t(
                            '已保留设备原计划。切换为全天监测会覆盖原时段。',
                            'Your existing schedule is preserved. Switching to all-day monitoring replaces it.',
                            'O horário atual foi mantido. Mudar para o dia inteiro substituirá o horário anterior.',
                          ),
                        ),
                        AppButton(
                          variant: AppButtonVariant.secondary,
                          wrapLabel: true,
                          label: t(
                            '改用全天计划…',
                            'Set up all-day monitoring…',
                            'Configurar dia inteiro…',
                          ),
                          onPressed: () => setState(() {
                            protectedSchedule = false;
                            enabled = true;
                          }),
                        ),
                      ] else if (loaded) ...[
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            t(
                              '每天 00:00–23:59',
                              'Daily 00:00–23:59',
                              'Diariamente 00:00–23:59',
                            ),
                          ),
                          value: enabled,
                          onChanged: (v) => setState(() => enabled = v),
                        ),
                        if (enabled)
                          DropdownButton<int>(
                            value: interval,
                            isExpanded: true,
                            items: [
                              for (int i = 5; i <= 60; i += 5)
                                DropdownMenuItem(
                                  value: i,
                                  child: Text('$i min'),
                                ),
                            ],
                            onChanged: (v) => setState(() => interval = v!),
                          ),
                        Text(
                          t(
                            '保存会覆盖该指标原有的时间段。',
                            'Saving replaces this metric’s schedule.',
                            'Salvar substitui o horário desta métrica.',
                          ),
                        ),
                        saveButton(
                          () => save(kind, {
                            'mode': enabled ? 2 : 0,
                            'interval': interval,
                          }),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  Form(
                    key: profileKey,
                    child: card(t('身体资料', 'Body profile', 'Perfil corporal'), [
                      AppButton(
                        label: t(
                          '读取我的资料',
                          'Load my profile',
                          'Carregar meu perfil',
                        ),
                        variant: AppButtonVariant.secondary,
                        onPressed: loadProfile,
                      ),
                      DropdownButtonFormField<int>(
                        key: ValueKey(sex),
                        initialValue: sex,
                        decoration: InputDecoration(
                          labelText: t(
                            '设备性别参数',
                            'Band sex setting',
                            'Sexo na pulseira',
                          ),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 0,
                            child: Text(t('女', 'Female', 'Feminino')),
                          ),
                          DropdownMenuItem(
                            value: 1,
                            child: Text(t('男', 'Male', 'Masculino')),
                          ),
                        ],
                        onChanged: (v) => sex = v,
                        validator: (v) => v == null
                            ? t('请选择', 'Required', 'Obrigatório')
                            : null,
                      ),
                      number('age', t('年龄', 'Age', 'Idade'), 1, 120),
                      number(
                        'height',
                        t('身高 (cm)', 'Height (cm)', 'Altura (cm)'),
                        80,
                        230,
                      ),
                      number(
                        'weight',
                        t('体重 (kg)', 'Weight (kg)', 'Peso (kg)'),
                        25,
                        250,
                      ),
                      number(
                        'stride',
                        t('步长 (cm)', 'Step length (cm)', 'Passo (cm)'),
                        20,
                        160,
                      ),
                      saveButton(() {
                        if (profileKey.currentState!.validate()) {
                          save('profile', {
                            'sex': sex!,
                            for (final k in [
                              'age',
                              'height',
                              'weight',
                              'stride',
                            ])
                              k: value(k),
                          });
                        }
                      }),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  Form(
                    key: pressureKey,
                    child: card(
                      t(
                        '血压校准',
                        'Blood pressure calibration',
                        'Calibração de pressão',
                      ),
                      [
                        Text(
                          t(
                            '按厂商说明填写参考血压值。仅校验设备参数，未确认前暂停血压同步。',
                            'Enter reference values per manufacturer instructions. Only device settings are verified. BP sync requires confirmation.',
                            'Insira os valores de referência conforme o fabricante. Apenas os parâmetros são verificados. A sincronização exige confirmação.',
                          ),
                        ),
                        AppButton(
                          label: t(
                            '检查校准状态',
                            'Check calibration',
                            'Verificar calibração',
                          ),
                          variant: AppButtonVariant.secondary,
                          onPressed: checkCalibration,
                        ),
                        if (calibrationStatus != null) Text(calibrationStatus!),
                        number(
                          'sys',
                          t(
                            '收缩压 (mmHg)',
                            'Systolic (mmHg)',
                            'Sistólica (mmHg)',
                          ),
                          50,
                          245,
                        ),
                        number(
                          'dia',
                          t(
                            '舒张压 (mmHg)',
                            'Diastolic (mmHg)',
                            'Diastólica (mmHg)',
                          ),
                          30,
                          180,
                        ),
                        saveButton(() {
                          if (pressureKey.currentState!.validate()) {
                            save('pressure', {
                              'sys': value('sys'),
                              'dia': value('dia'),
                            });
                          }
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
