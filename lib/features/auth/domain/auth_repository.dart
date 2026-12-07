import 'auth_user.dart';

/// Contrato de autenticación.
///
/// La aplicación depende de esta abstracción, no directamente
/// de Firebase. Permite usar implementaciones reales o simuladas.
abstract interface class AuthRepository {
  /// Devuelve el usuario autenticado actualmente.
  /// Retorna null cuando no existe una sesión activa.
  AuthUser? get currentUser;

  /// Observa el estado inicial y los cambios de sesión.
  /// Emite un AuthUser cuando hay sesión o null si no la hay.
  Stream<AuthUser?> authStateChanges();

  /// Inicia sesión mediante correo electrónico y contraseña.
  Future<AuthUser> signIn({required String email, required String password});

  /// Registra una cuenta utilizando correo y contraseña.
  Future<AuthUser> register({required String email, required String password});

  /// Actualiza el nombre visible del usuario autenticado.
  ///
  /// Devuelve la entidad actualizada conservando su UID y correo.
  Future<AuthUser> updateDisplayName(String name);

  /// Cierra la sesión del usuario actual.
  Future<void> signOut();

  /// Solicita el envío de un correo para restablecer la contraseña.
  ///
  /// No requiere que el usuario tenga una sesión activa.
  /// No devuelve información sobre la existencia de la cuenta.
  Future<void> sendPasswordResetEmail({required String email});
}
