import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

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

/// Solicita vaciar todo el historial de movimientos.
final class MovementsCleared extends MovementsEvent {
  const MovementsCleared();
}
