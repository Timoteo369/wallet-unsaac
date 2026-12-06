import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';

import 'helpers/fake_auth_repository.dart';

import 'package:wallet_unsaac/features/auth/domain/auth_failure.dart';

/// Usuario de demostración para las pruebas.
const testUser = AuthUser(
  uid: 'uid-001',
  email: 'estudiante@unsaac.edu.pe',
  displayName: 'Estudiante UNSAAC',
);

/// Construye WalletApp con un repositorio falso.
///
/// Al inyectar authRepository activamos AuthGate,
/// pero no inicializamos Firebase real.
Future<void> pumpAuthApp(
  WidgetTester tester,
  FakeAuthRepository repository,
) async {
  await tester.pumpWidget(
    WalletApp(
      firebaseStatus: const FirebaseStatus.notConfigured(),
      authRepository: repository,
    ),
  );

  // Espera a que AuthStarted procese el estado inicial
  // y aparezca la pantalla correspondiente.
  await tester.pumpAndSettle();
}

void main() {
  group('Autenticación - pruebas de interfaz', () {
    // PRUEBA 1: validar el formulario vacío.
    testWidgets('el formulario de acceso exige correo y contraseña', (
      tester,
    ) async {
      final repository = FakeAuthRepository();

      await pumpAuthApp(tester, repository);

      // Inicialmente debe aparecer LoginPage.
      expect(find.text('Inicia sesión'), findsOneWidget);

      // Enviar el formulario sin ingresar información.
      await tester.tap(find.byKey(const Key('login_submit')));

      await tester.pumpAndSettle();

      // Ambos campos deben informar que faltan datos.
      expect(find.text('Ingresa tu correo.'), findsOneWidget);

      expect(find.text('Ingresa tu contraseña.'), findsOneWidget);

      // No debe acceder a la billetera.
      expect(find.text('Saldo disponible'), findsNothing);
    });

    // PRUEBA 2: acceso con credenciales correctas.
    testWidgets('un inicio de sesión correcto abre la billetera', (
      tester,
    ) async {
      final repository = FakeAuthRepository(signInResult: testUser);

      await pumpAuthApp(tester, repository);

      // Completar el correo electrónico.
      await tester.enterText(
        find.byKey(const Key('login_email')),
        'estudiante@unsaac.edu.pe',
      );

      // Completar la contraseña.
      await tester.enterText(
        find.byKey(const Key('login_password')),
        'Wallet123!',
      );

      // Enviar AuthLoginRequested desde la interfaz.
      await tester.tap(find.byKey(const Key('login_submit')));

      await tester.pumpAndSettle();

      // AuthGate debe mostrar WalletHomePage.
      expect(find.text('Saldo disponible'), findsOneWidget);

      // El formulario de acceso ya no debe mostrarse.
      expect(find.text('Inicia sesión'), findsNothing);
    });

    // PRUEBA 3: credenciales incorrectas.
    //
    // Verifica que el AuthBloc comunique el error
    // y que AuthGate mantenga visible LoginPage.
    testWidgets('un fallo de acceso muestra el mensaje del bloc', (
      tester,
    ) async {
      final repository = FakeAuthRepository(
        signInError: const AuthException(
          AuthFailureReason.invalidCredentials,
          AuthMessages.invalidCredentials,
        ),
      );

      await pumpAuthApp(tester, repository);

      // Introducir datos con formato válido,
      // pero rechazados por el repositorio falso.
      await tester.enterText(
        find.byKey(const Key('login_email')),
        'estudiante@unsaac.edu.pe',
      );

      await tester.enterText(
        find.byKey(const Key('login_password')),
        'Incorrecta123!',
      );

      // Intentar iniciar sesión.
      await tester.tap(find.byKey(const Key('login_submit')));

      await tester.pumpAndSettle();

      // Debe aparecer el mensaje de dominio.
      expect(find.text(AuthMessages.invalidCredentials), findsOneWidget);

      // El usuario permanece fuera de la billetera.
      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(find.text('Saldo disponible'), findsNothing);
    });

    // PRUEBA 4: contraseñas distintas en el registro.
    //
    // Verifica que el formulario rechace la
    // confirmación incorrecta antes de registrar.
    testWidgets('el registro exige contraseñas coincidentes', (tester) async {
      final repository = FakeAuthRepository();

      await pumpAuthApp(tester, repository);

      // Abrir la pantalla de registro.
      // Localizar el enlace mediante su texto visible.
      final registerLink = find.text('Crear cuenta');

      // Comprobar que existe antes de interactuar.
      expect(registerLink, findsOneWidget);

      // Desplazarse hasta el enlace si es necesario.
      await tester.ensureVisible(registerLink);
      await tester.pumpAndSettle();

      // Abrir RegisterPage.
      await tester.tap(registerLink);
      await tester.pumpAndSettle();

      expect(find.text('Crea tu cuenta'), findsOneWidget);

      // Completar el formulario.
      await tester.enterText(
        find.byKey(const Key('register_email')),
        'nuevo@unsaac.edu.pe',
      );

      await tester.enterText(
        find.byKey(const Key('register_password')),
        'Wallet123!',
      );

      // La confirmación es deliberadamente distinta.
      await tester.enterText(
        find.byKey(const Key('register_confirm')),
        'Wallet124!',
      );

      // Desplazarse hasta el botón de registro.
      final registerButton = find.byKey(const Key('register_submit'));

      await tester.ensureVisible(registerButton);
      await tester.pumpAndSettle();

      await tester.tap(registerButton);
      await tester.pumpAndSettle();

      // El formulario debe mostrar el error.
      expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);

      // No debe abrirse la billetera.
      expect(find.text('Saldo disponible'), findsNothing);
    });
  });
}
