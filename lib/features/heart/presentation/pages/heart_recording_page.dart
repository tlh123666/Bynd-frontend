import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/auth/auth_session.dart';
import '../../../../design_system/design_system.dart';
import '../../../../shared/widgets/app_sheet_controls.dart';
import '../../../device/application/device_scope.dart';
import '../../../device/domain/device_models.dart';
import '../../../device/presentation/pages/device_management_page.dart';
import '../../application/heart_recording_controller.dart';
import '../../data/heart_band_gateway.dart';
import '../../domain/heart_models.dart';
import '../heart_copy.dart';
import '../sheets/heart_recording_report.dart';
import '../widgets/heart_recording_trace.dart';

class HeartRecordingPage extends StatefulWidget {
  const HeartRecordingPage({
    required this.repository,
    required this.demo,
    this.gateway,
    super.key,
  });
  final HeartRepository repository;
  final bool demo;
  final HeartBandGateway? gateway;
  @override
  State<HeartRecordingPage> createState() => _HeartRecordingPageState();
}

class _HeartRecordingPageState extends State<HeartRecordingPage>
    with WidgetsBindingObserver {
  late final HeartBandGateway _gateway =
      widget.gateway ??
      (widget.demo ? DemoHeartBandGateway() : NativeHeartBandGateway());
  HeartRecordingController? _controller;
  bool _closing = false;
  bool _foreground = true;
  @override
  void initState() {
    super.initState();
    _foreground = ![
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.detached,
    ].contains(WidgetsBinding.instance.lifecycleState);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_controller != null) {
      _controller!.removeListener(_changed);
      _controller!.dispose();
    } else {
      _gateway.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _foreground = true;
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _foreground = false;
      if (_controller?.status == HeartRecordingStatus.starting ||
          _controller?.status == HeartRecordingStatus.measuring) {
        unawaited(_controller!.cancel());
      }
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _start() async {
    if (!_foreground || _closing || _controller?.busy == true) return;
    final device = widget.demo
        ? const DeviceSnapshot(
            id: 'demo',
            serialNumber: 'DEMONSTRATION',
            connected: true,
            transportId: 'demo',
          )
        : DeviceScope.maybeOf(context)?.device;
    if (!widget.demo && DeviceScope.maybeOf(context)?.busy == true) {
      AppNotice.show(
        context,
        kind: AppNoticeKind.info,
        message: heartText(
          context,
          'Aguarde a operação da pulseira terminar.',
          'Wait for the current band operation to finish.',
        ),
      );
      return;
    }
    if (device?.connected != true || device?.transportId == null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const DeviceManagementPage()),
      );
      if (mounted) setState(() {});
      return;
    }
    _controller ??= HeartRecordingController(
      repository: widget.repository,
      gateway: _gateway,
      device: device!,
      session: AuthSession.instance,
    )..addListener(_changed);
    await _controller!.start(device: device);
  }

  Future<void> _close() async {
    if (_closing || _controller?.status == HeartRecordingStatus.saving) return;
    _closing = true;
    if (_controller?.busy == true ||
        _controller?.status == HeartRecordingStatus.saveFailed) {
      final confirmed = await AppConfirmationSheet.show(
        context,
        title: heartText(
          context,
          'Interromper a leitura?',
          'Stop this recording?',
        ),
        message: heartText(
          context,
          'A leitura que ainda não foi salva será descartada.',
          'The recording that has not been saved will be discarded.',
        ),
        confirmLabel: heartText(context, 'Descartar', 'Discard'),
        cancelLabel: heartText(context, 'Continuar', 'Continue'),
      );
      if (!confirmed || !mounted) {
        _closing = false;
        return;
      }
    }
    await _controller?.cancel();
    if (mounted) Navigator.pop(context);
    _closing = false;
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller,
        status = c?.status ?? HeartRecordingStatus.ready,
        waitingForSignal = status == HeartRecordingStatus.starting,
        measuring =
            waitingForSignal || status == HeartRecordingStatus.measuring;
    final remainingSeconds = 30 - (c?.elapsedSeconds ?? 0);
    if (status == HeartRecordingStatus.complete && c?.record != null) {
      return HeartRecordingReport(
        repository: widget.repository,
        record: c!.record!,
      );
    }
    final contactInstruction = widget.demo
        ? heartText(
            context,
            'Mantenha o dedo no contato metálico e o pulso parado por cerca de 30 segundos.',
            'Keep your finger on the metal contact and your wrist still for about 30 seconds.',
          )
        : heartText(
            context,
            'Mantenha o sensor em contato com a pele e o pulso parado por cerca de 30 segundos.',
            'Keep the sensor against your skin and your wrist still for about 30 seconds.',
          );
    return PopScope(
      canPop: c?.busy != true && status != HeartRecordingStatus.saveFailed,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _close();
      },
      child: Column(
        children: [
          SizedBox(
            height: 48,
            child: Row(
              children: [
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: status == HeartRecordingStatus.saving
                      ? null
                      : _close,
                  icon: const Icon(Icons.close, size: 22),
                ),
                Expanded(
                  child: Text(
                    widget.demo
                        ? 'ECG · Demo'
                        : heartText(
                            context,
                            'Leitura do pulso',
                            'Pulse recording',
                          ),
                    textAlign: TextAlign.center,
                    style: AppHeartStyle.body.copyWith(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.demo) ...[
                    Text(
                      heartText(
                        context,
                        'DEMONSTRAÇÃO · DADOS SIMULADOS',
                        'DEMONSTRATION · SIMULATED DATA',
                      ),
                      style: AppHeartStyle.kicker,
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (measuring) ...[
                    AppHealthHero(
                      value: waitingForSignal ? '—' : '$remainingSeconds',
                      label: waitingForSignal
                          ? heartText(
                              context,
                              'Aguardando sinal',
                              'Waiting for signal',
                            )
                          : heartText(
                              context,
                              'segundos restantes',
                              'seconds remaining',
                            ),
                      status: waitingForSignal || remainingSeconds == 0
                          ? null
                          : heartText(context, 'Ao vivo', 'Live'),
                      color: AppHealthStyle.pulse,
                    ),
                    const SizedBox(height: 22),
                    Text(
                      waitingForSignal
                          ? heartText(
                              context,
                              'Aproxime-se da pulseira.',
                              'Stay near the band.',
                            )
                          : remainingSeconds == 0
                          ? heartText(
                              context,
                              'Verificando a leitura…',
                              'Checking the recording…',
                            )
                          : heartText(
                              context,
                              'Lendo o seu pulso.',
                              'Reading your pulse.',
                            ),
                      style: AppHeartStyle.title,
                    ),
                    const SizedBox(height: 14),
                    Text(contactInstruction, style: AppHeartStyle.body),
                    const SizedBox(height: 24),
                    HeartRecordingTrace(
                      samples: c?.samples ?? [],
                      elapsed: (c?.elapsedSeconds ?? 0).toDouble(),
                      twoRows: true,
                    ),
                    const SizedBox(height: 20),
                    LinearProgressIndicator(
                      value: (c?.elapsedSeconds ?? 0) / 30,
                      color: AppHeartStyle.family,
                      backgroundColor: AppColors.glassBorder,
                      minHeight: 2,
                    ),
                    const SizedBox(height: 20),
                  ] else if (status == HeartRecordingStatus.saving ||
                      status == HeartRecordingStatus.saveFailed) ...[
                    Text(
                      heartText(
                        context,
                        'Sua leitura foi capturada.',
                        'Your recording was captured.',
                      ),
                      style: AppHeartStyle.title,
                    ),
                    const SizedBox(height: 24),
                    HeartRecordingTrace(samples: c!.samples, twoRows: true),
                    const SizedBox(height: 24),
                    if (status == HeartRecordingStatus.saving)
                      const Center(child: AppLoadingIndicator())
                    else
                      AppNotice(
                        kind: AppNoticeKind.error,
                        message: heartText(
                          context,
                          'Não foi possível salvar no servidor. O traçado continua aqui. Tente salvar novamente.',
                          'The server could not save this recording. Your waveform is kept here. Try saving again.',
                        ),
                      ),
                  ] else ...[
                    if (widget.demo)
                      SizedBox(
                        height: 124,
                        child: Image.asset(
                          'assets/images/heart-ecg-band.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    const SizedBox(height: 18),
                    AppHealthSection(
                      heartText(context, 'Como medir', 'How to measure'),
                      Icons.monitor_heart_outlined,
                    ),
                    const SizedBox(height: 18),
                    for (final row in [
                      (
                        heartText(
                          context,
                          'Sente-se e apoie o braço',
                          'Sit down and support your arm',
                        ),
                        heartText(
                          context,
                          'Na mesa ou no colo, com o braço relaxado.',
                          'On a table or your lap, with your arm relaxed.',
                        ),
                      ),
                      (
                        heartText(
                          context,
                          'Mantenha contato com o sensor',
                          'Keep contact with the sensor',
                        ),
                        heartText(
                          context,
                          'Use a pulseira firme, sem apertar.',
                          'Wear the band securely, without overtightening.',
                        ),
                      ),
                      (
                        heartText(
                          context,
                          'Durante a leitura',
                          'During the recording',
                        ),
                        contactInstruction,
                      ),
                      (
                        heartText(
                          context,
                          'Fique parado e sem falar',
                          'Stay still and quiet',
                        ),
                        heartText(
                          context,
                          'Assim a leitura sai mais limpa.',
                          'This helps produce a cleaner recording.',
                        ),
                      ),
                    ])
                      AppHealthRow(label: row.$1, subtitle: row.$2),
                    const SizedBox(height: 12),
                    if (!widget.demo)
                      Text(
                        heartText(
                          context,
                          'A BYND ONE registra um sinal do pulso. O relatório identifica o tipo de sinal quando confirmado pela pulseira. A análise de ritmo cardíaco está indisponível neste dispositivo.',
                          'BYND ONE records a pulse signal. The report identifies the signal type when confirmed by the band. Heart rhythm analysis is unavailable on this device.',
                        ),
                        style: AppHeartStyle.body,
                      ),
                    if (c?.errorCode != null) ...[
                      const SizedBox(height: 18),
                      AppNotice(
                        kind: AppNoticeKind.error,
                        message: switch (c!.errorCode) {
                          'weak_signal' =>
                            '${heartText(context, 'Sinal fraco, tente novamente.', 'Weak signal, try again.')} $contactInstruction',
                          'mixed_waveform' => heartText(
                            context,
                            'O tipo de sinal mudou durante a leitura. Faça um novo registro.',
                            'The signal type changed during the recording. Start a new recording.',
                          ),
                          'no_waveform' => heartText(
                            context,
                            'A pulseira não enviou o sinal. Verifique a conexão Bluetooth e tente novamente.',
                            'The band did not send a signal. Check the Bluetooth connection and try again.',
                          ),
                          _ => heartText(
                            context,
                            'Não recebemos uma leitura completa. Verifique a conexão e o contato com o sensor e tente novamente.',
                            'A complete recording was not received. Check the connection and sensor contact, then retry.',
                          ),
                        },
                      ),
                    ],
                    if (!_gateway.supported) ...[
                      const SizedBox(height: 18),
                      Text(
                        heartText(
                          context,
                          'A medição da pulseira está disponível no aplicativo Android. Neste dispositivo você pode consultar seus registros.',
                          'Band measurement is available in the Android app. You can view stored recordings on this device.',
                        ),
                        style: AppHeartStyle.caption,
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
          AppSheetSaveButton(
            label: heartText(
              context,
              status == HeartRecordingStatus.saveFailed
                  ? 'Salvar novamente'
                  : measuring
                  ? 'Cancelar'
                  : 'Começar',
              status == HeartRecordingStatus.saveFailed
                  ? 'Retry saving'
                  : measuring
                  ? 'Cancel'
                  : 'Start',
            ),
            loading: status == HeartRecordingStatus.saving,
            onPressed: status == HeartRecordingStatus.saving
                ? null
                : status == HeartRecordingStatus.saveFailed
                ? () => c!.save()
                : measuring
                ? _close
                : _gateway.supported
                ? _start
                : null,
          ),
        ],
      ),
    );
  }
}
