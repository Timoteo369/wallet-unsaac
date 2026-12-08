import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/trash_page.dart';

void main() {
  testWidgets('papelera muestra eliminado y restaura con confirmación', (
    tester,
  ) async {
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [
        Movement(
          id: 'tx-trash',
          title: 'Beca',
          category: 'Estudio',
          amount: 20,
          type: MovementType.income,
          date: DateTime(2026, 12, 8),
          deletedAt: DateTime(2026, 12, 9),
        ),
      ],
    );
    addTearDown(repository.dispose);
    await tester.pumpWidget(
      RepositoryProvider<WalletRepository>.value(
        value: repository,
        child: const MaterialApp(home: TrashPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Beca'), findsOneWidget);
    expect(find.textContaining('Eliminado: 9/12/2026'), findsOneWidget);
    await tester.tap(find.byKey(const Key('restore_tx-trash')));
    await tester.pumpAndSettle();
    expect(find.text('La papelera está vacía.'), findsOneWidget);
    expect(find.text('Movimiento restaurado.'), findsOneWidget);
    expect((await repository.loadSummary()).movements.single.id, 'tx-trash');
  });
}
