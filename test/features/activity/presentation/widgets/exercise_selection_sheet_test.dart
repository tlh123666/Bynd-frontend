import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/core/auth/auth_token_store.dart';
import 'package:new_jcvital/design_system/theme/app_theme.dart';
import 'package:new_jcvital/features/activity/presentation/models/exercise_catalog_item.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/exercise_selection_sheet.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/exercise_detail_sheet.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/exercise_anatomy.dart';
import 'package:new_jcvital/features/activity/presentation/models/exercise_anatomy_assets.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthTokenStore.instance.clear();
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = const StringCodec().decodeMessage(message!);
          if (key == null) return null;
          final asset = File(key);
          if (!asset.existsSync()) return null;
          final bytes = await asset.readAsBytes();
          return ByteData.sublistView(Uint8List.fromList(bytes));
        });
  });

  tearDown(() {
    AuthTokenStore.instance.clear();
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', null);
  });

  testWidgets('资源请求失败时目录仍可加载且与原型数据一致', (tester) async {
    SharedPreferences.setMockInitialValues({});
    var assetRequests = 0;
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (message) async {
        final key = const StringCodec().decodeMessage(message!);
        if (key != 'assets/data/exercise_catalog.json') return null;
        assetRequests++;
        final bytes = File(key!).readAsBytesSync();
        return ByteData.sublistView(Uint8List.fromList(bytes));
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'flutter/assets',
        null,
      ),
    );
    final loaded = await tester.runAsync(ExerciseCatalogItem.load);
    expect(loaded, isNotNull);
    final items = loaded!;
    final source =
        jsonDecode(File('assets/data/exercise_catalog.json').readAsStringSync())
            as List<dynamic>;
    expect(items, hasLength(218));
    expect(assetRequests, 1);
    expect(items.map((e) => e.id).toSet(), hasLength(218));
    for (var index = 0; index < source.length; index++) {
      final row = source[index] as Map<String, dynamic>;
      expect(items[index].id, row['id']);
      expect(items[index].name, row['name']);
      expect(items[index].muscles, row['muscles']);
      expect(items[index].equipment, row['equipment']);
      expect(items[index].group, row['group']);
      expect(items[index].tip, row['tip']);
      expect(items[index].level, row['level']);
      expect(items[index].unit, row['unit']);
      expect(items[index].bodyweight, row['bodyweight']);
    }
    final firstPage = await tester.runAsync(
      () => ExerciseCatalogItem.loadPage(pageSize: 10),
    );
    expect(firstPage, isNotNull);
    expect(firstPage!.items, hasLength(10));
    expect(firstPage.total, 218);
    expect(firstPage.groups.first, 'Peito');
    expect(firstPage.nextCursor, isNotNull);
    final secondPage = await tester.runAsync(
      () => ExerciseCatalogItem.loadPage(
        pageSize: 10,
        cursor: firstPage.nextCursor,
      ),
    );
    expect(secondPage, isNotNull);
    expect(secondPage!.items, hasLength(10));
    expect(secondPage.items.first.id, isNot(firstPage.items.first.id));
  });
  test('动作目录解析接口返回的图示地址', () {
    final item = ExerciseCatalogItem.fromJson({
      'id': 'supino',
      'name': 'Supino reto com barra',
      'iconKey': 'supino',
      'iconUrl': '/exercise-catalog/supino/image',
      'muscles': ['Peito'],
      'equipment': 'Barra',
      'group': 'Peito',
      'tip': 'Teste',
      'level': 'Iniciante',
      'unit': 'reps',
      'bodyweight': false,
    });
    expect(item.iconKey, 'supino');
    expect(item.iconUrl, '/exercise-catalog/supino/image');
  });
  testWidgets('目录按肌肉、器械和不带重音的搜索过滤并支持多选', (tester) async {
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    List<ExerciseCatalogItem>? result;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  result = await ExerciseSelectionSheet.show(context),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('218 exercícios'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'supino inclinado');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.pump();
    expect(find.text('Supino inclinado com barra'), findsOneWidget);
    await tester.tap(find.text('Supino inclinado com barra'));
    await tester.enterText(find.byType(TextField), 'triceps');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.pump();
    expect(find.text('Adicionar (1)'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'nenhum-exercicio-xyz');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.pump();
    expect(find.text('Nenhum exercício encontrado.'), findsOneWidget);
    await tester.tap(find.text('Adicionar (1)'));
    await tester.pumpAndSettle();
    expect(result?.single.id, 'supino-incl-barra');
    expect(tester.takeException(), isNull);
  });
  testWidgets('选择标记位于右侧，动作按点选顺序加入', (tester) async {
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    List<ExerciseCatalogItem>? result;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  result = await ExerciseSelectionSheet.show(context),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    final firstRow = find
        .ancestor(
          of: find.text('Supino reto com barra'),
          matching: find.byType(Row),
        )
        .first;
    final anatomy = find.descendant(
      of: firstRow,
      matching: find.byType(ExerciseAnatomy),
    );
    final check = find.descendant(
      of: firstRow,
      matching: find.byIcon(Icons.circle_outlined),
    );
    expect(
      tester.getCenter(anatomy).dx,
      lessThan(tester.getCenter(find.text('Supino reto com barra')).dx),
    );
    expect(
      tester.getCenter(check).dx,
      greaterThan(tester.getCenter(find.text('Supino reto com barra')).dx),
    );
    await tester.tap(find.text('Supino inclinado com barra'));
    await tester.tap(find.text('Supino reto com barra'));
    await tester.pumpAndSettle();
    expect(find.text('Adicionar (2)'), findsOneWidget);
    await tester.tap(find.text('Adicionar (2)'));
    await tester.pumpAndSettle();
    expect(result?.map((e) => e.id).toList(), ['supino-incl-barra', 'supino']);
    expect(tester.takeException(), isNull);
  });
  testWidgets('确认时保留尚未分页加载的已有动作', (tester) async {
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final catalog = await ExerciseCatalogItem.load();
    final initial = catalog[100];
    List<ExerciseCatalogItem>? result;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await ExerciseSelectionSheet.show(
                context,
                initialIds: {initial.id},
                initialItems: [initial],
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text(initial.name), findsNothing);
    await tester.tap(find.text('Adicionar (1)'));
    await tester.pumpAndSettle();
    expect(result?.map((item) => item.id), contains(initial.id));
    expect(tester.takeException(), isNull);
  });
  testWidgets('再次选择时可以取消最后一项并确认清空', (tester) async {
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    List<ExerciseCatalogItem>? result;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await ExerciseSelectionSheet.show(
                context,
                initialIds: {'supino'},
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supino reto com barra'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Confirmar'))
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    expect(result, isEmpty);
    expect(tester.takeException(), isNull);
  });
  testWidgets('动作缩略图独立打开详情，未选时可标记，已选时不重复显示按钮', (tester) async {
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ExerciseSelectionSheet.show(context),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.bySemanticsLabel('Como fazer: Supino reto com barra'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ExerciseDetailSheet), findsOneWidget);
    expect(find.text('Marcar para adicionar'), findsOneWidget);
    expect(
      find.text('Escápulas juntas, barra desce até o meio do peito.'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Animação não disponível para este exercício.'),
      findsOneWidget,
    );
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.text('Marque os exercícios'), findsOneWidget);
    await tester.tap(
      find.bySemanticsLabel('Como fazer: Supino reto com barra'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Marcar para adicionar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ExerciseDetailSheet), findsNothing);
    await tester.pump();
    expect(find.text('Adicionar (1)'), findsOneWidget);
    await tester.tap(
      find.bySemanticsLabel('Como fazer: Supino reto com barra'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ExerciseDetailSheet), findsOneWidget);
    expect(find.text('Marcar para adicionar'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Adicionar (1)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('动作说明与目录中的动作 ID 匹配', () async {
    final catalog = await ExerciseCatalogItem.load();
    final ids = catalog.map((item) => item.id).toSet();
    expect(exerciseAnatomyLegends, hasLength(181));
    for (final id in exerciseAnatomyLegends.keys) {
      expect(ids, contains(id));
    }
  });
  testWidgets('减少动态效果时使用静态动作，已选择的详情不显示添加按钮', (tester) async {
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    AuthTokenStore.instance.setAccessToken('test-token');
    const exercise = ExerciseCatalogItem(
      id: 'supino',
      name: 'Supino reto com barra',
      iconKey: 'supino',
      iconUrl: '/exercise-catalog/supino/image',
      muscles: ['Peito'],
      equipment: 'barra',
      group: 'Peito',
      tip: 'Teste',
      level: 'Iniciante',
      unit: 'reps',
      bodyweight: false,
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: ExerciseDetailSheet(exercise: exercise, selected: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final still = tester.widget<Image>(
      find.byKey(
        const ValueKey<String>('anatomy-supino-still'),
        skipOffstage: false,
      ),
    );
    expect(still.image, isA<NetworkImage>());
    expect(
      Uri.parse((still.image as NetworkImage).url).queryParameters['variant'],
      'still-hd',
    );
    expect(find.text('Marcar para adicionar'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('原型未提供人体模型时显示回退并保留添加入口', (tester) async {
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final item = (await ExerciseCatalogItem.load()).firstWhere(
      (item) => !exerciseAnatomyLegends.containsKey(item.id),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ExerciseDetailSheet(exercise: item, selected: false),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Animação não disponível para este exercício.'),
      findsOneWidget,
    );
    expect(find.text('Marcar para adicionar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('远端动作图片按视图选择变体并携带鉴权信息', (tester) async {
    final items = await ExerciseCatalogItem.load();
    final alias = items.firstWhere((item) => item.id == 'flexao-diamante');
    AuthTokenStore.instance.setAccessToken('test-token');
    final remote = ExerciseCatalogItem(
      id: alias.id,
      name: alias.name,
      iconKey: alias.iconKey,
      iconUrl: '/exercise-catalog/${alias.id}/image',
      muscles: alias.muscles,
      equipment: alias.equipment,
      group: alias.group,
      tip: alias.tip,
      level: alias.level,
      unit: alias.unit,
      bodyweight: alias.bodyweight,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ExerciseAnatomy(exercise: remote, size: 40)),
      ),
    );
    await tester.pump();
    final image = tester.widget<Image>(
      find.byKey(const ValueKey<String>('anatomy-flexao-diamante-still')),
    );
    final provider = image.image as NetworkImage;
    expect(
      Uri.parse(provider.url).path,
      endsWith('/exercise-catalog/flexao-diamante/image'),
    );
    expect(Uri.parse(provider.url).queryParameters['variant'], 'thumbnail');
    expect(provider.headers?['Authorization'], 'Bearer test-token');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExerciseAnatomy(exercise: remote, animate: true, size: 40),
        ),
      ),
    );
    await tester.pump();
    final motion = tester.widget<Image>(
      find.byKey(const ValueKey<String>('anatomy-flexao-diamante-motion')),
    );
    expect(
      Uri.parse((motion.image as NetworkImage).url).queryParameters['variant'],
      'motion-hd',
    );
    expect(tester.takeException(), isNull);
  });
  for (final viewportWidth in [320.0, 400.0]) {
    testWidgets('分类选中前后居中且不跳动（$viewportWidth px）', (tester) async {
      tester.view.physicalSize = Size(viewportWidth, 804);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('pt', 'BR'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => ExerciseSelectionSheet.show(context),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      Finder chip(String label) => find.ancestor(
        of: find.text(label),
        matching: find.byType(ChoiceChip),
      );
      void expectCentered(String label) {
        final chipRect = tester.getRect(chip(label));
        final textRect = tester.getRect(
          find.descendant(of: chip(label), matching: find.text(label)),
        );
        expect((chipRect.center.dx - textRect.center.dx).abs(), lessThan(1));
        expect(chipRect.height, closeTo(34, 0.1));
        expect(tester.widget<ChoiceChip>(chip(label)).showCheckmark, isFalse);
      }

      expectCentered('Todos');
      await tester.tap(find.text('Supino reto com barra'));
      await tester.pumpAndSettle();
      expect(find.text('Adicionar (1)'), findsOneWidget);
      final widthBefore = tester.getSize(chip('Peito')).width;
      await tester.tap(find.text('Peito'));
      await tester.pumpAndSettle();
      await tester.pump();
      expectCentered('Peito');
      expect(tester.getSize(chip('Peito')).width, closeTo(widthBefore, 0.1));
      expect(tester.widget<ChoiceChip>(chip('Peito')).selected, isTrue);
      expect(tester.widget<ChoiceChip>(chip('Todos')).selected, isFalse);
      expect(find.text('218 exercícios'), findsNothing);
      expect(find.text('Adicionar (1)'), findsOneWidget);
      await tester.tap(find.text('Todos'));
      await tester.pumpAndSettle();
      await tester.pump();
      expectCentered('Todos');
      expect(find.text('218 exercícios'), findsOneWidget);
      expect(find.text('Adicionar (1)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
