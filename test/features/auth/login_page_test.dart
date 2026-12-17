import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/core/auth/auth_token_store.dart';
import 'package:new_jcvital/core/config/app_config.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/auth/application/login_controller.dart';
import 'package:new_jcvital/features/auth/presentation/legal_document_page.dart';
import 'package:new_jcvital/features/auth/presentation/login_page.dart';
import 'package:new_jcvital/features/device/application/device_scope.dart';
import 'package:new_jcvital/features/home/application/home_controller.dart';
import 'package:new_jcvital/features/home/data/demo_home_repository.dart';
import 'package:new_jcvital/features/home/home_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';
import 'package:new_jcvital/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/auth_fakes.dart';
import '../home/home_controller_test.dart' show MemoryHomePreferences;

class _LegalAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => rootBundle.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    if (key.startsWith('assets/legal/')) return File(key).readAsStringSync();
    return rootBundle.loadString(key, cache: cache);
  }
}

Future<void> mountLogin(
  WidgetTester tester,
  LoginController flow, {
  Size size = const Size(390, 844),
  double scale = 1,
  Locale locale = const Locale('pt', 'BR'),
  AssetBundle? assetBundle,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final app = MaterialApp(
    theme: AppTheme.dark,
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: LoginPage(controller: flow),
  );
  await tester.pumpWidget(
    assetBundle == null
        ? app
        : DefaultAssetBundle(bundle: assetBundle, child: app),
  );
  await tester.pumpAndSettle();
}

Future<void> acceptLegal(WidgetTester tester) async {
  final consent = find.byKey(const Key('auth-legal-consent'));
  await tester.ensureVisible(consent);
  await tester.pumpAndSettle();
  await tester.tap(consent);
  await tester.pumpAndSettle();
}

Future<void> openEmail(WidgetTester tester) async {
  await acceptLegal(tester);
  await tester.ensureVisible(find.byKey(const Key('auth-email-continue')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('auth-email-continue')));
  await tester.pumpAndSettle();
}

Future<void> sendCode(WidgetTester tester) async {
  await openEmail(tester);
  await tester.enterText(
    find.byKey(const Key('auth-email-field')),
    'person@example.test',
  );
  await tester.tap(find.text('Enviar código'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthTokenStore.instance.clear();
  });
  tearDown(() => AuthTokenStore.instance.clear());
  for (final (locale, termsLabel, policyLabel, termsHeading, policyHeading)
      in const [
        (
          Locale('pt', 'BR'),
          'Termos de Uso',
          'Política de Proteção de Dados',
          'TERMOS E CONDIÇÕES DE USO',
          'POLÍTICA INTERNA DE PROTEÇÃO DE DADOS PESSOAIS',
        ),
        (
          Locale('en'),
          'Terms of Use',
          'Data Protection Policy',
          'TERMS AND CONDITIONS OF USE',
          'INTERNAL PERSONAL DATA PROTECTION POLICY',
        ),
      ]) {
    testWidgets('legal documents open before sign-in ($locale)', (
      tester,
    ) async {
      final h = AuthHarness();
      final flow = LoginController(h.auth);
      addTearDown(() {
        flow.dispose();
        h.dispose();
      });
      await mountLogin(
        tester,
        flow,
        locale: locale,
        assetBundle: _LegalAssetBundle(),
      );
      for (final (label, heading) in [
        (termsLabel, termsHeading),
        (policyLabel, policyHeading),
      ]) {
        final link = find.widgetWithText(TextButton, label);
        expect(link, findsOneWidget);
        await tester.ensureVisible(link);
        await tester.tap(link);
        await tester.pumpAndSettle();
        expect(find.byType(LegalDocumentPage), findsOneWidget);
        expect(find.text(heading), findsOneWidget);
        await tester.tap(
          find.byTooltip(locale.languageCode == 'en' ? 'Back' : 'Voltar'),
        );
        await tester.pumpAndSettle();
      }
      expect(h.requests, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('swiping the landscape keeps email gated by consent', (
    tester,
  ) async {
    final h = AuthHarness();
    final flow = LoginController(h.auth);
    addTearDown(() {
      flow.dispose();
      h.dispose();
    });
    await mountLogin(tester, flow);
    final pages = tester.widget<PageView>(find.byType(PageView)).controller!;
    expect(pages.page, 0);
    await tester.dragFrom(const Offset(300, 180), const Offset(-260, 0));
    await tester.pumpAndSettle();
    expect(pages.page, 1);
    expect(
      tester
          .widget<AppButton>(find.byKey(const Key('auth-email-continue')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('sign-in stays disabled until the legal agreement is checked', (
    tester,
  ) async {
    final google = FakeGoogleIdentity();
    final h = AuthHarness(google: google, apple: FakeAppleIdentity());
    final flow = LoginController(h.auth);
    addTearDown(() {
      flow.dispose();
      h.dispose();
    });
    await mountLogin(tester, flow);
    final email = find.byKey(const Key('auth-email-continue'));
    final apple = find.descendant(
      of: find.byKey(const Key('auth-apple-continue')),
      matching: find.byType(FilledButton),
    );
    final googleButton = find.widgetWithText(
      FilledButton,
      'Continuar com Google',
    );
    expect(tester.widget<AppButton>(email).onPressed, isNull);
    expect(tester.widget<FilledButton>(apple).onPressed, isNull);
    expect(tester.widget<FilledButton>(googleButton).onPressed, isNull);
    await tester.ensureVisible(find.text('Continuar com Google'));
    await tester.tap(find.text('Continuar com Google'));
    await tester.pumpAndSettle();
    expect(h.requests, isEmpty);
    expect(google.requests, 0);
    expect(find.byType(LegalDocumentPage), findsNothing);
    await acceptLegal(tester);
    expect(tester.widget<AppButton>(email).onPressed, isNotNull);
    expect(tester.widget<FilledButton>(apple).onPressed, isNotNull);
    expect(tester.widget<FilledButton>(googleButton).onPressed, isNotNull);
    await acceptLegal(tester);
    expect(tester.widget<AppButton>(email).onPressed, isNull);
    expect(tester.widget<FilledButton>(apple).onPressed, isNull);
    expect(tester.widget<FilledButton>(googleButton).onPressed, isNull);
    expect(tester.takeException(), isNull);
  });
  testWidgets('landing and email modal fit compact screens with large text', (
    tester,
  ) async {
    final h = AuthHarness(google: FakeGoogleIdentity());
    final flow = LoginController(h.auth);
    addTearDown(() {
      flow.dispose();
      h.dispose();
    });
    await mountLogin(tester, flow, size: const Size(320, 640), scale: 1.4);
    await openEmail(tester);
    expect(find.text('Qual é o seu e-mail?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('email form stays usable with a landscape keyboard', (
    tester,
  ) async {
    final h = AuthHarness();
    final flow = LoginController(h.auth);
    addTearDown(() {
      flow.dispose();
      h.dispose();
    });
    await mountLogin(tester, flow, size: const Size(568, 320), scale: 2);
    await openEmail(tester);
    final field = find.byKey(const Key('auth-email-field'));
    await tester.ensureVisible(field);
    await tester.enterText(field, 'person@example.test');
    tester.view.viewInsets = const FakeViewPadding(bottom: 210);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    final submit = find.byKey(const Key('auth-submit'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(submit.hitTestable(), findsOneWidget);
    expect(tester.getRect(submit).bottom, lessThanOrEqualTo(110));
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(h.requests.single.url.path, endsWith('/email/code'));
    expect(find.byKey(const Key('auth-code-field')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    flow.dispose();
  });
  testWidgets('sign-in button labels can wrap at large text sizes', (
    tester,
  ) async {
    final h = AuthHarness(
      google: FakeGoogleIdentity(),
      apple: FakeAppleIdentity(),
    );
    final flow = LoginController(h.auth);
    addTearDown(() {
      flow.dispose();
      h.dispose();
    });
    await mountLogin(tester, flow, size: const Size(320, 568), scale: 2);
    for (final label in [
      'Continuar com Google',
      'Continuar com Apple',
      'Continuar com e-mail',
    ]) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
      expect(paragraph.didExceedMaxLines, isFalse, reason: label);
      expect(
        paragraph.size.height,
        greaterThanOrEqualTo(
          paragraph.getMaxIntrinsicHeight(paragraph.size.width),
        ),
      );
    }
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'email validation and six digit code submit the real API contract',
    (tester) async {
      final h = AuthHarness();
      final flow = LoginController(h.auth);
      addTearDown(() {
        flow.dispose();
        h.dispose();
      });
      await mountLogin(tester, flow);
      await openEmail(tester);
      await tester.enterText(
        find.byKey(const Key('auth-email-field')),
        'invalid',
      );
      await tester.tap(find.text('Enviar código'));
      await tester.pumpAndSettle();
      expect(find.text('Informe um e-mail válido.'), findsOneWidget);
      expect(h.requests, isEmpty);
      await tester.enterText(
        find.byKey(const Key('auth-email-field')),
        'person@example.test',
      );
      await tester.tap(find.text('Enviar código'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('auth-code-field')),
        '123456',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Entrar').last);
      await tester.pumpAndSettle();
      expect(h.auth.isAuthenticated, isTrue);
      expect(jsonDecode(h.requests.last.body), {
        'email': 'person@example.test',
        'code': '123456',
        'consent': false,
      });
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      flow.dispose();
      h.dispose();
    },
  );
  testWidgets(
    'compact code entry accepts pasted digits and allows editing email',
    (tester) async {
      final h = AuthHarness();
      final flow = LoginController(h.auth);
      addTearDown(() {
        flow.dispose();
        h.dispose();
      });
      await mountLogin(tester, flow, size: const Size(320, 640));
      await sendCode(tester);
      final code = find.byKey(const Key('auth-code-field'));
      final submit = find.byKey(const Key('auth-submit'));
      expect(tester.widget<TextField>(code).focusNode!.hasFocus, isTrue);
      expect(tester.widget<AppButton>(submit).onPressed, isNull);
      expect(find.text('Alterar e-mail'), findsOneWidget);
      expect(find.byTooltip('Alterar e-mail'), findsNothing);
      final widths = [
        for (var i = 0; i < 6; i++)
          tester.getSize(find.byKey(ValueKey('auth-digit-$i'))).width,
      ];
      expect(widths.toSet(), hasLength(1));
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.ensureVisible(code);
      await tester.pumpAndSettle();
      final focus = tester.widget<TextField>(code).focusNode!;
      focus.unfocus();
      await tester.pumpAndSettle();
      await tester.tap(code);
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isTrue);
      await tester.enterText(code, '12-34');
      await tester.pump();
      expect(tester.widget<AppButton>(submit).onPressed, isNull);
      await tester.enterText(code, '12 34-567');
      await tester.pump();
      expect(tester.widget<TextField>(code).controller!.text, '123456');
      expect(tester.widget<AppButton>(submit).onPressed, isNotNull);
      expect(
        tester
            .widget<TextButton>(find.byKey(const Key('auth-resend')))
            .onPressed,
        isNull,
      );
      await tester.enterText(code, '12345');
      await tester.pump();
      expect(tester.widget<AppButton>(submit).onPressed, isNull);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(h.requests, hasLength(1));
      final edit = find.byKey(const Key('auth-edit-email'));
      await tester.ensureVisible(edit);
      await tester.pumpAndSettle();
      await tester.tap(edit);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('auth-email-field')), findsOneWidget);
      expect(code, findsNothing);
      expect(h.requests, hasLength(1));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'network failure keeps the code, then retries only verification',
    (tester) async {
      final gate = Completer<void>();
      var sends = 0, checks = 0;
      final h = AuthHarness(
        handler: (request) async {
          if (request.url.path.endsWith('/email/code')) {
            sends++;
            return response({'expiresIn': 600, 'newUser': false});
          }
          if (++checks == 1) {
            await gate.future;
            throw TimeoutException('offline');
          }
          return response(loginTokens().toJson());
        },
      );
      final flow = LoginController(h.auth);
      addTearDown(() {
        flow.dispose();
        h.dispose();
      });
      await mountLogin(tester, flow);
      await sendCode(tester);
      final code = find.byKey(const Key('auth-code-field'));
      final submit = find.byKey(const Key('auth-submit'));
      await tester.enterText(code, '123456');
      await tester.pump();
      await tester.tap(submit);
      await tester.pump();
      expect(find.text('Verificando código…'), findsOneWidget);
      expect(tester.widget<AppButton>(submit).onPressed, isNull);
      gate.complete();
      await tester.pumpAndSettle();
      expect(flow.failure, LoginFailure.connection);
      expect(tester.widget<TextField>(code).controller!.text, '123456');
      await tester.tap(find.text('Tentar verificar novamente'));
      await tester.pumpAndSettle();
      expect(checks, 2);
      expect(sends, 1);
      expect(h.auth.isAuthenticated, isTrue);
      await tester.pumpWidget(const SizedBox());
      flow.dispose();
      h.dispose();
    },
  );

  testWidgets(
    'expiry replaces verification with resend and clears stale digits on success',
    (tester) async {
      var now = DateTime.now();
      final h = AuthHarness(clock: () => now);
      final flow = LoginController(h.auth, clock: () => now);
      await mountLogin(tester, flow);
      await sendCode(tester);
      final code = find.byKey(const Key('auth-code-field'));
      await tester.enterText(code, '123456');
      now = now.add(const Duration(minutes: 11));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(
        find.text('Esse código expirou. Peça um novo para continuar.'),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(code).enabled, isFalse);
      expect(h.requests, hasLength(1));
      await tester.tap(find.byKey(const Key('auth-submit')));
      await tester.pumpAndSettle();
      expect(h.requests, hasLength(2));
      expect(h.requests.last.url.path, endsWith('/email/code'));
      expect(tester.widget<TextField>(code).controller!.text, isEmpty);
      expect(tester.widget<TextField>(code).enabled, isTrue);
      expect(flow.codeExpired, isFalse);
      await tester.pumpWidget(const SizedBox());
      flow.dispose();
      h.dispose();
    },
  );

  testWidgets('new account requires terms and health consent independently', (
    tester,
  ) async {
    final h = AuthHarness()..newUser = true;
    final flow = LoginController(h.auth);
    addTearDown(() {
      flow.dispose();
      h.dispose();
    });
    await mountLogin(tester, flow);
    await sendCode(tester);
    await tester.enterText(find.byKey(const Key('auth-code-field')), '123456');
    await tester.pumpAndSettle();
    final sheetTerms = find.descendant(
      of: find.byKey(const Key('auth-terms-acceptance')),
      matching: find.byType(Checkbox),
    );
    expect(tester.widget<Checkbox>(sheetTerms).value, isFalse);
    expect(
      tester
          .widget<FilledButton>(
            find.descendant(
              of: find.byKey(const Key('auth-submit')),
              matching: find.byType(FilledButton),
            ),
          )
          .onPressed,
      isNull,
    );
    await tester.ensureVisible(sheetTerms);
    await tester.tap(sheetTerms);
    await tester.pumpAndSettle();
    expect(
      find.text('Seus dados de saúde, sua escolha').hitTestable(),
      findsOneWidget,
    );
    final healthConsent = find.byKey(const Key('auth-health-consent'));
    expect(tester.widget<CheckboxListTile>(healthConsent).value, isFalse);
    expect(h.requests.length, 1);
    await tester.ensureVisible(healthConsent);
    await tester.tap(healthConsent);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Criar conta e entrar'));
    await tester.pumpAndSettle();
    expect(h.auth.isAuthenticated, isTrue);
    expect((jsonDecode(h.requests.last.body) as Map)['consent'], isTrue);
    expect((jsonDecode(h.requests.last.body) as Map)['termsVersion'], '1.0');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    flow.dispose();
    h.dispose();
  });
  testWidgets(
    'declining Google consent never starts Google or creates an account',
    (tester) async {
      final google = FakeGoogleIdentity();
      final h = AuthHarness(google: google);
      final flow = LoginController(h.auth);
      addTearDown(() {
        flow.dispose();
        h.dispose();
      });
      await mountLogin(tester, flow);
      await acceptLegal(tester);
      await tester.tap(find.text('Continuar com Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agora não'));
      await tester.pumpAndSettle();
      expect(google.requests, 0);
      expect(h.requests, isEmpty);
      expect(h.auth.isAuthenticated, isFalse);
    },
  );
  testWidgets('declining Apple consent never creates an account', (
    tester,
  ) async {
    final h = AuthHarness(apple: FakeAppleIdentity());
    final flow = LoginController(h.auth);
    addTearDown(() {
      flow.dispose();
      h.dispose();
    });
    await mountLogin(tester, flow, size: const Size(320, 640), scale: 1.4);
    await acceptLegal(tester);
    await tester.ensureVisible(find.byKey(const Key('auth-apple-continue')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('auth-apple-continue')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agora não'));
    await tester.pumpAndSettle();
    expect(h.requests, isEmpty);
    expect(h.auth.isAuthenticated, isFalse);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Apple button is disabled during authorization', (tester) async {
    final apple = FakeAppleIdentity()..pending = Completer();
    final h = AuthHarness(apple: apple);
    final flow = LoginController(h.auth);
    addTearDown(() {
      flow.dispose();
      h.dispose();
    });
    await mountLogin(tester, flow);
    await acceptLegal(tester);
    final signing = flow.appleSignIn();
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(
            find.descendant(
              of: find.byKey(const Key('auth-apple-continue')),
              matching: find.byType(FilledButton),
            ),
          )
          .onPressed,
      isNull,
    );
    apple.pending!.complete(null);
    await signing;
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(
            find.descendant(
              of: find.byKey(const Key('auth-apple-continue')),
              matching: find.byType(FilledButton),
            ),
          )
          .onPressed,
      isNotNull,
    );
  });
  testWidgets('English login uses localized copy', (tester) async {
    final h = AuthHarness();
    final flow = LoginController(h.auth);
    addTearDown(() {
      flow.dispose();
      h.dispose();
    });
    await mountLogin(tester, flow, locale: const Locale('en'));
    await openEmail(tester);
    expect(find.text("What's your email?"), findsOneWidget);
    expect(find.text('Send code'), findsOneWidget);
  });
  testWidgets(
    'startup waits for restoration; logout discards private navigation',
    (tester) async {
      final h = AuthHarness();
      h.store.reading = Completer();
      final home = HomeController(
        repository: DemoHomeRepository(),
        preferences: MemoryHomePreferences(),
        session: h.session,
      );
      addTearDown(() {
        home.dispose();
        h.dispose();
      });
      final config = AppConfig.resolve(defines: {'DEVICE_DEMO': 'true'});
      await tester.pumpWidget(
        ByndApp(authController: h.auth, homeController: home, config: config),
      );
      await tester.pump();
      expect(find.byType(HomePage), findsNothing);
      expect(find.byType(DeviceScope), findsNothing);
      h.store.reading!.complete(null);
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      await h.auth.loginWithEmailCode(
        email: 'person@example.test',
        code: '123456',
        consent: false,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('auth-home-entry')), findsOneWidget);
      expect(find.byType(HomePage), findsOneWidget);
      final navigation = Navigator.of(tester.element(find.byType(HomePage)));
      unawaited(
        navigation.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('private-account-a')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('private-account-a'), findsOneWidget);
      await h.auth.logout();
      await tester.pumpAndSettle();
      expect(find.text('private-account-a'), findsNothing);
      expect(find.byType(HomePage), findsNothing);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(DeviceScope), findsNothing);
      expect(
        await Navigator.of(tester.element(find.byType(LoginPage))).maybePop(),
        isFalse,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
