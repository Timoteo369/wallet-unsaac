/// Credenciales de demostración utilizadas exclusivamente
/// por el repositorio de autenticación en memoria.
///
/// No representan una cuenta real de Firebase y no deben
/// utilizarse como autenticación de producción.
abstract final class DemoCredentials {
  /// Correo electrónico de la cuenta de prueba.
  static const String email = 'demo@example.com';

  /// Contraseña de la cuenta de prueba.
  static const String password = String.fromEnvironment('WALLET_DEMO_PASSWORD');
}
