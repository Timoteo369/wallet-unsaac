import 'package:material_ui/material_ui.dart';

import '../../domain/auth_user.dart';
import 'auth_form_field.dart';

/// Reto 2: formulario para modificar el nombre visible.
///
/// Devuelve el nuevo nombre a la pantalla que abrió el diálogo.
/// No utiliza Firebase ni modifica directamente el repositorio.
class EditDisplayNameDialog extends StatefulWidget {
  const EditDisplayNameDialog({super.key, required this.user});

  /// Usuario cuyo perfil se está editando.
  final AuthUser user;

  @override
  State<EditDisplayNameDialog> createState() => _EditDisplayNameDialogState();
}

class _EditDisplayNameDialogState extends State<EditDisplayNameDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();

    // Se muestra el nombre actual si está disponible.
    _name = TextEditingController(text: widget.user.displayName ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Valida y devuelve el nombre normalizado.
  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final name = _name.text.trim();

    // El diálogo únicamente devuelve los datos.
    // WalletHomePage enviará el evento a AuthBloc.
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar perfil'),

      content: SizedBox(
        width: 320,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Modifica el nombre que aparecerá '
                'en tu billetera.',
              ),

              const SizedBox(height: 16),

              // Campo editable con validación local.
              AuthFormField(
                key: const Key('profile_display_name'),
                controller: _name,
                label: 'Nombre para mostrar',
                icon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'El nombre no puede estar vacío.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 12),

              // El correo es informativo; no se modifica.
              Text(
                widget.user.email,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),

      actions: [
        TextButton(
          key: const Key('profile_cancel'),
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Cancelar'),
        ),

        FilledButton(
          key: const Key('profile_save'),
          onPressed: _save,
          child: const Text('Guardar cambios'),
        ),
      ],
    );
  }
}
