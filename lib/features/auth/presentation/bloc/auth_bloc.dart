import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/auth_failure.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_user.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// BLoC encargado de gestionar la sesión del usuario.
///
/// Escucha los cambios de sesión del repositorio y transforma
/// las solicitudes de autenticación en estados para la interfaz.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  // Constructor público utilizado para inyectar el repositorio.
  AuthBloc({required AuthRepository repository}) : this._(repository);

  // Constructor interno que inicializa directamente el atributo privado.
  AuthBloc._(this._repository) : super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(_onLogin);
    on<AuthRegisterRequested>(_onRegister);
    on<AuthLogoutRequested>(_onLogout);
  }

  final AuthRepository _repository;

  /// Inicia la observación de la sesión actual.
  ///
  /// Firebase puede restaurar una sesión anterior.
  /// El BLoC escucha cada cambio y actualiza su estado.
  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());

    try {
      await emit.forEach<AuthUser?>(
        _repository.authStateChanges(),
        onData: _stateForUser,
      );
    } on AuthException catch (error) {
      if (emit.isDone) return;

      emit(AuthUnauthenticated(message: error.message));
    } on Exception {
      if (emit.isDone) return;

      emit(const AuthUnauthenticated(message: AuthMessages.network));
    }
  }

  /// Procesa una solicitud de inicio de sesión.
  Future<void> _onLogin(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state is AuthLoading) return;

    emit(const AuthLoading());

    try {
      final user = await _repository.signIn(
        email: event.email,
        password: event.password,
      );

      if (emit.isDone) return;

      emit(AuthAuthenticated(user));
    } on AuthException catch (error) {
      if (emit.isDone) return;

      emit(AuthUnauthenticated(message: error.message));
    } on Exception {
      if (emit.isDone) return;

      emit(const AuthUnauthenticated(message: AuthMessages.unknown));
    }
  }

  /// Procesa el registro de una cuenta nueva.
  Future<void> _onRegister(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state is AuthLoading) return;

    emit(const AuthLoading());

    try {
      final user = await _repository.register(
        email: event.email,
        password: event.password,
      );

      if (emit.isDone) return;

      emit(AuthAuthenticated(user));
    } on AuthException catch (error) {
      if (emit.isDone) return;

      emit(AuthUnauthenticated(message: error.message));
    } on Exception {
      if (emit.isDone) return;

      emit(const AuthUnauthenticated(message: AuthMessages.unknown));
    }
  }

  /// Procesa el cierre de sesión.
  ///
  /// Si el cierre falla, se restaura el estado autenticado
  /// para no mostrar incorrectamente la pantalla de acceso.
  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state is AuthLoading) return;

    final previous = state;

    emit(const AuthLoading());

    try {
      await _repository.signOut();

      if (emit.isDone) return;

      emit(const AuthUnauthenticated());
    } on AuthException catch (error) {
      _restoreAfterLogoutFailure(emit, previous, error.message);
    } on Exception {
      _restoreAfterLogoutFailure(emit, previous, AuthMessages.unknown);
    }
  }

  /// Convierte los cambios de sesión en estados del BLoC.
  AuthState _stateForUser(AuthUser? user) {
    return user == null ? const AuthUnauthenticated() : AuthAuthenticated(user);
  }

  /// Conserva al usuario autenticado cuando falla el cierre.
  void _restoreAfterLogoutFailure(
    Emitter<AuthState> emit,
    AuthState previous,
    String message,
  ) {
    if (emit.isDone) return;

    if (previous is AuthAuthenticated) {
      emit(AuthAuthenticated(previous.user, message: message));
    } else {
      emit(AuthUnauthenticated(message: message));
    }
  }
}
