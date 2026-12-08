import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Collects a movement without depending on the bloc or the data source.
class MovementFormSheet extends StatefulWidget {
  const MovementFormSheet({super.key, this.movement, this.initialType});

  final Movement? movement;
  final MovementType? initialType;

  @override
  State<MovementFormSheet> createState() => _MovementFormSheetState();
}

class _MovementFormSheetState extends State<MovementFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _category;
  late final TextEditingController _amount;
  late MovementType _type;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final movement = widget.movement;
    _title = TextEditingController(text: movement?.title ?? '');
    _category = TextEditingController(text: movement?.category ?? '');
    _amount = TextEditingController(
      text: movement == null ? '' : movement.amount.toStringAsFixed(2),
    );
    _type = movement?.type ?? widget.initialType ?? MovementType.expense;
    _date = movement?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _title.dispose();
    _category.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.parse(_amount.text.trim().replaceAll(',', '.'));
    final old = widget.movement;
    final movement = old == null
        ? Movement(
            id: 'tx-${DateTime.now().microsecondsSinceEpoch}',
            title: _title.text.trim(),
            category: _category.text.trim(),
            amount: amount,
            type: _type,
            date: _date,
          )
        : old.copyWith(
            title: _title.text.trim(),
            category: _category.text.trim(),
            amount: amount,
            type: _type,
            date: _date,
          );
    Navigator.of(context).pop(movement);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.movement == null
                    ? 'Nueva transacción'
                    : 'Editar movimiento',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              TextFormField(
                key: const Key('movement_title'),
                controller: _title,
                decoration: const InputDecoration(labelText: 'Título'),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Escribe un título.';
                  if (text.length > 120) return 'Máximo 120 caracteres.';
                  return null;
                },
              ),
              TextFormField(
                key: const Key('movement_category'),
                controller: _category,
                decoration: const InputDecoration(labelText: 'Categoría'),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Escribe una categoría.';
                  if (text.length > 60) return 'Máximo 60 caracteres.';
                  return null;
                },
              ),
              TextFormField(
                key: const Key('movement_amount'),
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Monto',
                  prefixText: 'S/ ',
                ),
                validator: (value) {
                  final amount = double.tryParse(
                    (value ?? '').trim().replaceAll(',', '.'),
                  );
                  if (amount == null ||
                      !amount.isFinite ||
                      amount <= 0 ||
                      amount > 1000000) {
                    return 'Ingresa un monto entre 0 y 1 000 000.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              SegmentedButton<MovementType>(
                segments: const [
                  ButtonSegment(
                    value: MovementType.income,
                    label: Text('Ingreso'),
                  ),
                  ButtonSegment(
                    value: MovementType.expense,
                    label: Text('Egreso'),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (selection) =>
                    setState(() => _type = selection.first),
              ),
              ListTile(
                key: const Key('movement_date'),
                title: const Text('Fecha'),
                subtitle: Text('${_date.day}/${_date.month}/${_date.year}'),
                onTap: _pickDate,
              ),
              FilledButton(
                key: const Key('movement_save'),
                onPressed: _submit,
                child: Text(
                  widget.movement == null ? 'Registrar' : 'Guardar cambios',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
