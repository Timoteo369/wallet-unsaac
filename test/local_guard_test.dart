import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/data/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

void main() {
  testWidgets('el modo local sin sesión protege la billetera', (tester) async {
    await tester.pumpWidget(
      WalletApp(
        firebaseStatus: const FirebaseStatus.notConfigured(),
        repository: InMemoryWalletRepository(latency: Duration.zero),
        authRepository: InMemoryAuthRepository(
          latency: Duration.zero,
          demoPassword: '',
        ),
        initialLocation: '/home',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Inicia sesión'), findsOneWidget);
    expect(find.text('Saldo disponible'), findsNothing);

    // El modo local permite crear una sesión para probar el guardián.
    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('register_email')),
      'local@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('register_password')),
      'ClaveDePrueba123',
    );
    await tester.enterText(
      find.byKey(const Key('register_confirm')),
      'ClaveDePrueba123',
    );
    await tester.tap(find.byKey(const Key('register_submit')));
    await tester.pumpAndSettle();
    expect(find.text('Saldo disponible'), findsOneWidget);
    expect(find.text('Crea tu cuenta'), findsNothing);
  });
}
