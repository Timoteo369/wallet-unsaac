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

  @override
  Future<void> signOut() async {
    if (signOutError != null) {
      throw signOutError!;
    }

    user = null;
  }
}
