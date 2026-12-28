import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

class _ControlledRepository implements WalletRepository {
  final firstLoad = Completer<WalletSummary>();
  int loads = 0;
  @override
  Future<WalletSummary> loadSummary() {
    loads++;
    return loads == 1
        ? firstLoad.future
        : Future.value(const WalletSummary(movements: []));
  }

  @override
  Stream<WalletSummary> watchSummary() => const Stream.empty();
  @override
  Stream<WalletSummary> watchMonth(DateTime month) => watchSummary();
  @override
  Future<WalletSummary> addMovement(Movement movement) =>
      throw UnimplementedError();
  @override
  Future<WalletSummary> updateMovement(Movement movement) =>
      throw UnimplementedError();
  @override
  Future<WalletSummary> removeMovement(String id) => throw UnimplementedError();
  @override
  Future<WalletSummary> softDelete(String id) => throw UnimplementedError();
  @override
  Future<WalletSummary> clearMovements() => throw UnimplementedError();
}

void main() {
  Future<void> mount(
    WidgetTester tester,
    _ControlledRepository repository,
  ) async {
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          BlocProvider<MovementsBloc>(
            create: (_) =>
                MovementsBloc(repository: repository)
                  ..add(const MovementsStarted()),
          ),
          BlocProvider<PrivacyCubit>(create: (_) => PrivacyCubit()),
        ],
        child: const MaterialApp(
          home: WalletHomePage(firebaseStatus: FirebaseStatus.notConfigured()),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('carga inicial muestra progreso y luego el estado vacío', (
    tester,
  ) async {
    final repository = _ControlledRepository();
    await mount(tester, repository);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Todavía no registraste movimientos.'), findsNothing);
    repository.firstLoad.complete(const WalletSummary(movements: []));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Todavía no registraste movimientos.'), findsOneWidget);
  });

  testWidgets('error inicial muestra reintento y recupera la lista', (
    tester,
  ) async {
    final repository = _ControlledRepository();
    await mount(tester, repository);
    repository.firstLoad.completeError(Exception('fallo controlado'));
    await tester.pumpAndSettle();
    expect(find.text(MovementsBloc.loadFailureMessage), findsWidgets);
    expect(find.text('Reintentar'), findsWidgets);
    await tester.tap(find.text('Reintentar').last);
    await tester.pumpAndSettle();
    expect(repository.loads, 2);
    expect(find.text(MovementsBloc.loadFailureMessage), findsNothing);
  });
}
