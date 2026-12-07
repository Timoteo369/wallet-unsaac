import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Fila de un movimiento financiero.
///
/// Permite ocultar el importe sin modificar los datos
/// originales del movimiento.
class MovementTile extends StatelessWidget {
  const MovementTile({
    super.key,
    required this.movement,
    this.hideAmount = false,
    this.onDelete,
    this.onEdit,
    this.onTap,
  });

  /// Movimiento financiero original.
  final Movement movement;

  /// Indica si el importe debe ocultarse.
  final bool hideAmount;

  /// Acción que se ejecuta al solicitar eliminar el movimiento.
  /// Si es null, no se muestra el botón de eliminación.
  final VoidCallback? onDelete;

  /// Acción ejecutada al solicitar la edición del movimiento.
  final VoidCallback? onEdit;

  /// Abre el detalle del movimiento cuando existe una ruta.
  final VoidCallback? onTap;

  /// Máscara utilizada cuando se activa la privacidad.
  static const String hiddenAmount = 'S/ ••••••';

  static const Color _incomeLight = Color(0xFF2E7D32);
  static const Color _incomeDark = Color(0xFF81C784);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final accent = movement.isIncome
        ? (isDark ? _incomeDark : _incomeLight)
        : scheme.error;

    // El importe solamente se formatea cuando está visible.
    final amountText = hideAmount
        ? hiddenAmount
        : '${movement.isIncome ? '+' : '-'} '
              '${MoneyFormat.soles(movement.amount)}';

    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),

        // Icono del tipo de movimiento.
        leading: CircleAvatar(
          backgroundColor: accent.withValues(alpha: 0.12),
          child: Icon(
            movement.isIncome
                ? Icons.south_west_rounded
                : Icons.north_east_rounded,
            color: accent,
            size: 20,
          ),
        ),

        // Nombre del movimiento.
        title: Text(
          movement.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),

        // Categoría y fecha.
        subtitle: Text(
          '${movement.category} · '
          '${formatShortDate(movement.date)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),

        // Importe y acciones opcionales del movimiento.
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Mostrar el importe del movimiento.
            Text(
              amountText,
              key: Key('movement_amount_${movement.id}'),
              style: TextStyle(color: accent, fontWeight: FontWeight.w600),
            ),

            // Botón para editar el movimiento.
            // Solo aparece cuando se proporciona onEdit.
            if (onEdit != null) ...[
              const SizedBox(width: 4),
              IconButton(
                key: Key('edit_movement_${movement.id}'),
                tooltip: 'Editar movimiento',
                icon: const Icon(Icons.edit_outlined),
                color: scheme.primary,
                onPressed: onEdit,
                visualDensity: VisualDensity.compact,
              ),
            ],

            // Botón para eliminar el movimiento.
            if (onDelete != null) ...[
              const SizedBox(width: 4),
              IconButton(
                key: Key('delete_movement_${movement.id}'),
                tooltip: 'Eliminar movimiento',
                icon: const Icon(Icons.delete_outline_rounded),
                color: scheme.error,
                onPressed: onDelete,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
