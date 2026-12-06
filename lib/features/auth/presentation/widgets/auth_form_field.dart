import 'package:material_ui/material_ui.dart';

/// Campo de texto reutilizable para autenticación.
///
/// Centraliza el diseño, la validación y las opciones
/// de los formularios de acceso y registro.
class AuthFormField extends StatelessWidget {
  const AuthFormField({
    super.key,
    required this.controller,
    required this.label,
    required this.validator,
    required this.icon,
    this.keyboardType,
    this.obscureText = false,
    this.textInputAction,
    this.autofillHints,
    this.suffixIcon,
    this.onFieldSubmitted,
  });

  /// Controlador del contenido del campo.
  final TextEditingController controller;

  /// Etiqueta visible.
  final String label;

  /// Función que valida el contenido.
  final String? Function(String?) validator;

  /// Icono ubicado al inicio del campo.
  final IconData icon;

  /// Tipo de teclado utilizado.
  final TextInputType? keyboardType;

  /// Oculta el texto cuando se introduce una contraseña.
  final bool obscureText;

  /// Acción del teclado.
  final TextInputAction? textInputAction;

  /// Sugerencias de autocompletado.
  final Iterable<String>? autofillHints;

  /// Icono opcional al final del campo.
  final Widget? suffixIcon;

  /// Acción al enviar el contenido.
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      onFieldSubmitted: onFieldSubmitted,

      // Valida después de la interacción del usuario.
      autovalidateMode: AutovalidateMode.onUserInteraction,

      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: scheme.surfaceContainerLowest,

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
    );
  }
}
