import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';
import 'firebase_auth_error_mapper.dart';

/// Implementación de autenticación mediante Firebase.
///
/// La aplicación trabaja con AuthUser y AuthRepository,
/// evitando depender del SDK fuera de la capa de datos.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({fb.FirebaseAuth? auth})
    : _auth = auth ?? fb.FirebaseAuth.instance;

  final fb.FirebaseAuth _auth;

  /// Obtiene el usuario actualmente autenticado.
  @override
  AuthUser? get currentUser => _toAuthUser(_auth.currentUser);

  /// Escucha los cambios de sesión emitidos por Firebase.
  @override
  Stream<AuthUser?> authStateChanges() {
    return _auth.authStateChanges().map(_toAuthUser);
  }

  /// Inicia sesión con correo electrónico y contraseña.
  @override
  Future<AuthUser> signIn({required String email, required String password}) {
    return _authenticate(
      () => _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      ),
    );
  }

  /// Registra una cuenta nueva en Firebase Authentication.
  @override
  Future<AuthUser> register({required String email, required String password}) {
    return _authenticate(
      () => _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      ),
    );
  }

  /// Actualiza el nombre del usuario en Firebase Authentication.
  @override
  Future<AuthUser> updateDisplayName(String name) async {
    final normalizedName = name.trim();

    // Impide guardar un nombre vacío.
    if (normalizedName.isEmpty) {
      throw const AuthException(
        AuthFailureReason.unknown,
        'El nombre no puede estar vacío.',
      );
    }

    // Solo los usuarios autenticados pueden modificar su perfil.
    final user = _auth.currentUser;

    if (user == null) {
      throw const AuthException(
        AuthFailureReason.invalidCredentials,
        'Debes iniciar sesión para modificar tu perfil.',
      );
    }

    try {
      // Guarda el nombre en el perfil de Firebase.
      await user.updateDisplayName(normalizedName);

      // Recupera los datos actualizados del servidor.
      await user.reload();

      final updatedUser = _auth.currentUser;

      if (updatedUser == null) {
        throw const AuthException(
          AuthFailureReason.unknown,
          'No se pudo recuperar el perfil actualizado.',
        );
      }

      // Devuelve una nueva entidad independiente de Firebase.
      return _toAuthUser(updatedUser)!;
    } on fb.FirebaseAuthException catch (error) {
      throw FirebaseAuthErrorMapper.map(error);
    }
  }

  /// Cierra la sesión activa.
  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on fb.FirebaseAuthException catch (error) {
      throw FirebaseAuthErrorMapper.map(error);
    }
  }

  /// Solicita a Firebase el envío del correo de recuperación.
  ///
  /// No revela si el correo pertenece a una cuenta existente.
  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on fb.FirebaseAuthException catch (error) {
      // Algunas configuraciones de Firebase pueden devolver
      // user-not-found. No exponemos ese dato al usuario.
      if (error.code == 'user-not-found') {
        return;
      }

      // Los demás errores se traducen al dominio.
      throw FirebaseAuthErrorMapper.map(error);
    }
  }

  /// Ejecuta el acceso o registro y traduce los errores.
  Future<AuthUser> _authenticate(
    Future<fb.UserCredential> Function() action,
  ) async {
    try {
      final credential = await action();
      final user = credential.user;

      if (user == null) {
        throw const AuthException(
          AuthFailureReason.unknown,
          AuthMessages.unknown,
        );
      }

      return _toAuthUser(user)!;
    } on fb.FirebaseAuthException catch (error) {
      throw FirebaseAuthErrorMapper.map(error);
    }
  }

  /// Transforma un usuario del SDK en una entidad del dominio.
  AuthUser? _toAuthUser(fb.User? user) {
    if (user == null) return null;

    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
    );
  }
}
