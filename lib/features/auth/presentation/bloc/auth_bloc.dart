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

    // Reto 1: recuperación de contraseña.
    on<AuthPasswordResetRequested>(_onPasswordReset);

    // Reto 2: edición del nombre visible.
    on<AuthDisplayNameUpdateRequested>(_onDisplayNameUpdate);
  }

  final AuthRepository _repository;

  /// Mensaje genérico de recuperación.
  ///
  /// No permite determinar si una dirección está
  /// registrada en Firebase Authentication.
  static const String passwordResetConfirmation =
      'Si el correo está asociado a una cuenta, recibirás '
      'instrucciones para restablecer tu contraseña.';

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

  /// Reto 1: solicita la recuperación de contraseña.
  ///
  /// La petición se delega al repositorio para que el BLoC
  /// no dependa directamente de Firebase Authentication.
  Future<void> _onPasswordReset(
    AuthPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Evita procesar solicitudes mientras otra operación
    // está en curso o cuando ya existe una sesión activa.
    if (state is AuthLoading || state is AuthAuthenticated) {
      return;
    }

    // Notifica a la interfaz que comenzó la operación.
    emit(const AuthLoading());

    try {
      // Solicita el correo mediante la abstracción del dominio.
      await _repository.sendPasswordResetEmail(email: event.email.trim());

      if (emit.isDone) return;

      // La confirmación no revela si existe la cuenta.
      emit(const AuthUnauthenticated(message: passwordResetConfirmation));
    } on AuthException catch (error) {
      if (emit.isDone) return;

      // Firebase puede informar que el usuario no existe.
      // Nunca mostramos ese dato en una recuperación.
      if (error.reason == AuthFailureReason.invalidCredentials ||
          error.reason == AuthFailureReason.userDisabled ||
          error.reason == AuthFailureReason.emailAlreadyInUse) {
        emit(const AuthUnauthenticated(message: passwordResetConfirmation));
        return;
      }

      // Los problemas operativos, como falta de conexión,
      // se comunican sin revelar información de la cuenta.
      emit(AuthUnauthenticated(message: error.message));
    } on Exception {
      if (emit.isDone) return;

      // Fallo inesperado, sin exponer detalles internos.
      emit(const AuthUnauthenticated(message: AuthMessages.unknown));
    }
  }

  /// Reto 2: actualiza el nombre visible del usuario autenticado.
  ///
  /// Conserva la sesión y comunica a la interfaz
  /// tanto el resultado exitoso como posibles errores.
  Future<void> _onDisplayNameUpdate(
    AuthDisplayNameUpdateRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Solo un usuario autenticado puede modificar su perfil.
    final previousState = state;

    if (previousState is! AuthAuthenticated) {
      return;
    }

    // Una emisión del stream puede interrumpir la edición. Solo esta
    // operación puede completar su propio estado de carga.
    final pending = AuthLoading();
    emit(pending);

    try {
      // Delega la actualización al repositorio.
      final updatedUser = await _repository.updateDisplayName(event.name);

      if (emit.isDone || !identical(state, pending)) return;

      // Firebase puede conservar el mismo UID y correo;
      // únicamente cambia la representación del perfil.
      //
      // Emitimos el nuevo estado explícitamente porque
      // authStateChanges() no garantiza notificar cambios
      // realizados únicamente en displayName.
      emit(
        AuthAuthenticated(
          updatedUser,
          message: 'Nombre actualizado correctamente.',
        ),
      );
    } on AuthException catch (error) {
      if (emit.isDone || !identical(state, pending)) return;

      // Si falla la actualización, el usuario continúa
      // autenticado con la información anterior.
      emit(AuthAuthenticated(previousState.user, message: error.message));
    } on Exception {
      if (emit.isDone || !identical(state, pending)) return;

      // Conservamos la sesión ante un error inesperado.
      emit(
        AuthAuthenticated(previousState.user, message: AuthMessages.unknown),
      );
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
