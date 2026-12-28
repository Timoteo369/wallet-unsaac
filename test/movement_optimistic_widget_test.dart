import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

class _DelayedRepository extends InMemoryWalletRepository {
  _DelayedRepository(Movement movement)
    : super(latency: Duration.zero, movements: [movement]);
  final release = Completer<void>();

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    await release.future;
    return super.updateMovement(movement);
  }
}

void main() {
  testWidgets('muestra sincronización durante la edición optimista', (
    tester,
  ) async {
    final original = Movement(
      id: 'tx-r1',
      title: 'Ingreso',
      category: 'Trabajo',
      amount: 10,
      type: MovementType.income,
      date: DateTime(2026, 12, 8),
    );
    final repository = _DelayedRepository(original);
    late MovementsBloc bloc;
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          BlocProvider<PrivacyCubit>(create: (_) => PrivacyCubit()),
          BlocProvider<MovementsBloc>(
            create: (_) {
              bloc = MovementsBloc(repository: repository)
                ..add(const MovementsStarted());
              return bloc;
            },
          ),
        ],
        child: const MaterialApp(
          home: WalletHomePage(firebaseStatus: FirebaseStatus.notConfigured()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    bloc.add(MovementUpdated(original.copyWith(amount: 20)));
    await tester.pump();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -450));
    await tester.pump();
    expect(find.byKey(const Key('movement_sync_text')), findsOneWidget);
    expect(find.byKey(const Key('movement_sync_progress')), findsOneWidget);
    expect((bloc.state as MovementsReady).summary.balance, 20);
    repository.release.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('movement_sync_text')), findsNothing);
    expect((bloc.state as MovementsReady).summary.balance, 20);
  });
}
