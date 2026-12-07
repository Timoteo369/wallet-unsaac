import 'package:equatable/equatable.dart';

import '../../domain/auth_user.dart';

/// Clase base de los estados de autenticación.
///
/// Todos los estados pueden compararse por valor gracias a Equatable.
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => const [];
}

/// Estado inicial, antes de consultar la sesión.
final class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Indica que hay una operación de autenticación en curso.
final class AuthLoading extends AuthState {
  const AuthLoading();
}

/// Existe una sesión de usuario activa.
final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user, {this.message});

  /// Usuario que tiene la sesión activa.
  final AuthUser user;

  /// Mensaje opcional, por ejemplo, si falla el cierre de sesión.
  final String? message;

  @override
  List<Object?> get props => [user, message];
}

/// No existe una sesión de usuario activa.
///
/// Permite distinguir entre una ausencia normal de sesión
/// y una interrupción inesperada de una sesión anterior.
final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({
    this.message,
    this.sessionEndedUnexpectedly = false,
  });

  /// Mensaje opcional para comunicar errores o advertencias.
  final String? message;

  /// Indica si una sesión previamente activa se perdió
  /// sin que el usuario solicitara cerrar sesión.
  ///
  /// No significa necesariamente que un token haya expirado.
  final bool sessionEndedUnexpectedly;

  /// Incluye ambos atributos en la comparación por valor.
  @override
  List<Object?> get props => [message, sessionEndedUnexpectedly];
}
