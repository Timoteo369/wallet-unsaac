import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';

import 'helpers/fake_auth_repository.dart';

const _user = AuthUser(
  uid: 'usuario-matriz',
  email: 'matriz@example.com',
  displayName: 'Matriz',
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
  testWidgets('una ruta desconocida sin sesión conserva el error', (
    tester,
  ) async {
    await _pump(
      tester,
      path: '/ruta-que-no-existe',
      auth: FakeAuthRepository(),
    );
    expect(find.text('No encontramos esa página.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('route_error_home')));
    await tester.pumpAndSettle();
    expect(find.text('Inicia sesión'), findsOneWidget);
  });

  testWidgets('detalle directo pide acceso y recupera el destino', (
    tester,
  ) async {
    await _pump(
      tester,
      path: '/movement/tx-001',
      auth: FakeAuthRepository(signInResult: _user),
    );
    expect(find.text('Inicia sesión'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('login_email')), _user.email);
    await tester.enterText(
      find.byKey(const Key('login_password')),
      'ClaveDePrueba123',
    );
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();
    expect(find.text('Sueldo de prácticas'), findsOneWidget);
  });

  testWidgets('perfil y billetera cambian de rama sin perder la sesión', (
    tester,
  ) async {
    await _pump(
      tester,
      path: '/home',
      auth: FakeAuthRepository(user: _user),
    );
    final footer = find.text('Firebase: no configurado (modo local)');
    await tester.dragUntilVisible(
      footer,
      find.byType(Scrollable).first,
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
    expect(footer, findsOneWidget);
    await tester.tap(find.byKey(const Key('shell_profile')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile_name')), findsOneWidget);
    await tester.tap(find.byKey(const Key('shell_home')));
    await tester.pumpAndSettle();
    expect(footer, findsOneWidget);
  });

  testWidgets('el detalle respeta la privacidad y muestra ID inexistente', (
    tester,
  ) async {
    await _pump(
      tester,
      path: '/home',
      auth: FakeAuthRepository(user: _user),
    );
    await tester.tap(find.byKey(const Key('privacy_toggle_button')));
    await tester.pumpAndSettle();
    final tile = find.byKey(const Key('movement_tile_tx-001'));
    await tester.dragUntilVisible(
      tile,
      find.byType(Scrollable).first,
      const Offset(0, -250),
    );
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text(MovementTile.hiddenAmount), findsOneWidget);
    final context = tester.element(
      find.byKey(const Key('movement_detail_title')),
    );
    GoRouter.of(context).go('/movement/id-inexistente');
    await tester.pumpAndSettle();
    expect(find.text('Movimiento no encontrado.'), findsOneWidget);
  });

  testWidgets('una interrupción desde perfil muestra acceso y aviso', (
    tester,
  ) async {
    final changes = StreamController<AuthUser?>.broadcast();
    addTearDown(changes.close);
    await tester.pumpWidget(
      WalletApp(
        firebaseStatus: const FirebaseStatus.notConfigured(),
        repository: InMemoryWalletRepository(latency: Duration.zero),
        authRepository: FakeAuthRepository(
          user: _user,
          authStream: changes.stream,
        ),
        initialLocation: '/profile',
      ),
    );
    await tester.pump();
    changes.add(_user);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile_name')), findsOneWidget);
    changes.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Inicia sesión'), findsOneWidget);
    expect(find.byKey(const Key('profile_name')), findsNothing);
    expect(find.text('Saldo disponible'), findsNothing);
    expect(find.text(AuthBloc.sessionInterruptedMessage), findsOneWidget);
    final action = find.text('Volver a iniciar sesión').hitTestable();
    expect(action, findsOneWidget);

    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.text('Inicia sesión'), findsOneWidget);
    expect(find.text(AuthBloc.sessionInterruptedMessage), findsNothing);

    await tester.enterText(find.byKey(const Key('login_email')), _user.email);
    await tester.enterText(
      find.byKey(const Key('login_password')),
      'ClaveDePrueba123',
    );
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();
    expect(find.text('Saldo disponible'), findsOneWidget);
    expect(find.byKey(const Key('profile_name')), findsNothing);
  });
}
