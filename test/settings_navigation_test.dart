import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/balance_card.dart';

import 'helpers/fake_auth_repository.dart';

const _user = AuthUser(
  uid: 'usuario-ajustes',
  email: 'ajustes@example.com',
  displayName: 'Ajustes',
);

Future<void> _pump(
  WidgetTester tester, {
  required String path,
  required FakeAuthRepository auth,
}) async {
  await tester.pumpWidget(
    WalletApp(
      firebaseStatus: const FirebaseStatus.notConfigured(),
      repository: InMemoryWalletRepository(latency: Duration.zero),
      authRepository: auth,
      initialLocation: path,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cuatro ramas conservan la sección y el tema', (tester) async {
    await _pump(
      tester,
      path: '/home',
      auth: FakeAuthRepository(user: _user),
    );
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );

    await tester.tap(find.byKey(const Key('shell_profile')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile_name')), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );

    await tester.tap(find.byKey(const Key('shell_settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings_page_title')), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );

    await tester.tap(find.byKey(const Key('settings_appearance')));
    await tester.pumpAndSettle();
    final context = tester.element(
      find.byKey(const Key('settings_section_title')),
    );
    expect(GoRouterState.of(context).pathParameters['section'], 'appearance');
    await tester.tap(find.byKey(const Key('settings_theme_dark')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ListTile>(find.byKey(const Key('settings_theme_dark')))
          .selected,
      isTrue,
    );

    await tester.tap(find.byKey(const Key('shell_home')));
    await tester.pumpAndSettle();
    expect(find.text('Saldo disponible'), findsOneWidget);
    await tester.tap(find.byKey(const Key('shell_settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings_section_title')), findsOneWidget);
    expect(
      tester
          .widget<ListTile>(find.byKey(const Key('settings_theme_dark')))
          .selected,
      isTrue,
    );
    await tester.tap(find.byKey(const Key('settings_section_back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings_page_title')), findsOneWidget);
    await tester.tap(find.byKey(const Key('shell_profile')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile_name')), findsOneWidget);
  });

  testWidgets('privacidad de ajustes se aplica a Billetera', (tester) async {
    await _pump(
      tester,
      path: '/settings/privacy',
      auth: FakeAuthRepository(user: _user),
    );
    final privacy = find.byKey(const Key('settings_privacy_switch'));
    expect(tester.widget<SwitchListTile>(privacy).value, isFalse);
    await tester.tap(privacy);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(privacy).value, isTrue);

    await tester.tap(find.byKey(const Key('shell_home')));
    await tester.pumpAndSettle();
    expect(find.text(BalanceCard.hiddenAmount), findsWidgets);
    await tester.tap(find.byKey(const Key('shell_settings')));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(privacy).value, isTrue);
  });

  testWidgets('sección inválida muestra salida segura', (tester) async {
    await _pump(
      tester,
      path: '/settings/invalida',
      auth: FakeAuthRepository(user: _user),
    );
    expect(find.byKey(const Key('settings_invalid_section')), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings_invalid_back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings_page_title')), findsOneWidget);
  });

  testWidgets('sección directa exige sesión y conserva destino', (
    tester,
  ) async {
    await _pump(
      tester,
      path: '/settings/privacy',
      auth: FakeAuthRepository(signInResult: _user),
    );
    expect(find.text('Inicia sesión'), findsOneWidget);
    expect(find.byKey(const Key('settings_privacy_switch')), findsNothing);
    await tester.enterText(find.byKey(const Key('login_email')), _user.email);
    await tester.enterText(
      find.byKey(const Key('login_password')),
      'ClaveDePrueba123',
    );
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings_privacy_switch')), findsOneWidget);
  });
}
