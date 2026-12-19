import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show ImageFilter, ImageByteFormat;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart' show ImagePicker, ImageSource;
import '../../../design_system/design_system.dart';
import '../data/remote_community_repository.dart';
import '../domain/community_models.dart';
import '../domain/community_story.dart';
import 'community_avatar.dart';
import 'story_visual.dart';

class CommunityStoryCapture extends StatefulWidget {
  const CommunityStoryCapture({
    super.key,
    required this.repository,
    required this.groups,
    this.messageGroupId,
    this.replyToMessageId,
  });
  final RemoteCommunityRepository repository;
  final List<CommunityGroup> groups;
  final String? messageGroupId, replyToMessageId;
  @override
  State<CommunityStoryCapture> createState() => _CommunityStoryCaptureState();
}

class _CommunityStoryCaptureState extends State<CommunityStoryCapture>
    with WidgetsBindingObserver {
  CameraController? _camera;
  List<CameraDescription> _cameras = [];
  Map<String, dynamic> _snapshot = {};
  bool _initializing = false,
      _taking = false,
      _flash = false,
      _moment = false,
      _foreground = true;
  int _epoch = 0;
  String? _cameraError, _metricsError;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_initialize());
    unawaited(_context());
  }

  Future<void> _context() async {
    try {
      final data = await widget.repository.storyContext();
      if (mounted) setState(() => _snapshot = data);
    } catch (_) {
      if (mounted) {
        setState(
          () => _metricsError =
              'Não foi possível carregar seus números. Você pode compartilhar uma foto.',
        );
      }
    }
  }

  Future<void> _initialize({bool flip = false}) async {
    if (_initializing) return;
    final epoch = ++_epoch;
    setState(() => _initializing = true);
    CameraController? pending;
    try {
      final current = _camera?.description;
      await _camera?.dispose();
      _camera = null;
      if (_cameras.isEmpty) _cameras = await availableCameras();
      if (!mounted || epoch != _epoch || !_foreground) return;
      if (_cameras.isEmpty) throw StateError('No camera');
      final desired = flip && current != null
          ? (current.lensDirection == CameraLensDirection.front
                ? CameraLensDirection.back
                : CameraLensDirection.front)
          : current?.lensDirection ?? CameraLensDirection.back;
      final description = _cameras.firstWhere(
        (c) => c.lensDirection == desired,
        orElse: () => _cameras.first,
      );
      final controller = CameraController(
        description,
        ResolutionPreset.high,
        enableAudio: false,
      );
      pending = controller;
      await controller.initialize();
      if (!mounted || epoch != _epoch || !_foreground) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _cameraError = null;
        _flash = false;
      });
    } catch (_) {
      if (pending != null && pending != _camera) {
        await pending.dispose().catchError((_) {});
      }
      if (mounted) {
        setState(
          () =>
              _cameraError = 'Permita a câmera ou escolha uma foto da galeria.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _initializing = false);
        if (epoch != _epoch && _foreground && _camera == null) {
          unawaited(_initialize());
        }
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      _epoch++;
      final camera = _camera;
      _camera = null;
      unawaited(camera?.dispose().catchError((_) {}));
    } else if (mounted) {
      unawaited(_initialize());
    }
  }

  @override
  void dispose() {
    _epoch++;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_camera?.dispose().catchError((_) {}));
    super.dispose();
  }

  Future<void> _share(Uint8List? photo, {bool photoOnly = false}) async {
    if (!mounted) return;
    try {
      await _camera?.setFlashMode(FlashMode.off);
      await _camera?.pausePreview();
      if (mounted) setState(() => _flash = false);
    } catch (_) {}
    if (!mounted) return;
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CommunityStoryComposer(
          repository: widget.repository,
          groups: widget.groups,
          messageGroupId: widget.messageGroupId,
          replyToMessageId: widget.replyToMessageId,
          snapshot: _snapshot,
          photoBytes: photo,
          photoOnly: photoOnly,
        ),
      ),
    );
    if (!mounted) return;
    if (result == true) {
      Navigator.pop(context, true);
    } else {
      try {
        await _camera?.resumePreview();
      } catch (_) {}
    }
  }

  Future<void> _take() async {
    if (_taking || _camera == null) return;
    setState(() => _taking = true);
    try {
      final photo = await _camera!.takePicture();
      final bytes = await photo.readAsBytes();
      if (mounted) await _share(bytes, photoOnly: _moment);
    } catch (error) {
      if (mounted) {
        AppNotice.error(
          context,
          'Não foi possível tirar a foto. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => _taking = false);
    }
  }

  Future<void> _gallery() async {
    if (_taking) return;
    setState(() => _taking = true);
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 2560,
        imageQuality: 88,
        requestFullMetadata: false,
      );
      if (photo != null && mounted) {
        await _share(await photo.readAsBytes(), photoOnly: _moment);
      }
    } catch (error) {
      if (mounted) AppNotice.error(context, 'Não foi possível abrir a foto.');
    } finally {
      if (mounted) setState(() => _taking = false);
    }
  }

  Future<void> _toggleFlash() async {
    final camera = _camera;
    if (camera == null) return;
    try {
      await camera.setFlashMode(_flash ? FlashMode.off : FlashMode.torch);
      if (mounted) setState(() => _flash = !_flash);
    } catch (_) {
      if (mounted) AppNotice.error(context, 'Flash indisponível nesta câmera.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom,
        top = MediaQuery.paddingOf(context).top;
    final camera = _camera;
    final steps = _snapshot['steps'] as num?;
    return Scaffold(
      backgroundColor: const Color(0xFF07090B),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            bottom: 180 + bottom,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(32),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (camera != null && camera.value.isInitialized)
                    LayoutBuilder(
                      builder: (context, c) {
                        final size = camera.value.previewSize!;
                        return FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: size.height,
                            height: size.width,
                            child: CameraPreview(camera),
                          ),
                        );
                      },
                    )
                  else
                    Center(
                      child: _initializing
                          ? const AppLoadingIndicator()
                          : Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.camera_alt_outlined,
                                    size: 38,
                                    color: storyMuted,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _cameraError ?? 'Preparando câmera',
                                    textAlign: TextAlign.center,
                                    style: storyFont(15, color: storyMuted),
                                  ),
                                  TextButton(
                                    onPressed: _initialize,
                                    child: const Text('Tentar novamente'),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0, .3, .7, 1],
                          colors: [
                            Color(0x55000000),
                            Colors.transparent,
                            Colors.transparent,
                            Color(0x77000000),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    top: top + 8,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          tooltip: 'Fechar',
                          onPressed: () => Navigator.maybePop(context),
                          icon: const Icon(
                            Icons.close,
                            color: storyWhite,
                            size: 22,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Flash',
                          onPressed: _toggleFlash,
                          icon: Icon(
                            _flash ? Icons.flash_on : Icons.flash_off,
                            color: storyWhite,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 84,
                    child: Center(
                      child: OutlinedButton.icon(
                        key: const Key('story-add-reading'),
                        onPressed: () => _share(null),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xB20C1116),
                          foregroundColor: storyWhite,
                          side: const BorderSide(color: Color(0x12FFFFFF)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 13,
                          ),
                        ),
                        icon: const Icon(
                          Icons.directions_walk_outlined,
                          size: 16,
                        ),
                        label: Text(
                          steps == null
                              ? 'Adicionar um momento do dia'
                              : 'Adicionar seus ${storyNumber(steps)} passos de hoje',
                          style: storyFont(13),
                        ),
                      ),
                    ),
                  ),
                  if (_metricsError != null)
                    Positioned(
                      left: 24,
                      right: 24,
                      bottom: 142,
                      child: Text(
                        _metricsError!,
                        textAlign: TextAlign.center,
                        style: storyFont(12, color: storyMuted),
                      ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 18,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () => setState(() => _moment = false),
                          child: Text(
                            'FOTO',
                            style: storyFont(
                              12,
                              color: _moment
                                  ? const Color(0x66FFFFFF)
                                  : storyWhite,
                            ).copyWith(letterSpacing: 1),
                          ),
                        ),
                        const SizedBox(width: 12),
                        TextButton(
                          onPressed: () => setState(() => _moment = true),
                          child: Text(
                            'MOMENTO DO DIA',
                            style: storyFont(
                              12,
                              color: _moment
                                  ? storyWhite
                                  : const Color(0x66FFFFFF),
                            ).copyWith(letterSpacing: 1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 34,
            right: 34,
            bottom: bottom,
            height: 180,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  key: const Key('story-gallery'),
                  tooltip: 'Galeria',
                  onPressed: _gallery,
                  style: IconButton.styleFrom(
                    side: const BorderSide(color: Color(0x55FFFFFF)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(
                    Icons.photo_library_outlined,
                    color: storyWhite,
                  ),
                ),
                GestureDetector(
                  key: const Key('story-shutter'),
                  onTap: _take,
                  child: Container(
                    width: 76,
                    height: 76,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: storyWhite, width: 4),
                    ),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: storyWhite,
                        shape: BoxShape.circle,
                      ),
                      child: _taking
                          ? const Center(
                              child: AppLoadingIndicator(
                                size: 22,
                                showLabel: false,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Virar câmera',
                  onPressed: () => _initialize(flip: true),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0x14FFFFFF),
                  ),
                  icon: const Icon(
                    Icons.cameraswitch_outlined,
                    color: storyWhite,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CommunityStoryComposer extends StatefulWidget {
  const CommunityStoryComposer({
    super.key,
    required this.repository,
    required this.groups,
    this.messageGroupId,
    this.replyToMessageId,
    required this.snapshot,
    this.photoBytes,
    this.photoOnly = false,
  });
  final RemoteCommunityRepository repository;
  final List<CommunityGroup> groups;
  final String? messageGroupId, replyToMessageId;
  final Map<String, dynamic> snapshot;
  final Uint8List? photoBytes;
  final bool photoOnly;
  @override
  State<CommunityStoryComposer> createState() => _CommunityStoryComposerState();
}

class _CommunityStoryComposerState extends State<CommunityStoryComposer>
    with SingleTickerProviderStateMixin {
  final _caption = TextEditingController();
  final _previewKeys = <int, GlobalKey>{};
  final _pages = PageController();
  final _groups = <String>{};
  late final _animate = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();
  late final List<(String, String)> _templates;
  int _template = 0;
  bool _removeBackground = false, _sending = false;
  String? _error, _lastSpec;
  String _requestId = '';
  @override
  void initState() {
    super.initState();
    _groups.addAll(widget.groups.take(2).map((g) => g.id));
    _templates = [
      if (!widget.photoOnly && widget.snapshot['steps'] != null) ...[
        ('steps', 'number'),
        if ((widget.snapshot['stepGoal'] as num? ?? 0) > 0) ('steps', 'ring'),
        ('steps', 'week'),
      ],
      if (!widget.photoOnly && widget.snapshot['sleepMinutes'] != null)
        ('sleep', 'sleep'),
      if (widget.photoBytes != null) ('photo', 'photo'),
    ];
    if (_templates.isEmpty) _templates.add(('photo', 'photo'));
  }

  @override
  void dispose() {
    _caption.dispose();
    _pages.dispose();
    _animate.dispose();
    super.dispose();
  }

  CommunityStory _draft(int index) => CommunityStory(
    id: 'draft',
    authorUserId: '',
    authorName: '',
    groupId: '',
    groupName: '',
    kind: _templates[index].$1,
    template: _templates[index].$2,
    payload: widget.snapshot,
    caption: _caption.text,
    removeBackground: _removeBackground && _templates[index].$1 != 'photo',
    createdAt: DateTime.now(),
    expiresAt: DateTime.now().add(const Duration(hours: 24)),
  );
  Future<void> _editCaption() async {
    await AppFrostedModalSheet.show<void>(
      context,
      waitForExit: true,
      constrainContentHeight: true,
      builder: (c) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.messageGroupId == null
                  ? 'Legenda do story'
                  : 'Legenda da foto',
              style: storyFont(18),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('story-caption'),
              controller: _caption,
              autofocus: true,
              maxLength: 280,
              maxLines: 3,
              style: storyFont(16),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Concluir'),
            ),
          ],
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _publish() async {
    if (_sending || _groups.isEmpty) return;
    final template = _templates[_template];
    if (template.$1 == 'photo' && widget.photoBytes == null) {
      setState(
        () => _error = 'Escolha uma foto ou aguarde os seus números de hoje.',
      );
      return;
    }
    final ids = _groups.toList()..sort();
    final spec = {
      'kind': template.$1,
      'template': template.$2,
      'caption': _caption.text.trim(),
      'groupIds': ids,
      'removeBackground': _removeBackground && template.$1 != 'photo',
    };
    final signature = jsonEncode(spec);
    if (signature != _lastSpec) {
      _requestId = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
      _lastSpec = signature;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      if (widget.messageGroupId != null) {
        if (widget.photoBytes != null) {
          await precacheImage(MemoryImage(widget.photoBytes!), context);
        }
        await _animate.animateTo(
          1,
          duration: const Duration(milliseconds: 200),
        );
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
        final boundary =
            _previewKeys[_template]?.currentContext?.findRenderObject()
                as RenderRepaintBoundary?;
        if (boundary == null || boundary.debugNeedsPaint) {
          throw StateError('Aguarde a imagem terminar de carregar.');
        }
        final image = await boundary.toImage(pixelRatio: 3);
        final encoded = await image.toByteData(format: ImageByteFormat.png);
        image.dispose();
        if (encoded == null) {
          throw StateError('Não foi possível preparar a foto.');
        }
        await widget.repository.sendPhotoMessage(
          widget.messageGroupId!,
          encoded.buffer.asUint8List(),
          clientRequestId: _requestId,
          caption: _caption.text.trim(),
          replyToMessageId: widget.replyToMessageId,
        );
      } else {
        await widget.repository.publishStory(
          {...spec, 'clientRequestId': _requestId},
          photoBytes: _removeBackground && template.$1 != 'photo'
              ? null
              : widget.photoBytes,
        );
      }

      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      PopScope(canPop: !_sending, child: _buildContent(context));

  Widget _buildContent(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom,
        top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: const Color(0xFF080A0D),
      body: Stack(
        children: [
          Positioned.fill(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: widget.photoBytes != null
                  ? Image.memory(widget.photoBytes!, fit: BoxFit.cover)
                  : Image.asset(
                      'assets/images/community/story-track.webp',
                      fit: BoxFit.cover,
                    ),
            ),
          ),
          const Positioned.fill(child: ColoredBox(color: Color(0x99080A0D))),
          Positioned(
            top: top + 8,
            left: 8,
            right: 8,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Voltar',
                  onPressed: _sending
                      ? null
                      : () => Navigator.maybePop(context),
                  icon: const Icon(Icons.chevron_left, color: storyWhite),
                ),
                IconButton(
                  tooltip: 'Fechar',
                  onPressed: _sending
                      ? null
                      : () => Navigator.maybePop(context),
                  icon: const Icon(Icons.close, color: storyWhite),
                ),
              ],
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8 + bottom,
            top: top + 88,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AppFrostedSurface(
                fit: StackFit.loose,
                blurSigma: 14,
                saturation: 1.5,
                tintColor: const Color(0x5714181E),
                borderRadius: BorderRadius.circular(32),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 5,
                          decoration: BoxDecoration(
                            color: const Color(0x47FFFFFF),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.messageGroupId == null
                                  ? 'Novo story · hoje'
                                  : 'Foto do check-in',
                              style: storyFont(13, color: storyMuted),
                            ),
                          ),
                          IconButton(
                            key: const Key('story-edit-caption'),
                            onPressed: _sending ? null : _editCaption,
                            tooltip: 'Adicionar legenda',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 16,
                              color: storyMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 267,
                        child: PageView.builder(
                          key: const Key('story-templates'),
                          controller: _pages,
                          itemCount: _templates.length,
                          onPageChanged: (i) {
                            setState(() => _template = i);
                            _animate.forward(from: 0);
                          },
                          itemBuilder: (context, i) => Center(
                            child: SizedBox(
                              width: 200,
                              height: 267,
                              child: RepaintBoundary(
                                key: _previewKeys.putIfAbsent(
                                  i,
                                  () => GlobalKey(),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: AnimatedBuilder(
                                    animation: _animate,
                                    builder: (_, _) => StoryVisual(
                                      story: _draft(i),
                                      preview: true,
                                      progress: _animate.value,
                                      photoBytes: widget.photoBytes,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _templates.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              height: 6,
                              width: _template == i ? 20 : 6,
                              decoration: BoxDecoration(
                                color: _template == i
                                    ? storyWhite
                                    : const Color(0x55FFFFFF),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x99232934),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0x1AFFFFFF)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Remover o fundo da imagem',
                                    style: storyFont(15),
                                  ),
                                  Text(
                                    'fica só o adesivo, para por sobre outra foto',
                                    style: storyFont(13, color: storyMuted),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              key: const Key('story-remove-background'),
                              value:
                                  _removeBackground &&
                                  _templates[_template].$1 != 'photo',
                              onChanged:
                                  _sending ||
                                      _templates[_template].$1 == 'photo'
                                  ? null
                                  : (value) => setState(
                                      () => _removeBackground = value,
                                    ),
                              activeTrackColor: const Color(0xFF555D67),
                              inactiveTrackColor: const Color(0xFF414750),
                              thumbColor: const WidgetStatePropertyAll(
                                storyWhite,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'ENVIAR PARA',
                        style: storyFont(
                          11,
                          color: const Color(0x80F4F5F7),
                          weight: FontWeight.w500,
                        ).copyWith(letterSpacing: 1.3),
                      ),
                      const SizedBox(height: 12),
                      if (widget.groups.isEmpty)
                        Text(
                          'Entre em um grupo para compartilhar seu story.',
                          style: storyFont(14, color: storyMuted),
                        )
                      else
                        SizedBox(
                          height: 86,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: widget.groups.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (context, i) {
                              final group = widget.groups[i],
                                  selected = _groups.contains(group.id);
                              return GestureDetector(
                                key: ValueKey('story-audience-${group.id}'),
                                onTap: _sending
                                    ? null
                                    : () => setState(
                                        () => selected
                                            ? _groups.remove(group.id)
                                            : _groups.add(group.id),
                                      ),
                                child: SizedBox(
                                  width: 72,
                                  child: Column(
                                    children: [
                                      Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(3),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: selected
                                                    ? storyOrange
                                                    : Colors.transparent,
                                                width: 2,
                                              ),
                                            ),
                                            child: Opacity(
                                              opacity: selected ? 1 : .45,
                                              child: CommunityAvatar(
                                                name: group.name,
                                                avatarUrl: group.avatarUrl,
                                                size: 46,
                                              ),
                                            ),
                                          ),
                                          if (selected)
                                            Positioned(
                                              right: 0,
                                              bottom: 0,
                                              child: Container(
                                                padding: const EdgeInsets.all(
                                                  2,
                                                ),
                                                decoration: const BoxDecoration(
                                                  color: storyOrange,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons.check,
                                                  size: 13,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        group.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: storyFont(
                                          12,
                                          color: selected
                                              ? storyWhite
                                              : const Color(0x66FFFFFF),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: AppNotice(
                            kind: AppNoticeKind.error,
                            message: _error!,
                          ),
                        ),
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const Key('story-publish'),
                        onPressed: _groups.isEmpty || _sending
                            ? null
                            : _publish,
                        style: FilledButton.styleFrom(
                          backgroundColor: storyWhite,
                          foregroundColor: const Color(0xFF14181C),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: _sending
                            ? const AppLoadingIndicator(
                                size: 20,
                                showLabel: false,
                              )
                            : Text(
                                widget.messageGroupId != null
                                    ? 'Enviar no grupo'
                                    : 'Compartilhar em ${_groups.length} ${_groups.length == 1 ? 'grupo' : 'grupos'}',
                                style: storyFont(
                                  13,
                                  color: const Color(0xFF14181C),
                                ),
                              ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.messageGroupId == null
                            ? 'O story fica disponível por 24 horas nos grupos selecionados.'
                            : 'A foto será enviada somente neste grupo.',
                        textAlign: TextAlign.center,
                        style: storyFont(11, color: storyMuted),
                      ),
                    ],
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
