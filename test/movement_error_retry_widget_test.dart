import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';

import 'helpers/authenticated_auth_repository.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/balance_card.dart';

/// Repositorio simulado para comprobar el manejo de errores.
///
/// Permite consultar movimientos, pero falla al registrar.
/// No utiliza Firebase, archivos ni servicios de red.
class _FailingWalletRepository implements WalletRepository {
  _FailingWalletRepository(List<Movement> initialMovements)
    : _movements = List<Movement>.of(initialMovements);

  final List<Movement> _movements;

  /// Número de consultas realizadas al repositorio.
  int loadCount = 0;

  /// Número de registros intentados.
  int addCount = 0;

  /// Devuelve una copia inmutable del historial.
  WalletSummary get _summary =>
      WalletSummary(movements: List<Movement>.unmodifiable(_movements));

  @override
  Future<WalletSummary> loadSummary() async {
    loadCount++;
    return _summary;
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    addCount++;

    // Simular un error sin modificar el historial.
    throw Exception('Error simulado al registrar');
  }

  @override
  Future<WalletSummary> softDelete(String movementId) =>
      removeMovement(movementId);

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    throw UnsupportedError('Operación no utilizada en esta prueba.');
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    throw UnsupportedError('Operación no utilizada en esta prueba.');
  }

  @override
  Future<WalletSummary> clearMovements() async {
    throw UnsupportedError('Operación no utilizada en esta prueba.');
  }

  @override
  Stream<WalletSummary> watchSummary() async* {
    yield await loadSummary();
  }

  @override
  Stream<WalletSummary> watchMonth(DateTime month) => watchSummary();
}

void main() {
  group('Reto 3 - Error visible y reintento', () {
    testWidgets(
      'Muestra un SnackBar, conserva el historial y permite reintentar',
      (tester) async {
        // Ampliar el área de prueba para visualizar el saldo,
        // los filtros y los movimientos simultáneamente.
        await tester.binding.setSurfaceSize(const Size(800, 1400));

        // Restaurar el tamaño original al finalizar la prueba.
        addTearDown(() => tester.binding.setSurfaceSize(null));
        // =====================================================
        // 1. PREPARAR LOS MOVIMIENTOS
        // =====================================================

        final original = Movement(
          id: 'mov_inicial',
          title: 'Ingreso inicial',
          category: 'Trabajo',
          amount: 100.00,
          type: MovementType.income,
          date: DateTime(2026, 12, 5),
        );

        final nuevo = Movement(
          id: 'mov_fallido',
          title: 'Ingreso fallido',
          category: 'Trabajo',
          amount: 30.00,
          type: MovementType.income,
          date: DateTime(2026, 12, 5),
        );

        final repository = _FailingWalletRepository([original]);

        // =====================================================
        // 2. INYECTAR EL REPOSITORIO EN WALLETAPP
        // =====================================================

        await tester.pumpWidget(
          WalletApp(
            firebaseStatus: const FirebaseStatus.notConfigured(),
            authRepository: authenticatedAuthRepository(),
            repository: repository,
          ),
        );

        // Esperar a que finalice la carga inicial.
        await tester.pumpAndSettle();

        expect(repository.loadCount, 1);

        // Obtener el BLoC utilizado por WalletHomePage.
        final pageContext = tester.element(find.byType(WalletHomePage));

        final bloc = BlocProvider.of<MovementsBloc>(pageContext);

        // La carga inicial debe haber terminado.
        expect(bloc.state, isA<MovementsReady>());

        // El saldo y el movimiento original están disponibles.
        expect(find.byType(BalanceCard), findsOneWidget);

        // Desplazarse hasta el movimiento inicial.
        //
        // Los controles de filtrado agregados en el Reto 4
        // aumentan la altura de la pantalla.
        // ListView construye sus elementos según se necesiten.
        await tester.scrollUntilVisible(
          find.byKey(const Key('movement_amount_mov_inicial')),
          150.0,
          scrollable: find.byType(Scrollable).first,
        );

        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('movement_amount_mov_inicial')),
          findsOneWidget,
        );

        // =====================================================
        // 3. PROVOCAR UN ERROR DE REGISTRO
        // =====================================================

        bloc.add(MovementAdded(nuevo));

        await tester.pumpAndSettle();

        // El repositorio recibió la solicitud de registro.
        expect(repository.addCount, 1);

        // El BLoC debe comunicar el fallo.
        expect(bloc.state, isA<MovementsFailure>());

        final failure = bloc.state as MovementsFailure;

        expect(failure.message, MovementsBloc.addFailureMessage);

        // El resumen anterior debe conservarse.
        expect(failure.hasPreviousSummary, isTrue);
        expect(failure.summary!.movements.length, 1);
        expect(failure.summary!.balance, 100.00);

        // =====================================================
        // 4. COMPROBAR QUE EL HISTORIAL SIGUE VISIBLE
        // =====================================================

        expect(find.byType(BalanceCard), findsOneWidget);

        expect(
          find.byKey(const Key('movement_amount_mov_inicial')),
          findsOneWidget,
        );

        // El movimiento fallido no debe aparecer.
        expect(
          find.byKey(const Key('movement_amount_mov_fallido')),
          findsNothing,
        );

        // =====================================================
        // 5. VERIFICAR EL SNACKBAR
        // =====================================================

        final snackbar = find.byKey(const Key('movement_error_snackbar'));

        // Debe existir un solo SnackBar visible.
        expect(snackbar, findsOneWidget);
        expect(find.byType(SnackBar), findsOneWidget);

        // El SnackBar debe mostrar el mensaje correcto.
        expect(
          find.descendant(
            of: snackbar,
            matching: find.text(MovementsBloc.addFailureMessage),
          ),
          findsOneWidget,
        );

        // Identificar exclusivamente su botón Reintentar.
        final retryButton = find.descendant(
          of: snackbar,
          matching: find.text('Reintentar'),
        );

        expect(retryButton, findsOneWidget);

        // =====================================================
        // 6. COMPROBAR EL REINTENTO
        // =====================================================

        await tester.tap(retryButton);
        await tester.pumpAndSettle();

        // Reintentar envía MovementsStarted, lo que provoca
        // una nueva consulta mediante loadSummary().
        expect(repository.loadCount, 2);

        // La nueva consulta funciona correctamente.
        expect(bloc.state, isA<MovementsReady>());

        final ready = bloc.state as MovementsReady;

        // La cantidad de movimientos no cambia.
        expect(ready.summary.movements.length, 1);

        // El saldo original permanece intacto.
        expect(ready.summary.balance, 100.00);

        // =====================================================
        // 7. COMPROBACIONES FINALES
        // =====================================================

        expect(find.byType(BalanceCard), findsOneWidget);

        expect(
          find.byKey(const Key('movement_amount_mov_inicial')),
          findsOneWidget,
        );

        // La operación fallida no creó ningún registro.
        expect(
          ready.summary.movements.any((movement) => movement.id == nuevo.id),
          isFalse,
        );

        // El error anterior ya no debe mostrarse.
        expect(find.byKey(const Key('movement_error_snackbar')), findsNothing);
      },
    );
  });
}
