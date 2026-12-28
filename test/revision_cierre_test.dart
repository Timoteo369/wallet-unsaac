import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_exception.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/trash_page.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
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
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';

Movement mov(int i, {DateTime? deletedAt}) => Movement(
  id: 'mov-$i',
  title: 'Caso $i',
  category: 'Prueba',
  amount: 10,
  type: MovementType.income,
  date: DateTime(2026, 12, 1),
  deletedAt: deletedAt,
);

/// Falla con el mismo tipo que FirestoreWalletRepository.updateMovement.
class _FailingRepository extends InMemoryWalletRepository {
  _FailingRepository() : super(latency: Duration.zero, movements: [mov(1)]);

  @override
  Future<WalletSummary> updateMovement(Movement movement) async =>
      throw const WalletException('No se encontró el movimiento.');
}

class _Delayed extends InMemoryWalletRepository {
  _Delayed() : super(latency: Duration.zero, movements: [mov(1)]);
  final gate = Completer<void>();
  int writes = 0;
  @override
  Future<WalletSummary> updateMovement(Movement m) async {
    writes++;
    if (writes == 1) {
      await gate.future;
      throw const WalletException('No disponible');
    }
    return super.updateMovement(m);
  }
}

class _Trash extends InMemoryWalletRepository {
  _Trash()
    : super(
        latency: Duration.zero,
        movements: [mov(1, deletedAt: DateTime(2026))],
      );
  int calls = 0;
  final gate = Completer<void>();
  @override
  Future<WalletSummary> restoreMovement(String id) async {
    calls++;
    await gate.future;
    return super.restoreMovement(id);
  }
}

