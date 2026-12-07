import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';

import 'helpers/fake_auth_repository.dart';

/// Usuario inicial para las pruebas de integración.
const initialUser = AuthUser(
  uid: 'usuario-001',
  email: 'estudiante@unsaac.edu.pe',
  displayName: 'Estudiante UNSAAC',
);

/// Construye Wallet UNSAAC con una sesión simulada.
///
/// La aplicación utiliza AuthGate, AuthBloc y WalletHomePage,
/// pero no requiere inicializar Firebase real.
Future<void> pumpProfileApp(
  WidgetTester tester,
  FakeAuthRepository repository,
) async {
  await tester.pumpWidget(
    WalletApp(
      firebaseStatus: const FirebaseStatus.notConfigured(),
      authRepository: repository,
    ),
  );

  // Espera a que AuthStarted restaure la sesión simulada.
  await tester.pumpAndSettle();
}

/// Abre el formulario de edición desde el menú de cuenta.
Future<void> openProfileEditor(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('wallet_account_menu')));
  await tester.pumpAndSettle();

  // La opción debe estar disponible para el usuario autenticado.
  final editOption = find.byKey(const Key('wallet_edit_profile_option'));

  expect(editOption, findsOneWidget);

  await tester.tap(editOption);
  await tester.pumpAndSettle();

  expect(find.text('Editar perfil'), findsOneWidget);
}

/// Localiza el campo editable del nombre.
Finder profileNameInput() {
  return find.descendant(
    of: find.byKey(const Key('profile_display_name')),
    matching: find.byType(EditableText),
  );
}

void main() {
  group('Reto 2: Integración del perfil en Wallet UNSAAC', () {
    testWidgets('actualiza el saludo y avatar conservando la sesión', (
      tester,
    ) async {
      final repository = FakeAuthRepository(user: initialUser);

      await pumpProfileApp(tester, repository);

      // 1. Verifica que la billetera esté disponible.
      expect(find.text('Saldo disponible'), findsOneWidget);

      expect(find.text('Hola, Estudiante UNSAAC'), findsOneWidget);

      // 2. Abre el formulario de edición.
      await openProfileEditor(tester);

      // 3. Introduce el nuevo nombre.
      await tester.enterText(profileNameInput(), '  Ana Quispe  ');

      // 4. Solicita guardar los cambios.
      await tester.tap(find.byKey(const Key('profile_save')));

      // Permite que el diálogo se cierre, AuthBloc
      // procese el evento y WalletHomePage se reconstruya.
      await tester.pumpAndSettle();

      // 5. Comprueba que el saludo sea dinámico.
      expect(find.text('Hola, Ana Quispe'), findsOneWidget);

      // 6. Comprueba que el avatar cambió a "A".
      expect(
        find.descendant(
          of: find.byKey(const Key('wallet_account_avatar')),
          matching: find.text('A'),
        ),
        findsOneWidget,
      );

      // 7. Verifica la identidad en el repositorio.
      final updatedUser = repository.currentUser;

      expect(updatedUser, isNotNull);
      expect(updatedUser!.uid, initialUser.uid);
      expect(updatedUser.email, initialUser.email);
      expect(updatedUser.displayName, 'Ana Quispe');

      // 8. Verifica la información del menú.
      await tester.tap(find.byKey(const Key('wallet_account_menu')));
      await tester.pumpAndSettle();

      expect(find.text('Ana Quispe'), findsOneWidget);

      expect(find.text('estudiante@unsaac.edu.pe'), findsOneWidget);

      // 9. La sesión continúa autenticada.
      expect(find.text('Inicia sesión'), findsNothing);

      expect(find.text('Saldo disponible'), findsOneWidget);
    });

    testWidgets('cancelar la edición no modifica el perfil', (tester) async {
      final repository = FakeAuthRepository(user: initialUser);

      await pumpProfileApp(tester, repository);

      // Abre el formulario.
      await openProfileEditor(tester);

      // Cambia el texto, pero no lo guarda.
      await tester.enterText(profileNameInput(), 'Nombre temporal');

      // Cancela la edición.
      await tester.tap(find.byKey(const Key('profile_cancel')));

      await tester.pumpAndSettle();

      // El perfil almacenado permanece intacto.
      expect(repository.currentUser, initialUser);

      // El saludo anterior continúa visible.
      expect(find.text('Hola, Estudiante UNSAAC'), findsOneWidget);

      // El diálogo se cerró.
      expect(find.text('Editar perfil'), findsNothing);

      // La billetera permanece accesible.
      expect(find.text('Saldo disponible'), findsOneWidget);
    });
  });
}
