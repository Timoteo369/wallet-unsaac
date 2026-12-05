import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_edit_dialog.dart';

void main() {
  final original = Movement(
    id: 'mov_001',
    title: 'Pasajes',
    category: 'Transporte',
    amount: 48.00,
    type: MovementType.expense,
    date: DateTime(2026, 12, 5),
  );

  /// Muestra el formulario dentro de una aplicación de prueba.
  ///
  /// El resultado se comunica mediante onResult.
  Future<void> abrirFormulario(
    WidgetTester tester,
    ValueChanged<Movement?> onResult,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  final result = await showDialog<Movement>(
                    context: context,
                    builder: (_) => MovementEditDialog(movement: original),
                  );

                  onResult(result);
                },
                child: const Text('Abrir edición'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir edición'));
    await tester.pumpAndSettle();
  }

  group('MovementEditDialog', () {
    // PRUEBA 1: GUARDAR UNA EDICIÓN VÁLIDA.
    testWidgets('Guarda título y monto conservando el identificador', (
      tester,
    ) async {
      Movement? resultado;
      var terminado = false;

      await abrirFormulario(tester, (movement) {
        resultado = movement;
        terminado = true;
      });

      // El formulario debe mostrar los datos originales.
      expect(find.text('Editar movimiento'), findsOneWidget);

      expect(find.text('Pasajes'), findsOneWidget);

      // Modificar los dos campos.
      await tester.enterText(
        find.byKey(const Key('edit_movement_title_field')),
        'Pasajes corregidos',
      );

      await tester.enterText(
        find.byKey(const Key('edit_movement_amount_field')),
        '40.00',
      );

      await tester.tap(find.byKey(const Key('save_movement_edit')));

      await tester.pumpAndSettle();

      // El diálogo debe devolver el movimiento actualizado.
      expect(terminado, isTrue);
      expect(resultado, isNotNull);

      expect(resultado!.id, original.id);
      expect(resultado!.title, 'Pasajes corregidos');
      expect(resultado!.amount, 40.00);

      // Los demás campos deben conservarse.
      expect(resultado!.category, original.category);
      expect(resultado!.type, original.type);
      expect(resultado!.date, original.date);
    });

    // PRUEBA 2: CANCELAR SIN GUARDAR.
    testWidgets('Cancelar devuelve null y no modifica el movimiento', (
      tester,
    ) async {
      Movement? resultado;
      var terminado = false;

      await abrirFormulario(tester, (movement) {
        resultado = movement;
        terminado = true;
      });

      // Modificar el monto.
      await tester.enterText(
        find.byKey(const Key('edit_movement_amount_field')),
        '100.00',
      );

      // Cancelar la edición.
      await tester.tap(find.byKey(const Key('cancel_movement_edit')));

      await tester.pumpAndSettle();

      // El formulario se cerró sin devolver cambios.
      expect(terminado, isTrue);
      expect(resultado, isNull);

      // El movimiento original permanece intacto.
      expect(original.amount, 48.00);
      expect(original.title, 'Pasajes');
    });

    // PRUEBA 3: RECHAZAR UN MONTO NEGATIVO.
    testWidgets('Rechaza montos negativos y mantiene abierto el formulario', (
      tester,
    ) async {
      await abrirFormulario(tester, (_) {});

      // Introducir un valor no permitido.
      await tester.enterText(
        find.byKey(const Key('edit_movement_amount_field')),
        '-50.00',
      );

      await tester.tap(find.byKey(const Key('save_movement_edit')));

      await tester.pumpAndSettle();

      // Debe aparecer el mensaje de validación.
      expect(
        find.text('Ingresa un monto válido mayor que cero.'),
        findsOneWidget,
      );

      // El diálogo no debe cerrarse.
      expect(find.text('Editar movimiento'), findsOneWidget);

      // Cerrar sin guardar.
      await tester.tap(find.byKey(const Key('cancel_movement_edit')));

      await tester.pumpAndSettle();

      expect(original.amount, 48.00);
    });
  });
}
