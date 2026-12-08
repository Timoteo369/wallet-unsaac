import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/balance_card.dart';

/// Repositorio simulado que permite controlar cuándo finaliza
/// el registro de un movimiento.
///
/// Utiliza Completer para mantener pendiente la operación de
/// guardado sin depender de retrasos artificiales.
class _DeferredSavingRepository implements WalletRepository {
  _DeferredSavingRepository(List<Movement> initialMovements)
    : _movements = List<Movement>.of(initialMovements);

  final List<Movement> _movements;

  /// Permite finalizar manualmente la operación de guardado.
  final Completer<void> saveCompleter = Completer<void>();

  /// Devuelve una copia inmutable del historial.
  WalletSummary get _summary =>
      WalletSummary(movements: List<Movement>.unmodifiable(_movements));

  @override
  Future<WalletSummary> loadSummary() async {
    return _summary;
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    // Esperar hasta que la prueba autorice el guardado.
    await saveCompleter.future;

    // Registrar el movimiento una sola vez.
    _movements.add(movement);

    // Devolver el resumen actualizado.
    return _summary;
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
  group('Reto 2 - Indicador de guardado', () {
    testWidgets(
      'Muestra Guardando sin ocultar el historial y lo retira al finalizar',
      (tester) async {
        // Ampliar el área visible de la prueba para mostrar
        // el saldo, los controles de filtrado y el historial.
        await tester.binding.setSurfaceSize(const Size(800, 1400));

        // Restaurar el tamaño original al terminar la prueba.
        addTearDown(() => tester.binding.setSurfaceSize(null));
        // =====================================================
        // 1. PREPARACIÓN DE LOS DATOS
        // =====================================================

        // Movimiento existente antes del guardado.
        final original = Movement(
          id: 'mov_inicial',
          title: 'Ingreso inicial',
          category: 'Trabajo',
          amount: 100.00,
          type: MovementType.income,
          date: DateTime(2026, 12, 5),
        );

        // Movimiento que se registrará durante la prueba.
        final nuevo = Movement(
          id: 'mov_nuevo',
          title: 'Ingreso adicional',
          category: 'Trabajo',
          amount: 30.00,
          type: MovementType.income,
          date: DateTime(2026, 12, 5),
        );

        // Repositorio con un movimiento inicial.
        final repository = _DeferredSavingRepository([original]);

        // Referencia al BLoC utilizado por la pantalla.
        late MovementsBloc bloc;

        // =====================================================
        // 2. CONSTRUCCIÓN DE LA INTERFAZ
        // =====================================================

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              // Gestor del tema.
              BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),

              // Gestor de privacidad.
              BlocProvider<PrivacyCubit>(create: (_) => PrivacyCubit()),

              // BLoC de movimientos con repositorio simulado.
              BlocProvider<MovementsBloc>(
                lazy: false,
                create: (_) {
                  bloc = MovementsBloc(repository: repository)
                    ..add(const MovementsStarted());

                  return bloc;
                },
              ),
            ],

            child: const MaterialApp(
              home: WalletHomePage(
                firebaseStatus: FirebaseStatus.notConfigured(),
              ),
            ),
          ),
        );

        // =====================================================
        // 3. PRIMERA ETAPA: ANTES DEL GUARDADO
        // =====================================================

        // Esperar a que finalice la carga inicial.
        await tester.pumpAndSettle();

        // El BLoC debe estar preparado.
        expect(bloc.state, isA<MovementsReady>());

        final initialState = bloc.state as MovementsReady;

        expect(initialState.isSaving, isFalse);
        expect(initialState.summary.movements.length, 1);
        expect(initialState.summary.balance, 100.00);

        // El indicador de guardado no debe aparecer.
        expect(find.byKey(const Key('movement_saving_progress')), findsNothing);

        expect(find.byKey(const Key('movement_saving_text')), findsNothing);

        // El saldo debe permanecer visible.
        expect(find.byType(BalanceCard), findsOneWidget);

        // Llevar el historial a la zona visible de la prueba.
        await tester.scrollUntilVisible(
          find.byKey(const Key('movement_amount_mov_inicial')),
          150.0,
          scrollable: find.byType(Scrollable).first,
        );

        await tester.pumpAndSettle();

        // El movimiento inicial debe estar visible.
        expect(
          find.byKey(const Key('movement_amount_mov_inicial')),
          findsOneWidget,
        );

        // =====================================================
        // 4. SEGUNDA ETAPA: DURANTE EL GUARDADO
        // =====================================================

        // Solicitar el registro del nuevo movimiento.
        bloc.add(MovementAdded(nuevo));

        // Permitir que el BLoC procese el evento.
        await tester.pump();

        // Permitir que BlocBuilder reconstruya la pantalla.
        //
        // No utilizamos pumpAndSettle mientras el indicador
        // está activo porque tiene una animación continua.
        await tester.pump(const Duration(milliseconds: 100));

        // Verificar el estado intermedio.
        expect(bloc.state, isA<MovementsReady>());

        final savingState = bloc.state as MovementsReady;

        // El indicador de guardado debe estar activado.
        expect(savingState.isSaving, isTrue);

        // El resumen todavía contiene el movimiento original.
        expect(savingState.summary.movements.length, 1);

        expect(savingState.summary.balance, 100.00);

        // Verificar la barra de progreso.
        expect(
          find.byKey(const Key('movement_saving_progress')),
          findsOneWidget,
        );

        // Verificar el mensaje de guardado.
        expect(find.byKey(const Key('movement_saving_text')), findsOneWidget);

        expect(find.text('Guardando...'), findsOneWidget);

        // El saldo no debe desaparecer.
        expect(find.byType(BalanceCard), findsOneWidget);

        // El movimiento existente permanece visible.
        expect(
          find.byKey(const Key('movement_amount_mov_inicial')),
          findsOneWidget,
        );

        // El movimiento nuevo aún no está registrado.
        expect(
          savingState.summary.movements.any(
            (movement) => movement.id == 'mov_nuevo',
          ),
          isFalse,
        );

        // =====================================================
        // 5. TERCERA ETAPA: GUARDADO COMPLETADO
        // =====================================================

        // Finalizar la operación pendiente.
        // IMPORTANTE: complete() se ejecuta una sola vez.
        repository.saveCompleter.complete();

        // Esperar a que el BLoC actualice la interfaz.
        await tester.pumpAndSettle();

        // Verificar el estado final del BLoC.
        expect(bloc.state, isA<MovementsReady>());

        final ready = bloc.state as MovementsReady;

        // El guardado debe haber terminado.
        expect(ready.isSaving, isFalse);

        // Deben existir dos movimientos.
        expect(ready.summary.movements.length, 2);

        // El movimiento original conserva su posición.
        expect(ready.summary.movements.first.id, original.id);

        // El nuevo movimiento fue registrado.
        expect(ready.summary.movements.last.id, nuevo.id);

        expect(ready.summary.movements.last.amount, 30.00);

        // Verificar que el saldo se actualizó.
        // Saldo inicial: S/ 100.00
        // Nuevo ingreso:  S/ 30.00
        // Saldo final:    S/ 130.00
        expect(ready.summary.balance, 130.00);

        // =====================================================
        // 6. VERIFICACIÓN FINAL DE LA INTERFAZ
        // =====================================================

        // La barra de progreso debe desaparecer.
        expect(find.byKey(const Key('movement_saving_progress')), findsNothing);

        // El mensaje de guardado también desaparece.
        expect(find.byKey(const Key('movement_saving_text')), findsNothing);

        expect(find.text('Guardando...'), findsNothing);

        // El saldo permanece visible.
        expect(find.byType(BalanceCard), findsOneWidget);

        // El movimiento original continúa en la lista.
        expect(
          find.byKey(const Key('movement_amount_mov_inicial')),
          findsOneWidget,
        );

        // Localizar el nuevo movimiento.
        //
        // La pantalla puede tener más contenido que el alto
        // disponible en el entorno de pruebas. Por ello,
        // desplazamos el ListView hasta encontrar el elemento.
        await tester.scrollUntilVisible(
          find.byKey(const Key('movement_amount_mov_nuevo')),
          180.0,
          scrollable: find.byType(Scrollable).first,
        );

        // El nuevo movimiento debe estar visible.
        expect(
          find.byKey(const Key('movement_amount_mov_nuevo')),
          findsOneWidget,
        );

        // Confirmar que el movimiento no se duplicó.
        expect(
          ready.summary.movements
              .where((movement) => movement.id == nuevo.id)
              .length,
          1,
        );
      },
    );
  });
}
