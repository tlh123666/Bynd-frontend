import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/data/activity_type_directory_service.dart';
import 'package:new_jcvital/features/activity/data/local_activity_session_store.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_saved_session_sheet.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_edit_sheet.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_effort_scale.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_share_sheet.dart';
import '../activity_type_directory_test_support.dart';
import '../fixtures/activity_type_catalog.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    installActivityTypeDirectoryTestLoader();
    ActivityDirectoryStore.instance.applySnapshot(
      await testActivityTypeDirectory(locale: 'pt'),
    );
  });
  tearDown(removeActivityTypeDirectoryTestLoader);

  const strength = {
    'musculacao',
    'crossfit',
    'calistenia',
    'powerlifting',
    'funcional',
    'f45',
    'kettlebell',
    'trx',
    'strongman',
  };
  testWidgets(
    'all catalog entries: share, edit, cancel and confirm deletion',
    (tester) async {
      tester.view.physicalSize = const Size(384, 710);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      expect(ActivityTypeCatalog.all.map((e) => e.id).toSet(), hasLength(140));
      for (final type in ActivityTypeCatalog.all) {
        final id = type.id;
        debugPrint('result actions $id');

        final store = LocalActivitySessionStore(null);
        final session = await store.save({
          'sessionId': 'test-$id',
          'activityId': id,
          'activityName': resolveActivityType(id)!.displayName,
          'startedAt': '2026-01-01T10:00:00Z',
          'endedAt': '2026-01-01T10:05:00Z',
          'durationMilliseconds': 300000,
          'load': 19,
          'avgHeartRate': 111,
          if (type.isTraining) 'effort': 3,
        });
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () =>
                      ActivitySavedSessionSheet.show(context, session),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        Future<void> tap(Finder finder) async {
          if (finder.hitTestable().evaluate().isEmpty) {
            await tester.ensureVisible(finder);
            await tester.pumpAndSettle();
          }
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        Future<void> menu(String label) async {
          await tap(find.bySemanticsLabel('Opções'));
          expect(
            find.text('Adicionar exercícios'),
            strength.contains(id) ? findsWidgets : findsNothing,
          );
          expect(find.text('Salvar como treino'), findsNothing);
          await tap(find.text(label));
        }

        await tap(find.text('Open'));
        expect(tester.takeException(), isNull, reason: 'result $id');
        await menu('Compartilhar');
        expect(tester.takeException(), isNull, reason: 'share $id');
        final share = tester
            .widget<ActivityShareSheet>(find.byType(ActivityShareSheet))
            .data;
        expect(share.name, session['activityName']);
        expect(share.load, '19');
        expect(share.averageHeartRate, '111 bpm');
        Navigator.pop(tester.element(find.byType(ActivityShareSheet)));
        await tester.pumpAndSettle();
        await menu('Editar horário e duração');
        expect(find.byType(ActivityEditSheet), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'edit $id');
        final scale = find.byType(ActivityEffortScale);
        await tester.scrollUntilVisible(
          scale,
          180,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('activity-edit-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        final rect = tester.getRect(scale);
        await tester.tapAt(
          Offset(rect.left + rect.width * .65, rect.center.dy),
        );
        await tester.pumpAndSettle();
        await tap(find.text('Salvar').last);
        expect((await store.load()).single['effort'], 7);
        await menu('Apagar atividade');
        expect(find.text('Apagar atividade?'), findsOneWidget);
        await tap(find.byIcon(Icons.close).last);
        expect(await store.load(), hasLength(1));
        await menu('Apagar atividade');
        await tap(find.text('Apagar'));
        expect(await store.load(), isEmpty);
        expect(find.byType(ActivitySavedSessionSheet), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
