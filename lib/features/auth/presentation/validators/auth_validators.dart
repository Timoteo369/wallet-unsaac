/// Validaciones compartidas por los formularios
/// de inicio de sesión y registro.
abstract final class AuthValidators {
  /// Expresión regular básica para validar el correo.
  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  /// Comprueba que el correo no esté vacío y tenga
  /// un formato válido.
  static String? email(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Ingresa tu correo.';
    }

    if (!_emailPattern.hasMatch(email)) {
      return 'Ingresa un correo válido.';
    }

    return null;
  }

  /// Comprueba que la contraseña tenga al menos
  /// seis caracteres.
  static String? password(String? value) {
    final password = value ?? '';

    if (password.isEmpty) {
      return 'Ingresa tu contraseña.';
    }

    if (password.length < 6) {
      return 'Usa al menos 6 caracteres.';
    }

    return null;
  }

  /// Verifica que la confirmación coincida
  /// exactamente con la contraseña original.
  static String? confirmPassword(String? value, String password) {
    final confirmation = value ?? '';

    if (confirmation.isEmpty) {
      return 'Confirma tu contraseña.';
    }

    if (confirmation != password) {
      return 'Las contraseñas no coinciden.';
    }

    return null;
  }
}