void main() {
  test('R-01 recupera la edición y vuelve a escuchar', () async {
    final repo = _FailingRepository();
    final bloc = MovementsBloc(repository: repo);
    addTearDown(repo.dispose);
    addTearDown(bloc.close);
    final loaded = bloc.stream.firstWhere((s) => s is MovementsReady);
    bloc.add(const MovementsSessionChanged('demo'));
    await loaded;
    final pending = bloc.stream.firstWhere(
      (s) => s is MovementsReady && s.isSyncing,
    );
    final failed = bloc.stream.firstWhere((s) => s is MovementsFailure);
    bloc.add(MovementUpdated(mov(1).copyWith(amount: 99)));
    expect(((await pending) as MovementsReady).summary.balance, 99);
    final error = await failed as MovementsFailure;
    expect(error.summary!.balance, 10);
    expect(error.isSyncing, isFalse);
    final fresh = bloc.stream.firstWhere(
      (s) => s is MovementsReady && s.summary.movements.length == 2,
    );
    await repo.addMovement(mov(2));
    expect((await fresh as MovementsReady).summary.balance, 20);
  });
  test(
    'R-01 el rechazo conserva un movimiento recibido durante la edición',
    () async {
      final repo = _Delayed();
      final bloc = MovementsBloc(repository: repo);
      addTearDown(repo.dispose);
      addTearDown(bloc.close);
      final loaded = bloc.stream.firstWhere((s) => s is MovementsReady);
      bloc.add(const MovementsSessionChanged('demo'));
      await loaded;
      final pending = bloc.stream.firstWhere(
        (s) => s is MovementsReady && s.isSyncing,
      );
      bloc.add(MovementUpdated(mov(1).copyWith(amount: 99)));
      await pending;
      await repo.addMovement(mov(2));
      await Future<void>.delayed(Duration.zero);
      final failed = bloc.stream.firstWhere((s) => s is MovementsFailure);
      repo.gate.complete();
      final failure = await failed as MovementsFailure;
      expect(failure.summary!.balance, 20);
      expect(failure.isSyncing, isFalse);
    },
  );
  for (final change in [false, true]) {
    test('R-01 dos ediciones y cambio de sesión=$change', () async {
      final repo = _Delayed();
      final bloc = MovementsBloc(repository: repo);
      addTearDown(repo.dispose);
      addTearDown(bloc.close);
      final ready = bloc.stream.firstWhere((s) => s is MovementsReady);
      bloc.add(const MovementsSessionChanged('demo'));
      await ready;
      bloc
        ..add(MovementUpdated(mov(1).copyWith(amount: 99)))
        ..add(MovementUpdated(mov(1).copyWith(amount: 35)));
      await Future<void>.delayed(Duration.zero);
      expect(repo.writes, 1);
      if (change) {
        final exited = bloc.stream.firstWhere((s) => s is MovementsInitial);
        bloc.add(const MovementsSessionChanged(null));
        await exited;
        repo.gate.complete();
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state, isA<MovementsInitial>());
        expect(repo.writes, 1);
      } else {
        final saved = bloc.stream.firstWhere(
          (s) => s is MovementsReady && !s.isSyncing,
        );
        repo.gate.complete();
        expect((await saved as MovementsReady).summary.balance, 35);
        expect(repo.writes, 2);
      }
    });
  }
  testWidgets('R-01 el panel conserva el saldo válido y presenta el fallo', (
    t,
  ) async {
    final repo = _FailingRepository();
    final bloc = MovementsBloc(repository: repo)..add(const MovementsStarted());
    addTearDown(repo.dispose);
    await t.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => PrivacyCubit()),
          BlocProvider(create: (_) => bloc),
        ],
        child: const MaterialApp(home: DashboardPage()),
      ),
    );
    await t.pumpAndSettle();
    bloc.add(MovementUpdated(mov(1).copyWith(amount: 99)));
    await t.pumpAndSettle();
    expect(find.text(MovementsBloc.updateFailureMessage), findsOneWidget);
    expect(find.byKey(const Key('dashboard_balance')), findsOneWidget);
    expect(find.text('S/ 10.00'), findsWidgets);
  });
  testWidgets('R-01 doble pulsación restaura una sola vez', (t) async {
    final repo = _Trash();
    addTearDown(repo.dispose);
    await t.pumpWidget(
      RepositoryProvider<WalletRepository>.value(
        value: repo,
        child: const MaterialApp(home: TrashPage()),
      ),
    );
    await t.pumpAndSettle();
    final restore = find.byKey(const Key('restore_mov-1'));
    await t.tap(restore);
    await t.tap(restore);
    await t.pump();
    expect(repo.calls, 1);
    expect(t.widget<IconButton>(restore).onPressed, isNull);
    repo.gate.complete();
    await t.pumpAndSettle();
    expect(find.text('La papelera está vacía.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  test(
    'R-01 dos restauraciones seguidas devuelven una excepción de dominio',
    () async {
      final repository = InMemoryWalletRepository(
        latency: const Duration(milliseconds: 5),
        movements: [mov(1, deletedAt: DateTime(2026, 12, 2))],
      );
      final first = repository.restoreMovement('mov-1');
      final second = expectLater(
        repository.restoreMovement('mov-1'),
        throwsA(isA<WalletException>()),
      );
      await first;
      await second;
      await repository.dispose();
    },
  );

  testWidgets('R-02 filas diferidas y acciones', (t) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [for (var i = 0; i < 500; i++) mov(i)],
    );
    addTearDown(repository.dispose);
    await t.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          BlocProvider<PrivacyCubit>(create: (_) => PrivacyCubit()),
          BlocProvider<MovementsBloc>(
            create: (_) =>
                MovementsBloc(repository: repository)
                  ..add(const MovementsStarted()),
          ),
        ],
        child: const MaterialApp(
          home: WalletHomePage(firebaseStatus: FirebaseStatus.notConfigured()),
        ),
      ),
    );
    await t.pumpAndSettle();
    final built = t
        .widgetList(find.byType(MovementTile, skipOffstage: false))
        .length;
    // ignore: avoid_print
    print('R-02 filas construidas: $built de 500 con 1600 px de alto');
    expect(built, inInclusiveRange(1, 99));
    final list = find.byType(Scrollable).first;
    await t.scrollUntilVisible(
      find.byKey(const Key('movement_tile_mov-250')),
      800,
      scrollable: list,
      maxScrolls: 100,
    );
    expect(find.byKey(const Key('edit_movement_mov-250')), findsOneWidget);
    expect(find.byKey(const Key('delete_movement_mov-250')), findsOneWidget);
    final context = t.element(find.byType(MovementTile).first);
    final bloc = context.read<MovementsBloc>();
    context.read<PrivacyCubit>().toggle();
    await t.pumpAndSettle();
    expect(
      t
          .widgetList<MovementTile>(find.byType(MovementTile))
          .every((row) => row.hideAmount),
      isTrue,
    );
    bloc.add(const MovementsFilterChanged(MovementFilter.expense));
    await t.pumpAndSettle();
    expect(find.byType(MovementTile), findsNothing);
    bloc
      ..add(const MovementsFilterChanged(MovementFilter.all))
      ..add(const MovementsSearchChanged('Caso 499'));
    await t.pumpAndSettle();
    expect(
      t.widget<MovementTile>(find.byType(MovementTile)).movement.id,
      'mov-499',
    );
  });
}
