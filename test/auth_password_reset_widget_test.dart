import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/auth_gate.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';

import 'helpers/fake_auth_repository.dart';

void main() {
  /// Construye una aplicación mínima con autenticación simulada.
  ///
  /// Permite probar LoginPage y AuthGate sin Firebase real.
  Widget createTestApp(FakeAuthRepository repository) {
    return BlocProvider<AuthBloc>(
      create: (_) => AuthBloc(repository: repository)..add(const AuthStarted()),
      child: MaterialApp(
        home: AuthGate(
          authenticatedBuilder: (_) => const Scaffold(body: Text('Billetera')),
          unauthenticatedBuilder: (_) => const LoginPage(),
        ),
      ),
    );
  }

  group('Reto 1: Interfaz de recuperación', () {
    testWidgets('abre el formulario de recuperación', (tester) async {
      final repository = FakeAuthRepository();

      await tester.pumpWidget(createTestApp(repository));
      await tester.pumpAndSettle();

      // Abre el diálogo desde LoginPage.
      await tester.tap(find.byKey(const Key('login_forgot_password')));
      await tester.pumpAndSettle();

      // Comprueba que aparecen los controles esperados.
      expect(find.text('Recuperar contraseña'), findsOneWidget);

      expect(find.byKey(const Key('password_reset_email')), findsOneWidget);

      expect(find.byKey(const Key('password_reset_submit')), findsOneWidget);

      // Todavía no se ha enviado ninguna solicitud.
      expect(repository.lastPasswordResetEmail, isNull);
    });

    testWidgets('rechaza correos vacíos e inválidos', (tester) async {
      final repository = FakeAuthRepository();

      await tester.pumpWidget(createTestApp(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('login_forgot_password')));
      await tester.pumpAndSettle();

      // Intenta enviar el formulario vacío.
      await tester.tap(find.byKey(const Key('password_reset_submit')));
      await tester.pump();

      expect(find.text('Ingresa tu correo.'), findsOneWidget);
      expect(repository.lastPasswordResetEmail, isNull);

      // Localiza el campo editable dentro de AuthFormField.
      final emailField = find.descendant(
        of: find.byKey(const Key('password_reset_email')),
        matching: find.byType(EditableText),
      );

      // Introduce un correo con formato incorrecto.
      await tester.enterText(emailField, 'correo-invalido');

      await tester.tap(find.byKey(const Key('password_reset_submit')));
      await tester.pump();

      expect(find.text('Ingresa un correo válido.'), findsOneWidget);

      // Un correo inválido nunca debe llegar al repositorio.
      expect(repository.lastPasswordResetEmail, isNull);
    });

    testWidgets('envía un correo válido y muestra confirmación', (
      tester,
    ) async {
      final repository = FakeAuthRepository();

      await tester.pumpWidget(createTestApp(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('login_forgot_password')));
      await tester.pumpAndSettle();

      final emailField = find.descendant(
        of: find.byKey(const Key('password_reset_email')),
        matching: find.byType(EditableText),
      );

      // El correo contiene espacios para verificar su limpieza.
      await tester.enterText(emailField, '  estudiante@unsaac.edu.pe  ');

      await tester.tap(find.byKey(const Key('password_reset_submit')));

      // Permite procesar los eventos y reconstruir la interfaz.
      await tester.pumpAndSettle();

      // El repositorio recibió el correo sin espacios.
      expect(repository.lastPasswordResetEmail, 'estudiante@unsaac.edu.pe');

      // La confirmación no revela si existe una cuenta.
      expect(find.text(AuthBloc.passwordResetConfirmation), findsOneWidget);

      // El diálogo debe haberse cerrado.
      expect(find.text('Recuperar contraseña'), findsNothing);
    });
  });
}
