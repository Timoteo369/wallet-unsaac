import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_form_sheet.dart';

import 'helpers/authenticated_auth_repository.dart';

void main() {
  testWidgets('validación impide cerrar y crear un movimiento inválido', (
    tester,
  ) async {
    Movement? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showModalBottomSheet<Movement>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => const MovementFormSheet(),
                );
              },
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('movement_save')));
    await tester.tap(find.byKey(const Key('movement_save')));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un título.'), findsOneWidget);
    expect(find.text('Escribe una categoría.'), findsOneWidget);
    expect(result, isNull);
    await tester.enterText(find.byKey(const Key('movement_title')), 'Prueba');
    await tester.enterText(
      find.byKey(const Key('movement_category')),
      'Varios',
    );
    await tester.enterText(find.byKey(const Key('movement_amount')), '-1');
    await tester.ensureVisible(find.byKey(const Key('movement_save')));
    await tester.tap(find.byKey(const Key('movement_save')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ingresa un monto'), findsOneWidget);
    expect(result, isNull);
  });

  testWidgets('estado vacío permite registrar y actualiza la lista', (
    tester,
  ) async {
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [],
    );
    await tester.pumpWidget(
      WalletApp(
        firebaseStatus: const FirebaseStatus.notConfigured(),
        repository: repository,
        authRepository: authenticatedAuthRepository(),
        initialLocation: '/home',
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Todavía no registraste movimientos.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('empty_add_movement')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('movement_title')),
      'Sueldo S6',
    );
    await tester.enterText(
      find.byKey(const Key('movement_category')),
      'Trabajo',
    );
    await tester.enterText(find.byKey(const Key('movement_amount')), '125.50');
    await tester.tap(find.text('Ingreso').last);
    await tester.ensureVisible(find.byKey(const Key('movement_save')));
    await tester.tap(find.byKey(const Key('movement_save')));
    await tester.pumpAndSettle();
    expect(find.text('Sueldo S6'), findsOneWidget);
    expect(find.text('Todavía no registraste movimientos.'), findsNothing);
  });
}
