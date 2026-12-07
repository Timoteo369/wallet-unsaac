import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/auth_gate.dart';

// BLoC simulado para controlar los estados de autenticacion.
class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  testWidgets('La interrupcion de sesion muestra el acceso y el SnackBar', (
    tester,
  ) async {
    // 1. Crear el BLoC simulado.
    final bloc = MockAuthBloc();

    // 2. Definir un usuario autenticado.
    const user = AuthUser(
      uid: 'usuario-prueba-001',
      email: 'estudiante@example.com',
      displayName: 'Estudiante',
    );

    const initialState = AuthAuthenticated(user);

    const expiredState = AuthUnauthenticated(
      message: 'Tu sesión ha expirado.',
      sessionEndedUnexpectedly: true,
    );

    // 3. Controlar cuando se interrumpe la sesion.
    final interruption = Completer<AuthState>();

    whenListen(
      bloc,
      Stream<AuthState>.fromFuture(interruption.future),
      initialState: initialState,
    );

    // 4. Construir el AuthGate real.
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<AuthBloc>.value(
          value: bloc,
          child: AuthGate(
            authenticatedBuilder: (_) => const Scaffold(
              body: Center(child: Text('Pantalla de billetera')),
            ),
            unauthenticatedBuilder: (_) =>
                const Scaffold(body: Center(child: Text('Pantalla de acceso'))),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // 5. Verificar la sesion inicial.
    expect(find.text('Pantalla de billetera'), findsOneWidget);

    expect(find.byType(SnackBar), findsNothing);

    // 6. Simular la interrupcion inesperada.
    interruption.complete(expiredState);

    // Esperar a que termine la animacion del SnackBar.
    await tester.pump();
    await tester.pumpAndSettle();

    // 7. Verificar el cambio de pantalla.
    expect(find.text('Pantalla de billetera'), findsNothing);

    expect(find.text('Pantalla de acceso'), findsOneWidget);

    // 8. Verificar el mensaje de expiracion.
    expect(find.byType(SnackBar), findsOneWidget);

    expect(find.text('Tu sesión ha expirado.'), findsOneWidget);

    // 9. Verificar que la accion sea visible y pulsable.
    final action = find.text('Volver a iniciar sesión').hitTestable();

    expect(action, findsOneWidget);

    // 10. Pulsar la accion.
    await tester.tap(action);
    await tester.pumpAndSettle();

    // 11. Verificar el resultado.
    expect(find.byType(SnackBar), findsNothing);

    expect(find.text('Pantalla de acceso'), findsOneWidget);

    expect(bloc.state, isA<AuthUnauthenticated>());

    // 12. Desmontar la interfaz.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
