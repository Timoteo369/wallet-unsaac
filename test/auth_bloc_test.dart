import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';

import 'helpers/fake_auth_repository.dart';

import 'package:wallet_unsaac/features/auth/domain/auth_failure.dart';

const testUser = AuthUser(
  uid: 'uid-001',
  email: 'estudiante@unsaac.edu.pe',
  displayName: 'Estudiante UNSAAC',
);

void main() {
  group('AuthBloc', () {
    // Prueba 1: el BLoC debe iniciar sin una decisión
    // de autenticación hasta recibir AuthStarted.
    test('inicia en AuthInitial', () async {
      final bloc = AuthBloc(repository: FakeAuthRepository());

      expect(bloc.state, const AuthInitial());

      await bloc.close();
    });

    // Prueba 2: recupera una sesión existente.
    blocTest<AuthBloc, AuthState>(
      'AuthStarted restaura una sesión autenticada',
      build: () => AuthBloc(repository: FakeAuthRepository(user: testUser)),
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => [const AuthLoading(), const AuthAuthenticated(testUser)],
    );

    // Prueba 3: si no existe un usuario, debe mostrar
    // el estado no autenticado.
    blocTest<AuthBloc, AuthState>(
      'AuthStarted detecta una sesión no autenticada',
      build: () => AuthBloc(repository: FakeAuthRepository()),
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => [const AuthLoading(), const AuthUnauthenticated()],
    );

    // Prueba 4: inicio de sesión con credenciales válidas.
    blocTest<AuthBloc, AuthState>(
      'el inicio de sesión correcto emite carga y usuario',
      build: () =>
          AuthBloc(repository: FakeAuthRepository(signInResult: testUser)),
      act: (bloc) => bloc.add(
        const AuthLoginRequested(
          email: 'estudiante@unsaac.edu.pe',
          password: 'Wallet123!',
        ),
      ),
      expect: () => [const AuthLoading(), const AuthAuthenticated(testUser)],
    );

    // Prueba 5: credenciales incorrectas.
    // El usuario debe permanecer fuera de la billetera.
    blocTest<AuthBloc, AuthState>(
      'el inicio de sesión fallido muestra un mensaje',
      build: () => AuthBloc(
        repository: FakeAuthRepository(
          signInError: const AuthException(
            AuthFailureReason.invalidCredentials,
            AuthMessages.invalidCredentials,
          ),
        ),
      ),
      act: (bloc) => bloc.add(
        const AuthLoginRequested(
          email: 'estudiante@unsaac.edu.pe',
          password: 'Incorrecta123!',
        ),
      ),
      expect: () => [
        const AuthLoading(),
        const AuthUnauthenticated(message: AuthMessages.invalidCredentials),
      ],
    );

    // Prueba 6: registro correcto.
    // Un registro exitoso autentica al nuevo usuario.
    blocTest<AuthBloc, AuthState>(
      'el registro correcto emite carga y usuario',
      build: () =>
          AuthBloc(repository: FakeAuthRepository(registerResult: testUser)),
      act: (bloc) => bloc.add(
        const AuthRegisterRequested(
          email: 'estudiante@unsaac.edu.pe',
          password: 'Wallet123!',
        ),
      ),
      expect: () => [const AuthLoading(), const AuthAuthenticated(testUser)],
    );

    // Prueba 7: registro con correo existente.
    // El repositorio informa el error y el BLoC lo presenta.
    blocTest<AuthBloc, AuthState>(
      'el registro con correo existente muestra un error',
      build: () => AuthBloc(
        repository: FakeAuthRepository(
          registerError: const AuthException(
            AuthFailureReason.emailAlreadyInUse,
            AuthMessages.emailAlreadyInUse,
          ),
        ),
      ),
      act: (bloc) => bloc.add(
        const AuthRegisterRequested(
          email: 'estudiante@unsaac.edu.pe',
          password: 'Wallet123!',
        ),
      ),
      expect: () => [
        const AuthLoading(),
        const AuthUnauthenticated(message: AuthMessages.emailAlreadyInUse),
      ],
    );

    // Prueba 8: cierre de sesión correcto.
    // Tras cerrar la sesión, no debe quedar un usuario activo.
    blocTest<AuthBloc, AuthState>(
      'el cierre de sesión elimina la autenticación',
      build: () => AuthBloc(repository: FakeAuthRepository(user: testUser)),
      seed: () => const AuthAuthenticated(testUser),
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      expect: () => [const AuthLoading(), const AuthUnauthenticated()],
    );

    // Prueba 9: fallo del repositorio durante el cierre.
    // El BLoC restaura el estado autenticado y muestra el error.
    blocTest<AuthBloc, AuthState>(
      'el cierre fallido conserva el usuario y muestra el error',
      build: () => AuthBloc(
        repository: FakeAuthRepository(
          user: testUser,
          signOutError: const AuthException(
            AuthFailureReason.network,
            AuthMessages.network,
          ),
        ),
      ),
      seed: () => const AuthAuthenticated(testUser),
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      expect: () => [
        const AuthLoading(),
        const AuthAuthenticated(testUser, message: AuthMessages.network),
      ],
    );
  });
}
