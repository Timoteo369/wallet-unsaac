import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Filtro de presentación para la lista de movimientos.
///
/// No modifica el resumen financiero ni sus cálculos.
enum MovementFilter {
  /// Mostrar ingresos y egresos.
  all,

  /// Mostrar únicamente los ingresos.
  income,

  /// Mostrar únicamente los egresos.
  expense,
}

/// Clase base de los estados de MovementsBloc.
///
/// La jerarquía sealed garantiza que el Bloc esté
/// en una de las situaciones definidas.
///
/// Equatable permite comparar estados por sus valores.
sealed class MovementsState extends Equatable {
  const MovementsState();

  @override
  List<Object?> get props => const [];
}

/// Estado anterior a la primera carga.
///
/// Todavía no se ha solicitado información al repositorio.
final class MovementsInitial extends MovementsState {
  const MovementsInitial();
}

/// Indica que una operación de lectura está en curso.
final class MovementsLoading extends MovementsState {
  const MovementsLoading();
}

/// Estado que contiene el resumen financiero disponible.
///
/// Permite controlar el guardado de movimientos y aplicar
/// filtros de presentación sin modificar los datos originales.
final class MovementsReady extends MovementsState {
  const MovementsReady(
    this.summary, {
    this.isSaving = false,
    this.isSyncing = false,
    this.filter = MovementFilter.all,
    this.query = '',
  });

  /// Resumen financiero completo.
  ///
  /// Los cálculos de ingresos, egresos y saldo total
  /// siempre utilizan todos los movimientos.
  final WalletSummary summary;

  /// Indica si se está registrando un movimiento.
  final bool isSaving;

  /// An edit is visible while its repository write is still pending.
  final bool isSyncing;

  /// Filtro seleccionado por el usuario.
  final MovementFilter filter;
  final String query;

  /// Devuelve únicamente los movimientos que cumplen
  /// con el filtro seleccionado.
  ///
  /// No modifica los movimientos originales ni el saldo.
  /// La lista resultante es de solo lectura.
  List<Movement> get visibleMovements {
    String normalized(String value) =>
        value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
    final term = normalized(query);
    return List<Movement>.unmodifiable(
      summary.movements.where(
        (movement) =>
            !movement.isDeleted &&
            switch (filter) {
              MovementFilter.all => true,
              MovementFilter.income => movement.isIncome,
              MovementFilter.expense => !movement.isIncome,
            } &&
            (term.isEmpty ||
                normalized(movement.title).contains(term) ||
                normalized(movement.category).contains(term)),
      ),
    );
  }

  /// Crea un nuevo estado conservando las propiedades
  /// que no necesitan actualizarse.
  ///
  /// Permite modificar el resumen, el indicador de guardado
  /// o el filtro sin alterar el estado original.
  MovementsReady copyWith({
    WalletSummary? summary,
    bool? isSaving,
    bool? isSyncing,
    MovementFilter? filter,
    String? query,
  }) {
    return MovementsReady(
      summary ?? this.summary,
      isSaving: isSaving ?? this.isSaving,
      isSyncing: isSyncing ?? this.isSyncing,
      filter: filter ?? this.filter,
      query: query ?? this.query,
    );
  }

  /// Equatable considera los datos financieros,
  /// el estado de guardado y el filtro seleccionado.
  @override
  List<Object?> get props => [summary, isSaving, isSyncing, filter, query];
}

/// Representa un error durante una operación de movimientos.
///
/// Puede conservar el último resumen y filtro disponibles
/// para evitar que una operación fallida borre el contexto.
final class MovementsFailure extends MovementsState {
  const MovementsFailure(
    this.message, {
    this.summary,
    this.filter = MovementFilter.all,
    this.isSyncing = false,
    this.query = '',
  });

  /// Mensaje que explica el error.
  final String message;

  /// Último resumen disponible, si existe.
  final WalletSummary? summary;

  /// Filtro seleccionado antes de producirse el error.
  final MovementFilter filter;
  final String query;
  final bool isSyncing;

  /// Indica si existe información financiera anterior.
  bool get hasPreviousSummary => summary != null;

  @override
  List<Object?> get props => [message, summary, filter, isSyncing, query];
}
