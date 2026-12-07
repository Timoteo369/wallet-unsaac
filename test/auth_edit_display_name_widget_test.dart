import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/edit_display_name_dialog.dart';

void main() {
  // Usuario de prueba con una identidad establecida.
  const testUser = AuthUser(
    uid: 'usuario-001',
    email: 'estudiante@unsaac.edu.pe',
    displayName: 'Estudiante UNSAAC',
  );

  /// Construye una aplicación de prueba y abre el diálogo.
  ///
  /// El callback permite conocer qué valor devolvió el diálogo
  /// sin utilizar Firebase ni crear un AuthBloc.
  Future<void> openProfileDialog(
    WidgetTester tester,
    void Function(String?) onClosed,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return Center(
                child: FilledButton(
                  key: const Key('test_open_profile_dialog'),
                  onPressed: () async {
                    final result = await showDialog<String>(
                      context: context,
                      builder: (_) =>
                          const EditDisplayNameDialog(user: testUser),
                    );

                    // Registra la respuesta del formulario.
                    onClosed(result);
                  },
                  child: const Text('Abrir formulario'),
                ),
              );
            },
          ),
        ),
      ),
    );

    // Simula la apertura del formulario.
    await tester.tap(find.byKey(const Key('test_open_profile_dialog')));

    await tester.pumpAndSettle();
  }

  /// Localiza el campo editable dentro de AuthFormField.
  Finder nameInput() {
    return find.descendant(
      of: find.byKey(const Key('profile_display_name')),
      matching: find.byType(EditableText),
    );
  }

  group('Reto 2: Formulario de edición de perfil', () {
    // PRUEBA 1: apertura del formulario.
    testWidgets('muestra el nombre y correo actuales', (tester) async {
      await openProfileDialog(tester, (_) {});

      // Comprueba el título y los controles principales.
      expect(find.text('Editar perfil'), findsOneWidget);

      expect(find.byKey(const Key('profile_display_name')), findsOneWidget);

      expect(find.byKey(const Key('profile_save')), findsOneWidget);

      // El campo debe contener el nombre existente.
      final input = tester.widget<EditableText>(nameInput());

      expect(input.controller.text, 'Estudiante UNSAAC');

      // El correo se muestra solamente como información.
      expect(find.text('estudiante@unsaac.edu.pe'), findsOneWidget);
    });

    // PRUEBA 2: validación del nombre.
    testWidgets('rechaza un nombre vacío o con espacios', (tester) async {
      String? returnedName;

      await openProfileDialog(tester, (value) => returnedName = value);

      // Introduce un nombre compuesto solo por espacios.
      await tester.enterText(nameInput(), '   ');

      // Intenta guardar.
      await tester.tap(find.byKey(const Key('profile_save')));
      await tester.pump();

      // Verifica el mensaje de validación.
      expect(find.text('El nombre no puede estar vacío.'), findsOneWidget);

      // El formulario sigue abierto y no devuelve un nombre.
      expect(find.text('Editar perfil'), findsOneWidget);
      expect(returnedName, isNull);
    });

    // PRUEBA 3: guardado correcto.
    testWidgets('devuelve el nombre sin espacios innecesarios', (tester) async {
      String? returnedName;

      await openProfileDialog(tester, (value) => returnedName = value);

      // Simula la edición del nombre.
      await tester.enterText(nameInput(), '  Ana Quispe  ');

      await tester.tap(find.byKey(const Key('profile_save')));

      // Espera a que termine la navegación.
      await tester.pumpAndSettle();

      // El formulario devuelve el nombre normalizado.
      expect(returnedName, 'Ana Quispe');

      // Después de guardar, el diálogo se cierra.
      expect(find.text('Editar perfil'), findsNothing);
    });

    // PRUEBA 4: cancelación.
    testWidgets('cancelar cierra el formulario sin cambios', (tester) async {
      String? returnedName;
      bool dialogClosed = false;

      await openProfileDialog(tester, (value) {
        returnedName = value;
        dialogClosed = true;
      });

      // Modifica el texto, pero cancela la operación.
      await tester.enterText(nameInput(), 'Nombre temporal');

      await tester.tap(find.byKey(const Key('profile_cancel')));
      await tester.pumpAndSettle();

      // Cancelar devuelve null, no el texto introducido.
      expect(dialogClosed, isTrue);
      expect(returnedName, isNull);

      // El formulario deja de estar visible.
      expect(find.text('Editar perfil'), findsNothing);
    });
  });
}
