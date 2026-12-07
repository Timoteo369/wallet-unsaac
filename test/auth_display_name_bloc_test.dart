import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/auth/domain/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';

import 'helpers/fake_auth_repository.dart';

void main() {
  // Usuario que utilizaremos como referencia en las pruebas.
  const originalUser = AuthUser(
    uid: 'usuario-001',
    email: 'estudiante@unsaac.edu.pe',
    displayName: 'Estudiante UNSAAC',
  );

  group('Reto 2: Actualización de perfil mediante AuthBloc', () {
    late FakeAuthRepository repository;

    setUp(() {
      // Cada prueba utiliza un repositorio falso independiente.
      repository = FakeAuthRepository(user: originalUser);
    });

    // PRUEBA 1: Actualización exitosa.
    blocTest<AuthBloc, AuthState>(
      'actualiza el nombre conservando UID, correo y sesión',
      build: () => AuthBloc(repository: repository),

      // Simulamos una sesión previamente autenticada.
      seed: () => const AuthAuthenticated(originalUser),

      act: (bloc) {
        bloc.add(const AuthDisplayNameUpdateRequested(name: '  Ana Quispe  '));
      },

      expect: () => [
        const AuthLoading(),
        const AuthAuthenticated(
          AuthUser(
            uid: 'usuario-001',
            email: 'estudiante@unsaac.edu.pe',
            displayName: 'Ana Quispe',
          ),
          message: 'Nombre actualizado correctamente.',
        ),
      ],

      verify: (bloc) {
        // El repositorio almacena el perfil actualizado.
        final updated = repository.currentUser;

        expect(updated, isNotNull);
        expect(updated!.uid, originalUser.uid);
        expect(updated.email, originalUser.email);
        expect(updated.displayName, 'Ana Quispe');
        expect(updated.initial, 'A');

        // La aplicación sigue en estado autenticado.
        expect(bloc.state, isA<AuthAuthenticated>());
      },
    );

    // PRUEBA 2: Nombre vacío.
    blocTest<AuthBloc, AuthState>(
      'rechaza un nombre vacío y conserva el usuario anterior',
      build: () => AuthBloc(repository: repository),
      seed: () => const AuthAuthenticated(originalUser),

      act: (bloc) {
        bloc.add(const AuthDisplayNameUpdateRequested(name: '   '));
      },

      expect: () => [
        const AuthLoading(),
        const AuthAuthenticated(
          originalUser,
          message: 'El nombre no puede estar vacío.',
        ),
      ],

      verify: (_) {
        // Ningún dato del perfil debe modificarse.
        expect(repository.currentUser, originalUser);
      },
    );

    // PRUEBA 3: Error técnico simulado.
    blocTest<AuthBloc, AuthState>(
      'mantiene la sesión cuando falla la actualización',
      build: () {
        repository.updateDisplayNameError = const AuthException(
          AuthFailureReason.network,
          AuthMessages.network,
        );

        return AuthBloc(repository: repository);
      },

      seed: () => const AuthAuthenticated(originalUser),

      act: (bloc) {
        bloc.add(const AuthDisplayNameUpdateRequested(name: 'Ana Quispe'));
      },

      expect: () => [
        const AuthLoading(),
        const AuthAuthenticated(originalUser, message: AuthMessages.network),
      ],

      verify: (bloc) {
        // El error no provoca un cierre de sesión.
        expect(repository.currentUser, originalUser);
        expect(bloc.state, isA<AuthAuthenticated>());
      },
    );

    // PRUEBA 4: Solicitud sin sesión.
    blocTest<AuthBloc, AuthState>(
      'ignora la actualización cuando no hay sesión autenticada',
      build: () => AuthBloc(repository: FakeAuthRepository()),

      // No se llama a AuthStarted, por lo que el
      // BLoC permanece en AuthInitial.
      act: (bloc) {
        bloc.add(const AuthDisplayNameUpdateRequested(name: 'Ana Quispe'));
      },

      // No debe producir nuevos estados.
      expect: () => <AuthState>[],

      verify: (bloc) {
        expect(bloc.state, isA<AuthInitial>());
      },
    );
  });
}
