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

/// Representa el fallo de una operación financiera.
///
/// Conserva un mensaje comprensible para el usuario.
///
/// Cuando existe un resumen previo, lo mantiene disponible
/// para que la interfaz no pierda el historial durante un error.
///
/// Si summary es null, significa que no hay un historial
/// disponible para mostrar, como sucede cuando falla
/// la carga inicial.
final class MovementsFailure extends MovementsState {
  const MovementsFailure(this.message, {this.summary});

  /// Mensaje de error que se presentará al usuario.
  final String message;

  /// Último resumen financiero disponible.
  ///
  /// Es null si todavía no se cargaron movimientos.
  final WalletSummary? summary;

  /// Indica si podemos conservar el historial en pantalla.
  bool get hasPreviousSummary => summary != null;

  /// Compara tanto el mensaje como el resumen conservado.
  @override
  List<Object?> get props => [message, summary];
}
