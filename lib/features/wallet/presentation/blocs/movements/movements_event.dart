import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Clase base de los eventos de MovementsBloc.
///
/// sealed impide declarar subtipos fuera de esta biblioteca.
sealed class MovementsEvent extends Equatable {
  const MovementsEvent();

  @override
  List<Object?> get props => const [];
}

/// Solicita la carga inicial de los movimientos.
final class MovementsStarted extends MovementsEvent {
  const MovementsStarted();
}

/// Solicita registrar un nuevo movimiento.
final class MovementAdded extends MovementsEvent {
  const MovementAdded(this.movement);

  final Movement movement;

  @override
  List<Object?> get props => [movement];
}

/// Solicita eliminar un movimiento mediante su identificador.
final class MovementRemoved extends MovementsEvent {
  const MovementRemoved(this.movementId);

  final String movementId;

  @override
  List<Object?> get props => [movementId];
}

/// Solicita actualizar un movimiento financiero existente.
///
/// El movimiento conserva su identificador original.
/// El repositorio utilizará ese ID para encontrar y reemplazar
/// el registro correspondiente.
final class MovementUpdated extends MovementsEvent {
  const MovementUpdated(this.movement);

  /// Movimiento con los datos actualizados.
  final Movement movement;

  /// Permite comparar eventos por el contenido del movimiento.
  @override
  List<Object?> get props => [movement];
}

/// Solicita vaciar todo el historial de movimientos.
final class MovementsCleared extends MovementsEvent {
  const MovementsCleared();
}

/// Evento que solicita cambiar el filtro de movimientos.
///
/// No modifica los datos almacenados en el repositorio.
/// Únicamente cambia qué movimientos muestra la interfaz.
final class MovementsFilterChanged extends MovementsEvent {
  const MovementsFilterChanged(this.filter);

  /// Nuevo filtro seleccionado por el usuario.
  ///
  /// Valores posibles:
  /// - MovementFilter.all
  /// - MovementFilter.income
  /// - MovementFilter.expense
  final MovementFilter filter;

  /// Permite que Equatable compare eventos por su filtro.
  @override
  List<Object?> get props => [filter];
}
