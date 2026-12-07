import 'package:wallet_unsaac/features/auth/domain/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';

/// Repositorio falso para pruebas unitarias.
///
/// Permite simular usuarios, operaciones exitosas y fallos
/// sin inicializar Firebase Authentication.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.user,
    this.signInResult,
    this.registerResult,
    this.signInError,
    this.registerError,
    this.signOutError,
    this.updateDisplayNameError,
    this.authStream,
  });

  AuthUser? user;
  AuthUser? signInResult;
  AuthUser? registerResult;

  Object? signInError;
  Object? registerError;
  Object? signOutError;

  /// Permite simular un fallo durante la recuperación.
  Object? passwordResetError;

  /// Registra el último correo solicitado en las pruebas.
  String? lastPasswordResetEmail;

  /// Permite simular errores al actualizar el perfil.
  Object? updateDisplayNameError;

  final Stream<AuthUser?>? authStream;

  @override
  AuthUser? get currentUser => user;

  /// Stream controlado para comprobar la restauración de sesión.
  ///
  /// Stream.value emite una vez y permite que AuthStarted
  /// reciba una respuesta predecible durante la prueba.
  @override
  Stream<AuthUser?> authStateChanges() {
    return authStream ?? Stream<AuthUser?>.value(user);
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    if (signInError != null) {
      throw signInError!;
    }

    final result = signInResult ?? user;

    if (result == null) {
      throw StateError('No se configuró un usuario de prueba.');
    }

    user = result;
    return result;
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) async {
    if (registerError != null) {
      throw registerError!;
    }

    final result = registerResult ?? user;

    if (result == null) {
      throw StateError('No se configuró un usuario de registro.');
    }

    user = result;
    return result;
  }

  /// Simula el envío de recuperación de contraseña.
  ///
  /// Permite comprobar las llamadas del AuthBloc
  /// sin utilizar Firebase real.
  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    lastPasswordResetEmail = email;

    if (passwordResetError != null) {
      throw passwordResetError!;
    }
  }

  /// Simula la actualización del nombre del usuario.
  ///
  /// Permite probar el BLoC sin conectarse a Firebase.
  @override
  Future<AuthUser> updateDisplayName(String name) async {
    // Permite simular un fallo definido por la prueba.
    if (updateDisplayNameError != null) {
      throw updateDisplayNameError!;
    }

    // Elimina espacios innecesarios.
    final normalizedName = name.trim();

    // No se admiten nombres vacíos.
    if (normalizedName.isEmpty) {
      throw const AuthException(
        AuthFailureReason.unknown,
        'El nombre no puede estar vacío.',
      );
    }

    // Comprueba que exista una sesión activa.
    final previousUser = user;

    if (previousUser == null) {
      throw const AuthException(
        AuthFailureReason.invalidCredentials,
        'Debes iniciar sesión para modificar tu perfil.',
      );
    }

    // Crea una entidad nueva conservando la identidad.
    final updatedUser = AuthUser(
      uid: previousUser.uid,
      email: previousUser.email,
      displayName: normalizedName,
    );

    // Actualiza el usuario almacenado en el repositorio falso.
    user = updatedUser;

    return updatedUser;
  }

  @override
  Future<void> signOut() async {
    if (signOutError != null) {
      throw signOutError!;
    }

    user = null;
  }
}
