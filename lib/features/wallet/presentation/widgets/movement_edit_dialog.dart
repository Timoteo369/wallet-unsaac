import 'package:material_ui/material_ui.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Formulario para modificar el título y monto de un movimiento.
///
/// Recibe el movimiento original y devuelve una copia actualizada.
/// No accede directamente al repositorio ni al BLoC.
class MovementEditDialog extends StatefulWidget {
  const MovementEditDialog({super.key, required this.movement});

  final Movement movement;

  @override
  State<MovementEditDialog> createState() => _MovementEditDialogState();
}

class _MovementEditDialogState extends State<MovementEditDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _amountController;

  @override
  void initState() {
    super.initState();

    // Cargar los valores originales en el formulario.
    _titleController = TextEditingController(text: widget.movement.title);

    _amountController = TextEditingController(
      text: widget.movement.amount.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    // Liberar los controladores cuando se cierre el diálogo.
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  /// Validar los campos y devolver el movimiento corregido.
  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final title = _titleController.text.trim();

    // Aceptar tanto punto como coma decimal.
    final amount = double.parse(
      _amountController.text.trim().replaceAll(',', '.'),
    );

    // Conservar ID, categoría, tipo y fecha originales.
    final updatedMovement = widget.movement.copyWith(
      title: title,
      amount: amount,
    );

    // Devolver el resultado a la pantalla principal.
    Navigator.of(context).pop(updatedMovement);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar movimiento'),

      content: SingleChildScrollView(
        child: SizedBox(
          width: 360,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Campo para modificar el título.
                TextFormField(
                  key: const Key('edit_movement_title_field'),
                  controller: _titleController,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Título',
                    prefixIcon: Icon(Icons.edit_note_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingresa un título.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // Campo para modificar el monto.
                TextFormField(
                  key: const Key('edit_movement_amount_field'),
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Monto (S/)',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingresa un monto.';
                    }

                    final amount = double.tryParse(
                      value.trim().replaceAll(',', '.'),
                    );

                    if (amount == null || !amount.isFinite || amount <= 0) {
                      return 'Ingresa un monto válido mayor que cero.';
                    }

                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),

      actions: [
        TextButton(
          key: const Key('cancel_movement_edit'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),

        FilledButton(
          key: const Key('save_movement_edit'),
          onPressed: _save,
          child: const Text('Guardar cambios'),
        ),
      ],
    );
  }
}
