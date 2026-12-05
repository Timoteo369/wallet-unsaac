import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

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
/// Permite indicar si se está guardando un movimiento
/// sin ocultar el saldo ni la lista de movimientos.
final class MovementsReady extends MovementsState {
  const MovementsReady(this.summary, {this.isSaving = false});

  /// Resumen financiero actual.
  final WalletSummary summary;

  /// Indica si existe una operación de guardado en curso.
  final bool isSaving;

  /// Crea un nuevo estado conservando los valores
  /// que no necesitan modificarse.
  MovementsReady copyWith({WalletSummary? summary, bool? isSaving}) {
    return MovementsReady(
      summary ?? this.summary,
      isSaving: isSaving ?? this.isSaving,
    );
  }

  /// La comparación debe considerar tanto el resumen
  /// como el estado del guardado.
  @override
  List<Object?> get props => [summary, isSaving];
}

/// Representa una operación fallida.
///
/// Guarda un mensaje comprensible para mostrar al usuario,
/// en lugar de exponer la excepción técnica directamente.
final class MovementsFailure extends MovementsState {
  const MovementsFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
