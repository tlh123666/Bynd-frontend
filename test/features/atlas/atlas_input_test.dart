import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/atlas/application/atlas_scope.dart';
import 'package:new_jcvital/features/atlas/data/atlas_attachment_picker.dart';
import 'package:new_jcvital/features/atlas/data/atlas_repository.dart';
import 'package:new_jcvital/features/atlas/data/models/attachment.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/atlas_chat_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

http.Response _json(Object data) =>
    http.Response(jsonEncode({'code': 200, 'data': data}), 200);

Future<void> _mount(
  WidgetTester tester,
  AtlasRepository repository,
  AtlasChatPage page,
) async {
  addTearDown(repository.dispose);
  await tester.pumpWidget(
    AtlasScope(
      repository: repository,
      child: MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: page,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

AtlasRepository _repository(
  Future<http.Response> Function(http.Request) call,
) => AtlasRepository(
  ApiClient(
    baseUrl: Uri.parse('https://example.test/api/v1'),
    tokenProvider: () async => 'fixture-token',
    client: MockClient(call),
  ),
);

void main() {
  testWidgets(
    'recognised speech becomes an editable draft without posting a message',
    (tester) async {
      const channel = MethodChannel('plugin.csdcorp.com/speech_to_text');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return switch (call.method) {
          'initialize' || 'listen' => true,
          'locales' => ['en_US:English', 'pt_BR:Português'],
          _ => null,
        };
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      var posted = false;
      await _mount(
        tester,
        _repository((req) async {
          posted |= req.method == 'POST';
          return _json({'items': []});
        }),
        const AtlasChatPage(),
      );
      await tester.tap(find.byTooltip('Ditar pergunta'));
      await tester.pumpAndSettle();
      expect(
        calls
            .singleWhere((call) => call.method == 'listen')
            .arguments['localeId'],
        'pt_BR',
      );

      Future<void> speechEvent(String method, String argument) async {
        await messenger.handlePlatformMessage(
          channel.name,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall(method, argument),
          ),
          (_) {},
        );
        await tester.pump();
      }

      await speechEvent('notifyStatus', 'listening');
      await speechEvent(
        'textRecognition',
        jsonEncode({
          'alternates': [
            {'recognizedWords': 'Como dormi esta noite?', 'confidence': 0.9},
          ],
          'resultType': 2,
        }),
      );
      await speechEvent('notifyStatus', 'done');
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, 'Como dormi esta noite?');
      expect(field.readOnly, isFalse);
      expect(posted, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'PDF can be previewed and retried after a network error with the same request key',
    (tester) async {
      final requests = <Map<String, dynamic>>[];
      final bytes = Uint8List.fromList(ascii.encode('%PDF-1.7\n%%EOF'));
      final file = AtlasDraftAttachment(
        AtlasAttachment(
          name: 'report.pdf',
          mediaType: 'application/pdf',
          sizeBytes: bytes.length,
        ),
        bytes,
      );
      final repo = _repository((req) async {
        if (req.url.path.endsWith('/capabilities')) {
          return _json({
            'features': {'pdfAttachments': true},
          });
        }
        if (req.method != 'POST') return _json({'items': []});
        if (req.url.path.endsWith('/conversations')) {
          return _json({'id': 'conversation-test'});
        }
        requests.add(jsonDecode(req.body) as Map<String, dynamic>);
        if (requests.length == 1) return http.Response('{}', 503);
        return http.Response(
          'event: done\ndata: {"conversationId":"conversation-test","message":{"id":"reply","content":"Li o documento."}}\n\n',
          200,
        );
      });
      await _mount(
        tester,
        repo,
        AtlasChatPage(
          pickAttachment: (source) async {
            expect(source, AtlasAttachmentSource.pdf);
            return file;
          },
        ),
      );
      await tester.tap(find.byTooltip('Anexos e conversas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enviar exame (PDF)'));
      await tester.pumpAndSettle();
      expect(find.text('report.pdf'), findsOneWidget);
      expect(requests, isEmpty);
      await tester.tap(find.byTooltip('Enviar mensagem'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(requests, hasLength(1));
      expect(
        find.text('Não foi possível concluir. Tente novamente.'),
        findsOneWidget,
      );
      expect(find.byTooltip('Remover anexo'), findsOneWidget);
      await tester.tap(find.byTooltip('Enviar mensagem'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(requests, hasLength(2));
      expect(requests[1]['clientRequestId'], requests[0]['clientRequestId']);
      expect(requests[1]['attachment'], {
        'name': 'report.pdf',
        'data': base64Encode(bytes),
      });
      expect(find.byTooltip('Remover anexo'), findsNothing);
      expect(find.text('Li o documento.'), findsOneWidget);
      expect(find.text('report.pdf'), findsOneWidget);
    },
  );
}
