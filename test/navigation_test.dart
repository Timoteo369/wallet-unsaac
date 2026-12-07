import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

import 'helpers/fake_auth_repository.dart';

const _user = AuthUser(
  uid: 'usuario-rutas',
  email: 'rutas@example.com',
  displayName: 'Estudiante de prueba',
);

Future<void> _pumpRoute(
  WidgetTester tester, {
  required String location,
  AuthUser? user,
}) async {
  await tester.pumpWidget(
    WalletApp(
      firebaseStatus: const FirebaseStatus.notConfigured(),
      repository: InMemoryWalletRepository(latency: Duration.zero),
      authRepository: FakeAuthRepository(user: user),
      initialLocation: location,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Navegación protegida S4', () {
    testWidgets('/home sin sesión dirige al acceso', (tester) async {
      await _pumpRoute(tester, location: '/home');

      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(find.text('Saldo disponible'), findsNothing);
    });

    testWidgets('/login con sesión dirige a la billetera', (tester) async {
      await _pumpRoute(tester, location: '/login', user: _user);

      expect(find.text('Saldo disponible'), findsOneWidget);
      expect(find.text('Inicia sesión'), findsNothing);
    });

    testWidgets('/profile muestra identidad y permite cerrar sesión', (
      tester,
    ) async {
      await _pumpRoute(tester, location: '/profile', user: _user);

      expect(find.byKey(const Key('profile_name')), findsOneWidget);
      expect(find.text(_user.email), findsOneWidget);
      await tester.tap(find.byKey(const Key('profile_logout')));
      await tester.pumpAndSettle();

      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(find.byKey(const Key('profile_name')), findsNothing);
      expect(find.text('Volver a iniciar sesión'), findsNothing);
    });

    testWidgets('/movement/tx-001 muestra el movimiento correcto', (
      tester,
    ) async {
      await _pumpRoute(tester, location: '/movement/tx-001', user: _user);

      expect(find.text('Detalle de movimiento'), findsOneWidget);
      expect(find.text('Sueldo de prácticas'), findsOneWidget);
      final context = tester.element(
        find.byKey(const Key('movement_detail_title')),
      );
      expect(GoRouterState.of(context).pathParameters['id'], 'tx-001');
    });

    testWidgets('una ruta desconocida muestra error y salida segura', (
      tester,
    ) async {
      await _pumpRoute(tester, location: '/ruta-que-no-existe', user: _user);

      expect(find.text('No encontramos esa página.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('route_error_home')));
      await tester.pumpAndSettle();

      expect(find.text('Saldo disponible'), findsOneWidget);
    });
  });
}
