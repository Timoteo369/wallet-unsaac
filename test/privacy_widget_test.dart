import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';

import 'helpers/authenticated_auth_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';

/// Busca un elemento desplazando el ListView principal.
///
/// Soluciona el problema de los widgets que todavía no han
/// sido construidos debido a la carga diferida del ListView.
///
/// La búsqueda se realiza antes de utilizar .first.
Future<void> mostrarElemento(
  WidgetTester tester,
  Finder elemento, {
  required double desplazamiento,
}) async {
  final lista = find.byType(Scrollable).first;

  // Realizar un máximo de 12 desplazamientos.
  for (
    var intento = 0;
    intento < 12 && elemento.evaluate().isEmpty;
    intento++
  ) {
    await tester.drag(lista, Offset(0, desplazamiento));

    await tester.pumpAndSettle();
  }

  // Confirmar que el elemento fue construido.
  expect(elemento, findsWidgets);

  // Ahora sí podemos utilizar .first de forma segura.
  await tester.ensureVisible(elemento.first);

  await tester.pumpAndSettle();
}

void main() {
  group('Reto 2 - Pruebas de widgets de privacidad', () {
    testWidgets('El botón de privacidad oculta y restaura los importes', (
      WidgetTester tester,
    ) async {
      // =====================================================
      // 1. CONSTRUIR WALLET UNSAAC
      // =====================================================

      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: authenticatedAuthRepository(),
        ),
      );

      // Esperar la carga inicial.
      await tester.pumpAndSettle();

      final privacyButton = find.byKey(const Key('privacy_toggle_button'));

      final balanceAmount = find.byKey(const Key('balance_amount'));

      // =====================================================
      // 2. VERIFICAR EL ESTADO INICIAL
      // =====================================================

      expect(privacyButton, findsOneWidget);

      expect(tester.widget<Text>(balanceAmount).data, 'S/ 1,274.60');

      expect(find.byTooltip('Ocultar saldo'), findsOneWidget);

      // =====================================================
      // 3. ACTIVAR EL MODO PRIVADO
      // =====================================================

      await tester.tap(privacyButton);
      await tester.pumpAndSettle();

      // El saldo principal queda oculto.
      expect(tester.widget<Text>(balanceAmount).data, 'S/ ••••••');

      // Los totales tampoco deben mostrarse.
      expect(find.text('S/ 1,770.00'), findsNothing);
      expect(find.text('S/ 495.40'), findsNothing);

      expect(find.byTooltip('Mostrar saldo'), findsOneWidget);

      // =====================================================
      // 4. VERIFICAR LA PRIVACIDAD DE LOS MOVIMIENTOS
      // =====================================================

      // Desplazarse hacia abajo hasta que se construyan
      // los MovementTile del historial.
      //
      // No usar .first antes de comprobar su existencia.
      await mostrarElemento(
        tester,
        find.byType(MovementTile),
        desplazamiento: -200,
      );

      final movementTiles = find.byType(MovementTile);

      expect(movementTiles, findsWidgets);

      // Obtener el primer movimiento construido.
      final firstMovement = tester.widget<MovementTile>(movementTiles.first);

      // El movimiento debe tener la privacidad activada.
      expect(firstMovement.hideAmount, isTrue);

      // Buscar el importe correspondiente.
      final movementAmount = find.byKey(
        Key('movement_amount_${firstMovement.movement.id}'),
      );

      expect(movementAmount, findsOneWidget);

      // El importe debe estar enmascarado.
      expect(tester.widget<Text>(movementAmount).data, 'S/ ••••••');

      // =====================================================
      // 5. REGRESAR AL BOTÓN DE PRIVACIDAD
      // =====================================================

      // Desplazarse hacia arriba.
      await mostrarElemento(tester, privacyButton, desplazamiento: 200);

      expect(privacyButton, findsOneWidget);

      // =====================================================
      // 6. DESACTIVAR EL MODO PRIVADO
      // =====================================================

      await tester.tap(privacyButton);
      await tester.pumpAndSettle();

      // Recuperar el saldo original.
      expect(tester.widget<Text>(balanceAmount).data, 'S/ 1,274.60');

      // Recuperar los totales.
      expect(find.text('S/ 1,770.00'), findsOneWidget);

      expect(find.text('S/ 495.40'), findsOneWidget);

      expect(find.byTooltip('Ocultar saldo'), findsOneWidget);

      // =====================================================
      // 7. VERIFICAR LA RESTAURACIÓN DEL HISTORIAL
      // =====================================================

      // Volver a desplazarse hacia los movimientos.
      await mostrarElemento(
        tester,
        find.byType(MovementTile),
        desplazamiento: -200,
      );

      final restoredMovement = tester.widget<MovementTile>(
        find.byType(MovementTile).first,
      );

      // La privacidad debe estar desactivada.
      expect(restoredMovement.hideAmount, isFalse);

      // Localizar el importe del movimiento restaurado.
      final restoredAmount = find.byKey(
        Key('movement_amount_${restoredMovement.movement.id}'),
      );

      expect(restoredAmount, findsOneWidget);

      // El importe ya no debe estar enmascarado.
      expect(tester.widget<Text>(restoredAmount).data, isNot('S/ ••••••'));
    });
  });
}
