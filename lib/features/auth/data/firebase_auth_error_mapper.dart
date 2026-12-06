import 'package:firebase_auth/firebase_auth.dart';

import '../domain/auth_failure.dart';

/// Traduce los errores técnicos de Firebase Authentication
/// a excepciones propias del dominio de la aplicación.
abstract final class FirebaseAuthErrorMapper {
  static AuthException map(FirebaseAuthException error) {
    final reason = switch (error.code) {
      // Correo electrónico con formato inválido.
      'invalid-email' => AuthFailureReason.invalidEmail,

      // Cuenta deshabilitada por el administrador.
      'user-disabled' => AuthFailureReason.userDisabled,

      // Credenciales inexistentes o incorrectas.
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => AuthFailureReason.invalidCredentials,

      // El correo ya pertenece a una cuenta.
      'email-already-in-use' => AuthFailureReason.emailAlreadyInUse,

      // La contraseña no cumple los requisitos.
      'weak-password' => AuthFailureReason.weakPassword,

      // Email/Password no está habilitado en Firebase.
      'operation-not-allowed' => AuthFailureReason.operationNotAllowed,

      // Firebase bloquea temporalmente nuevos intentos.
      'too-many-requests' => AuthFailureReason.tooManyRequests,

      // No se puede establecer conexión.
      'network-request-failed' => AuthFailureReason.network,

      // Cualquier otro código se trata como error desconocido.
      _ => AuthFailureReason.unknown,
    };

    return AuthException(reason, AuthMessages.forReason(reason));
  }
}
