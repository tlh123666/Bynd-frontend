import 'dart:async';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../../../design_system/design_system.dart';
import 'community_style.dart';

class GroupAudioMessage extends StatefulWidget {
  const GroupAudioMessage({
    super.key,
    required this.url,
    required this.durationMs,
  });
  final String url;
  final int durationMs;
  @override
  State<GroupAudioMessage> createState() => _GroupAudioMessageState();
}

class _GroupAudioMessageState extends State<GroupAudioMessage>
    with WidgetsBindingObserver {
  static _GroupAudioMessageState? _active;
  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _state;
  StreamSubscription<Duration>? _positionSubscription;
  bool _loading = false, _playing = false;
  Duration _position = Duration.zero;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(GroupAudioMessage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (Uri.parse(oldWidget.url).path != Uri.parse(widget.url).path &&
        _player != null) {
      unawaited(_reset());
    }
  }

  Future<void> _reset() async {
    await _state?.cancel();
    await _positionSubscription?.cancel();
    await _player?.dispose();
    _player = null;
    if (mounted) {
      setState(() {
        _playing = false;
        _position = Duration.zero;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(_player?.pause());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (identical(_active, this)) _active = null;
    unawaited(_state?.cancel());
    unawaited(_positionSubscription?.cancel());
    unawaited(_player?.dispose());
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      var player = _player;
      if (player == null) {
        player = AudioPlayer();
        _player = player;
        _state = player.playerStateStream.listen((state) {
          if (mounted) {
            setState(
              () => _playing =
                  state.playing &&
                  state.processingState != ProcessingState.completed,
            );
          }
        });
        _positionSubscription = player.positionStream.listen((value) {
          if (mounted) setState(() => _position = value);
        });
        await player.setUrl(widget.url);
      }
      if (!mounted) return;
      if (player.playing &&
          player.processingState != ProcessingState.completed) {
        await player.pause();
      } else {
        if (player.processingState == ProcessingState.completed) {
          await player.seek(Duration.zero);
        }
        if (_active != null && !identical(_active, this)) {
          await _active!._player?.pause();
        }
        _active = this;
        unawaited(
          player.play().catchError((Object error) {
            if (mounted) {
              AppNotice.error(context, 'Não foi possível reproduzir o áudio.');
            }
          }),
        );
      }
    } catch (error) {
      await _reset();
      if (mounted) {
        AppNotice.error(
          context,
          'Não foi possível reproduzir o áudio. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = Duration(milliseconds: widget.durationMs);
    final current = _playing ? _position : total;
    final label =
        '${current.inMinutes}:${(current.inSeconds % 60).toString().padLeft(2, '0')}';
    return SizedBox(
      width: 210,
      child: Row(
        children: [
          IconButton(
            tooltip: _playing ? 'Pausar áudio' : 'Reproduzir áudio',
            onPressed: _toggle,
            icon: _loading
                ? const AppLoadingIndicator(size: 20, showLabel: false)
                : Icon(
                    _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: CommunityStyle.textBright,
                  ),
          ),
          Expanded(
            child: LinearProgressIndicator(
              value: total.inMilliseconds == 0
                  ? 0
                  : (_position.inMilliseconds / total.inMilliseconds).clamp(
                      0,
                      1,
                    ),
              minHeight: 3,
              color: CommunityStyle.textBright,
              backgroundColor: CommunityStyle.strokeStrong,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Urbanist',
              color: CommunityStyle.text72,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
