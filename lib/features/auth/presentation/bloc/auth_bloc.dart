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

  /// Indica si el BLoC ha identificado una sesión activa.
  ///
  /// No almacena tokens ni credenciales de Firebase.
  bool _hasActiveSession = false;

  /// Permite distinguir un cierre solicitado por el usuario
  /// de una pérdida inesperada de autenticación.
  bool _voluntaryLogoutInProgress = false;

  /// Mensaje que se mostrará al perder una sesión activa.
  static const String sessionInterruptedMessage =
      'Tu sesión ha terminado inesperadamente. '
      'Vuelve a iniciar sesión para continuar.';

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

      // Existe una sesión autenticada.
      _hasActiveSession = true;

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

      // Existe una sesión autenticada.
      _hasActiveSession = true;

      emit(AuthAuthenticated(user));
    } on AuthException catch (error) {
      if (emit.isDone) return;

      emit(AuthUnauthenticated(message: error.message));
    } on Exception {
      if (emit.isDone) return;

      emit(const AuthUnauthenticated(message: AuthMessages.unknown));
    }
  }

  /// Procesa el cierre voluntario de sesión.
  ///
  /// Una solicitud iniciada por el usuario no debe generar
  /// la advertencia de pérdida inesperada de sesión.
  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state is AuthLoading) return;

    // Guardamos el estado para restaurarlo si ocurre un error.
    final previous = state;

    // Identificamos que el usuario solicitó el cierre.
    _voluntaryLogoutInProgress = true;

    emit(const AuthLoading());

    try {
      await _repository.signOut();

      if (emit.isDone) return;

      // La sesión terminó de forma voluntaria.
      _hasActiveSession = false;

      // No mostramos una advertencia de expiración.
      emit(const AuthUnauthenticated());
    } on AuthException catch (error) {
      // Si falla el cierre, conservamos el estado anterior.
      _hasActiveSession = previous is AuthAuthenticated;

      _restoreAfterLogoutFailure(emit, previous, error.message);
    } on Exception {
      _hasActiveSession = previous is AuthAuthenticated;

      _restoreAfterLogoutFailure(emit, previous, AuthMessages.unknown);
    } finally {
      // El indicador deja de estar activo cuando termina
      // la operación, independientemente de su resultado.
      _voluntaryLogoutInProgress = false;
    }
  }

  /// Interpreta los cambios de sesión del repositorio.
  ///
  /// Distingue entre:
  /// - Inicio sin sesión.
  /// - Cierre voluntario.
  /// - Pérdida inesperada de una sesión previamente activa.
  AuthState _stateForUser(AuthUser? user) {
    // Caso 1: Firebase informa que existe un usuario.
    if (user != null) {
      _hasActiveSession = true;

      return AuthAuthenticated(user);
    }

    // Caso 2: Firebase informa que ya no existe sesión.
    //
    // Es inesperado únicamente si antes había una sesión
    // y no estamos procesando un cierre voluntario.
    final unexpected = _hasActiveSession && !_voluntaryLogoutInProgress;

    // Ya no tenemos una sesión activa.
    _hasActiveSession = false;

    if (unexpected) {
      return const AuthUnauthenticated(
        message: sessionInterruptedMessage,
        sessionEndedUnexpectedly: true,
      );
    }

    // Inicio sin sesión o cierre voluntario.
    return const AuthUnauthenticated();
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
