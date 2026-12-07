import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

import 'helpers/fake_auth_repository.dart';

const _link = 'wallet://wallet/movement/tx-001';
const _user = AuthUser(
  uid: 'usuario-enlace',
  email: 'enlace@example.com',
  displayName: 'Enlace',
);

Future<void> _pump(
  WidgetTester tester, {
  required FakeAuthRepository auth,
  String initialLocation = '/splash',
}) async {
  await tester.pumpWidget(
    WalletApp(
      firebaseStatus: const FirebaseStatus.notConfigured(),
      repository: InMemoryWalletRepository(latency: Duration.zero),
      authRepository: auth,
      initialLocation: initialLocation,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openExternalLink(WidgetTester tester, String link) async {
  final message = const JSONMethodCodec().encodeMethodCall(
    MethodCall('pushRouteInformation', <String, Object>{'location': link}),
  );
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation',
    message,
    (_) {},
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('enlace de arranque abre el movimiento con sesión', (
    tester,
  ) async {
    await _pump(
      tester,
      auth: FakeAuthRepository(user: _user),
      initialLocation: _link,
    );
    expect(find.text('Sueldo de prácticas'), findsOneWidget);
  });

  testWidgets('enlace de arranque sin sesión conserva el destino', (
    tester,
  ) async {
    await _pump(
      tester,
      auth: FakeAuthRepository(signInResult: _user),
      initialLocation: _link,
    );
    expect(find.text('Inicia sesión'), findsOneWidget);
    expect(find.text('Sueldo de prácticas'), findsNothing);

    await tester.enterText(find.byKey(const Key('login_email')), _user.email);
    await tester.enterText(
      find.byKey(const Key('login_password')),
      'ClaveDePrueba123',
    );
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();
    expect(find.text('Sueldo de prácticas'), findsOneWidget);
  });

  testWidgets('enlace externo sin sesión solicita login y retoma el detalle', (
    tester,
  ) async {
    await _pump(tester, auth: FakeAuthRepository(signInResult: _user));
    await _openExternalLink(tester, _link);
    expect(find.text('Inicia sesión'), findsOneWidget);
    expect(find.text('Sueldo de prácticas'), findsNothing);

    await tester.enterText(find.byKey(const Key('login_email')), _user.email);
    await tester.enterText(
      find.byKey(const Key('login_password')),
      'ClaveDePrueba123',
    );
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();
    expect(find.text('Sueldo de prácticas'), findsOneWidget);
  });

  testWidgets('enlace externo con sesión abre el detalle desde la billetera', (
    tester,
  ) async {
    await _pump(tester, auth: FakeAuthRepository(user: _user));
    expect(find.byKey(const Key('shell_home')), findsOneWidget);
    await _openExternalLink(tester, _link);
    expect(find.text('Sueldo de prácticas'), findsOneWidget);
  });
}
