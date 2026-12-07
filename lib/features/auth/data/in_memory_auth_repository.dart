import 'dart:async';

import 'package:wallet_unsaac/core/config/demo_credentials.dart';

import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// Implementación local del repositorio de autenticación.
///
/// Se utiliza exclusivamente para demostraciones y pruebas.
/// No almacena información de manera persistente.
class InMemoryAuthRepository implements AuthRepository {
  InMemoryAuthRepository({this.latency = const Duration(milliseconds: 250)}) {
    // Inicializa una cuenta de demostración.
    final demo = AuthUser(
      uid: 'local-demo',
      email: DemoCredentials.email,
      displayName: 'Estudiante UNSAAC',
    );

    final key = _normalize(demo.email);

    _users[key] = demo;
    _passwords[key] = DemoCredentials.password;
  }

  /// Tiempo de respuesta simulado.
  final Duration latency;

  /// Usuarios registrados durante la ejecución.
  final Map<String, AuthUser> _users = {};

  /// Contraseñas temporales para la demostración local.
  final Map<String, String> _passwords = {};

  /// Notifica los cambios de autenticación.
  final StreamController<AuthUser?> _changes =
      StreamController<AuthUser?>.broadcast();

  /// Usuario que tiene la sesión activa.
  AuthUser? _currentUser;

  @override
  AuthUser? get currentUser => _currentUser;

  /// Emite primero la sesión actual y luego sus cambios.
  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _currentUser;
    yield* _changes.stream;
  }

  /// Comprueba las credenciales almacenadas en memoria.
  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    await _simulateNetwork();

    final key = _normalize(email);
    final user = _users[key];

    if (user == null || _passwords[key] != password) {
      throw const AuthException(
        AuthFailureReason.invalidCredentials,
        AuthMessages.invalidCredentials,
      );
    }

    _currentUser = user;
    _changes.add(user);

    return user;
  }

  /// Registra temporalmente una cuenta nueva.
  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) async {
    await _simulateNetwork();

    final key = _normalize(email);

    // Evita registrar dos cuentas con el mismo correo.
    if (_users.containsKey(key)) {
      throw const AuthException(
        AuthFailureReason.emailAlreadyInUse,
        AuthMessages.emailAlreadyInUse,
      );
    }

    // Valida la longitud mínima de la contraseña.
    if (password.length < 6) {
      throw const AuthException(
        AuthFailureReason.weakPassword,
        AuthMessages.weakPassword,
      );
    }

    final user = AuthUser(uid: 'local-${_users.length + 1}', email: key);

    _users[key] = user;
    _passwords[key] = password;

    _currentUser = user;
    _changes.add(user);

    return user;
  }

  /// Simula una solicitud de recuperación de contraseña.
  ///
  /// No envía correos electrónicos reales.
  /// Responde de la misma manera para cualquier cuenta,
  /// evitando revelar si el correo está registrado.
  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    await _simulateNetwork();

    // No consultamos _users ni _passwords.
    // Tampoco modificamos _currentUser.
    //
    // La validación del formato se realizará
    // antes de enviar la solicitud desde la interfaz.
  }

  /// Cierra la sesión activa.
  @override
  Future<void> signOut() async {
    await _simulateNetwork();

    _currentUser = null;
    _changes.add(null);
  }

  /// Normaliza los correos para realizar comparaciones.
  String _normalize(String email) => email.trim().toLowerCase();

  /// Simula la latencia de una petición de red.
  Future<void> _simulateNetwork() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
  }

  /// Libera los recursos utilizados por el repositorio.
  Future<void> dispose() => _changes.close();
}
