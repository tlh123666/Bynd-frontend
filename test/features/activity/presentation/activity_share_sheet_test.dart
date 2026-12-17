import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_share_sheet.dart';

/// Wait for the actual PNG/native operation to finish, rather than assuming
/// a fixed encoding time. Timeout still fails if the operation gets stuck.
Future<void> _tapShareAction(WidgetTester tester, Finder target) async {
  final control = find
      .ancestor(of: target, matching: find.byType(InkWell))
      .first;
  expect(tester.widget<InkWell>(control).onTap, isNotNull);
  await tester.tap(target);
  await tester.pump();
  final elapsed = Stopwatch()..start();
  while (target.evaluate().isNotEmpty &&
      tester.widget<InkWell>(control).onTap == null) {
    if (elapsed.elapsed > const Duration(seconds: 10)) {
      fail('Share action did not finish within ten seconds');
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 16)),
    );
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  const channel = MethodChannel('com.bynd.activity/share_image');
  testWidgets(
    'three templates use distance, heart trace and load from the same workout',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ActivityShareSheet(
                data: ActivityShareData.fromSession(context, {
                  'activityName': 'Trilha / caminhada com mochila',
                  'durationMilliseconds': 300000,
                  'distanceMeters': 1000,
                  'load': 52,
                  'heartRateSamples': [
                    {'measuredAt': '2026-01-01T10:00:00Z', 'bpm': 90},
                    {'measuredAt': '2026-01-01T10:00:02Z', 'bpm': 120},
                  ],
                }),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Distância'), findsOneWidget);
      expect(find.text('5:00'), findsOneWidget);
      expect(find.text('Ritmo'), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(-180, 0));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('share-heart-trace')), findsOneWidget);
      expect(find.textContaining('105 bpm'), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(-180, 0));
      await tester.pumpAndSettle();
      expect(find.text('52'), findsOneWidget);
      expect(find.text('MODERADA'), findsOneWidget);
      await tester.tap(find.text('Remover o fundo da imagem'));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('更多应用及 iOS 社交入口把 PNG 交给系统分享接口', (tester) async {
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final temp = Directory.systemTemp.createTempSync('bynd_share_test_');
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    const share = MethodChannel('dev.fluttercommunity.plus/share');
    final createdFiles = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      expect(call.method, anyOf('whatsapp', 'instagram'));
      return 'system_share';
    });
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      paths,
      (_) async => temp.path,
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(share, (
      call,
    ) async {
      expect(call.method, 'share');
      final args = call.arguments as Map;
      expect((args['mimeTypes'] as List).single, 'image/png');
      final path = (args['paths'] as List).single as String;
      createdFiles.add(path);
      expect(File(path).existsSync(), isTrue);
      return 'dev.fluttercommunity.plus/share/dismissed';
    });
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        paths,
        null,
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        share,
        null,
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      );
      for (final path in createdFiles) {
        final file = File(path);
        if (file.existsSync()) file.deleteSync();
        if (file.parent.existsSync()) file.parent.deleteSync();
      }
      if (temp.existsSync()) temp.deleteSync();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivityShareSheet(
            data: ActivityShareData(
              name: 'Corrida',
              date: 'Hoje',
              time: '—',
              duration: '15 s',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Outros'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Mais apps'));
    await _tapShareAction(tester, find.text('Mais apps'));
    await tester.pumpAndSettle();
    await _tapShareAction(tester, find.text('WhatsApp'));
    await tester.pumpAndSettle();
    await _tapShareAction(tester, find.text('Instagram'));
    await tester.pumpAndSettle();
    expect(createdFiles.length, 3);
    expect(tester.takeException(), isNull);
  });
  testWidgets('相册权限拒绝时提示用户，不显示保存成功', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'permission_denied'),
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivityShareSheet(
            data: ActivityShareData(
              name: 'Corrida',
              date: 'Hoje',
              time: '—',
              duration: '15 s',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _tapShareAction(tester, find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Permissão negada. Autorize o acesso às fotos nas configurações.',
      ),
      findsOneWidget,
    );
    expect(find.text('Imagem salva no dispositivo.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('小屏支持模板切换、展开和收起操作区域', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivityShareSheet(
            data: ActivityShareData(
              name: 'Corrida',
              date: 'Hoje',
              time: '10:00–10:05',
              duration: '5 min',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(-180, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<PageView>(find.byType(PageView)).controller!.page, 1);
    await tester.ensureVisible(find.text('Outros'));
    await tester.tap(find.text('Outros'));
    await tester.pumpAndSettle();
    expect(find.text('Mais apps'), findsOneWidget);
    await tester.ensureVisible(find.text('Outros'));
    await tester.tap(find.text('Outros'));
    await tester.pumpAndSettle();
    expect(find.text('Mais apps'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('保存与指定应用入口接收带背景的 PNG', (tester) async {
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final methods = <String>[];
    Uint8List? png;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      methods.add(call.method);
      png = (call.arguments as Map)['png'] as Uint8List;
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivityShareSheet(
            data: ActivityShareData(
              name: 'Corrida',
              date: 'Hoje',
              time: '10:00–10:05',
              duration: '5 min',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final label in ['Instagram', 'WhatsApp', 'Salvar']) {
      await _tapShareAction(tester, find.text(label));
      await tester.pumpAndSettle();
    }
    expect(methods, ['instagram', 'whatsapp', 'save']);
    expect(find.text('Imagem salva no dispositivo.'), findsOneWidget);
    final alpha = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(png!);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, 1080);
      expect(frame.image.height, 1440);
      final pixels = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      final value = pixels!.getUint8((20 * frame.image.width + 20) * 4 + 3);
      frame.image.dispose();
      codec.dispose();
      return value;
    });
    expect(alpha, 255);
    expect(tester.takeException(), isNull);
  });
  testWidgets('真实快照分享导出透明 PNG，且棋盘格不进入图片', (tester) async {
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Uint8List? png;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      expect(call.method, 'copy');
      png = (call.arguments as Map)['png'] as Uint8List;
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivityShareSheet(
            data: ActivityShareData(
              name: 'Corrida',
              date: 'Hoje',
              time: '10:00–10:05',
              duration: '5 min',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Outros'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Copiar imagem'));
    await _tapShareAction(tester, find.text('Copiar imagem'));
    await tester.pumpAndSettle();
    expect(png, isNotNull);
    expect(find.text('Imagem copiada.'), findsOneWidget);
    final alpha = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(png!);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, 1080);
      expect(frame.image.height, 1440);
      final pixels = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      final value = pixels!.getUint8((20 * frame.image.width + 20) * 4 + 3);
      frame.image.dispose();
      codec.dispose();
      return value;
    });
    expect(alpha, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('缺失指标不使用示例值，应用不存在有明确反馈', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'target_missing'),
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivityShareSheet(
            data: ActivityShareData(
              name: 'Corrida',
              date: 'Hoje',
              time: '—',
              duration: '15 s',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('—'), findsWidgets);
    await _tapShareAction(tester, find.text('WhatsApp'));
    await tester.pumpAndSettle();
    expect(
      find.text('Aplicativo não encontrado ou não aceita imagens.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
