import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

import 'helpers/authenticated_auth_repository.dart';

void main() {
  Movement movement(
    String id,
    String title,
    String category,
    MovementType type,
  ) => Movement(
    id: id,
    title: title,
    category: category,
    amount: 10,
    type: type,
    date: DateTime(2026, 12, 8),
  );

  Future<void> mount(WidgetTester tester, List<Movement> movements) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      WalletApp(
        firebaseStatus: const FirebaseStatus.notConfigured(),
        authRepository: authenticatedAuthRepository(),
        repository: InMemoryWalletRepository(
          latency: Duration.zero,
          movements: movements,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'busca título y categoría, combina tipo y limpia sin alterar saldo',
    (tester) async {
      await mount(tester, [
        movement('sueldo', 'Sueldo mensual', 'Trabajo', MovementType.income),
        movement('pasaje', 'Pasaje', 'Transporte', MovementType.expense),
        movement('bono', 'Bono', 'Trabajo', MovementType.income),
      ]);
      final search = find.byKey(const Key('movement_search_field'));
      final balance = find.byKey(const Key('balance_amount'));
      expect(tester.widget<Text>(balance).data, 'S/ 10.00');

      await tester.enterText(search, '  sUELdo  ');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('movement_amount_sueldo')), findsOneWidget);
      expect(find.byKey(const Key('movement_amount_pasaje')), findsNothing);

      await tester.enterText(search, 'trabajo');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('movement_amount_sueldo')), findsOneWidget);
      expect(find.byKey(const Key('movement_amount_bono')), findsOneWidget);
      await tester.tap(find.byKey(const Key('movement_filter_expense')));
      await tester.pumpAndSettle();
      expect(
        find.text('No hay movimientos que coincidan con la búsqueda.'),
        findsOneWidget,
      );
      expect(tester.widget<Text>(balance).data, 'S/ 10.00');

      await tester.tap(find.byKey(const Key('movement_search_clear')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('movement_amount_pasaje')), findsOneWidget);
      await tester.tap(find.byKey(const Key('movement_filter_all')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('movement_amount_sueldo')), findsOneWidget);
      expect(find.byKey(const Key('movement_amount_bono')), findsOneWidget);
      expect(tester.widget<Text>(balance).data, 'S/ 10.00');
    },
  );

  testWidgets('distingue búsqueda sin coincidencias de billetera vacía', (
    tester,
  ) async {
    await mount(tester, [
      movement('pasaje', 'Pasaje', 'Transporte', MovementType.expense),
    ]);
    await tester.enterText(
      find.byKey(const Key('movement_search_field')),
      'ninguno',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('movement_filter_empty')), findsOneWidget);
    expect(
      find.text('No hay movimientos que coincidan con la búsqueda.'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await mount(tester, []);
    expect(find.byKey(const Key('movement_filter_empty')), findsNothing);
    expect(find.text('Todavía no registraste movimientos.'), findsOneWidget);
  });
}
