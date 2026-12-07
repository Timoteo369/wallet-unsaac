import 'package:equatable/equatable.dart';

/// Clase base de los eventos de autenticación.
///
/// Cada evento representa una acción que AuthBloc debe procesar.
sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

/// Solicita observar la sesión actual y sus cambios.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

/// Solicita iniciar sesión con correo y contraseña.
final class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

/// Solicita registrar una cuenta nueva.
final class AuthRegisterRequested extends AuthEvent {
  const AuthRegisterRequested({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

/// Solicita cerrar la sesión actual.
final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

/// Solicita el envío de un correo para recuperar la contraseña.
///
/// La interfaz solo proporciona el correo electrónico.
/// El AuthBloc se encargará de llamar al repositorio.
final class AuthPasswordResetRequested extends AuthEvent {
  const AuthPasswordResetRequested({required this.email});

  /// Dirección a la que se solicitará enviar el enlace.
  final String email;

  /// Permite comparar eventos por su contenido.
  @override
  List<Object?> get props => [email];
}

/// Reto 2: solicita actualizar el nombre visible del usuario.
///
/// La interfaz solo comunica la intención.
/// AuthBloc delega la operación al repositorio.
final class AuthDisplayNameUpdateRequested extends AuthEvent {
  const AuthDisplayNameUpdateRequested({required this.name});

  /// Nuevo nombre visible solicitado.
  final String name;

  @override
  List<Object?> get props => [name];
}
