import 'package:equatable/equatable.dart';

/// Representa la identidad mínima de un usuario autenticado.
///
/// Esta entidad no depende directamente de Firebase.
class AuthUser extends Equatable {
  const AuthUser({required this.uid, required this.email, this.displayName});

  /// Identificador único del usuario.
  final String uid;

  /// Correo electrónico asociado a la cuenta.
  final String email;

  /// Nombre visible del usuario, si está disponible.
  final String? displayName;

  /// Inicial que puede mostrarse en el avatar.
  String get initial {
    final source = (displayName?.trim().isNotEmpty ?? false)
        ? displayName!.trim()
        : email.trim();

    if (source.isEmpty) return '?';

    return source.substring(0, 1).toUpperCase();
  }

  /// Nombre que se mostrará en la interfaz.
  String get label =>
      (displayName?.trim().isNotEmpty ?? false) ? displayName!.trim() : email;

  @override
  List<Object?> get props => [uid, email, displayName];
}
