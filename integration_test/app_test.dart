import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import '../test/helpers/fake_auth_repository.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Acceso controlado, Billetera y Panel', (t) async {
    const user = AuthUser(
      uid: 'demo',
      email: 'demo@example.org',
      displayName: 'Demo',
    );
    final repo = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [
        Movement(
          id: 'demo',
          title: 'Ingreso',
          category: 'Trabajo',
          amount: 50,
          type: MovementType.income,
          date: DateTime(2026),
        ),
      ],
    );
    await t.pumpWidget(
      WalletApp(
        firebaseStatus: const FirebaseStatus.notConfigured(),
        repository: repo,
        authRepository: FakeAuthRepository(signInResult: user),
        initialLocation: '/login',
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('login_email')), user.email);
    await t.enterText(find.byKey(const Key('login_password')), 'solo-prueba');
    final submit = find.byKey(const Key('login_submit'));
    await t.ensureVisible(submit);
    await t.pumpAndSettle();
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('shell_home')), findsOneWidget);
    await t.tap(find.byKey(const Key('shell_dashboard')));
    await t.pumpAndSettle();
    for (final chart in [find.byType(PieChart), find.byType(BarChart)]) {
      await t.ensureVisible(chart);
      await t.pumpAndSettle();
      expect(chart, findsOneWidget);
    }
  });
}
