import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/auth/domain/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';

import 'helpers/fake_auth_repository.dart';

class _PendingProfileRepository extends FakeAuthRepository {
  _PendingProfileRepository(Stream<AuthUser?> changes)
    : super(authStream: changes);

  final update = Completer<AuthUser>();

  @override
  Future<AuthUser> updateDisplayName(String name) => update.future;
}

void main() {
  // Usuario simulado para todas las pruebas.
  const testUser = AuthUser(
    uid: 'uid-001',
    email: 'estudiante@unsaac.edu.pe',
    displayName: 'Estudiante UNSAAC',
  );

  group('Reto 3: Gestión de interrupciones de sesión', () {
    for (final fails in [false, true]) {
      test(
        'una edición tardía con ${fails ? "error" : "éxito"} no restaura la sesión',
        () async {
          final changes = StreamController<AuthUser?>();
          final repository = _PendingProfileRepository(changes.stream);
          final bloc = AuthBloc(repository: repository);
          addTearDown(changes.close);
          addTearDown(bloc.close);

          bloc.add(const AuthStarted());
          changes.add(testUser);
          await bloc.stream.firstWhere((s) => s is AuthAuthenticated);
          bloc.add(const AuthDisplayNameUpdateRequested(name: 'Ana'));
          await bloc.stream.firstWhere((s) => s is AuthLoading);
          changes.add(null);
          await bloc.stream.firstWhere((s) => s is AuthUnauthenticated);

          if (fails) {
            repository.update.completeError(
              const AuthException(
                AuthFailureReason.network,
                AuthMessages.network,
              ),
            );
          } else {
            repository.update.complete(
              AuthUser(
                uid: testUser.uid,
                email: testUser.email,
                displayName: 'Ana',
              ),
            );
          }
          await Future<void>.delayed(Duration.zero);
          expect(
            bloc.state,
            const AuthUnauthenticated(
              message: AuthBloc.sessionInterruptedMessage,
              sessionEndedUnexpectedly: true,
            ),
          );
        },
      );
    }

    // PRUEBA 1: la aplicación comienza sin sesión.
    blocTest<AuthBloc, AuthState>(
      'iniciar sin sesión no genera una advertencia',
      build: () => AuthBloc(
        repository: FakeAuthRepository(
          authStream: Stream<AuthUser?>.value(null),
        ),
      ),

      act: (bloc) {
        bloc.add(const AuthStarted());
      },

      expect: () => [const AuthLoading(), const AuthUnauthenticated()],

      verify: (bloc) {
        final result = bloc.state as AuthUnauthenticated;

        // No había una sesión previa que pudiera perderse.
        expect(result.sessionEndedUnexpectedly, isFalse);
        expect(result.message, isNull);
      },
    );

    // PRUEBA 2: pérdida inesperada de una sesión activa.
    blocTest<AuthBloc, AuthState>(
      'detecta cuando una sesión activa desaparece',
      build: () => AuthBloc(
        repository: FakeAuthRepository(
          // Simula dos notificaciones consecutivas:
          // primero hay sesión, después Firebase emite null.
          authStream: Stream<AuthUser?>.fromIterable([testUser, null]),
        ),
      ),

      act: (bloc) {
        bloc.add(const AuthStarted());
      },

      expect: () => [
        const AuthLoading(),

        // El usuario inicia con una sesión válida.
        const AuthAuthenticated(testUser),

        // La sesión se pierde sin solicitar un cierre.
        const AuthUnauthenticated(
          message: AuthBloc.sessionInterruptedMessage,
          sessionEndedUnexpectedly: true,
        ),
      ],

      verify: (bloc) {
        final result = bloc.state as AuthUnauthenticated;

        expect(result.sessionEndedUnexpectedly, isTrue);
        expect(result.message, AuthBloc.sessionInterruptedMessage);
      },
    );

    // PRUEBA 3: cierre solicitado por el usuario.
    blocTest<AuthBloc, AuthState>(
      'el cierre voluntario no genera advertencia',
      build: () => AuthBloc(
        repository: FakeAuthRepository(
          user: testUser,
          authStream: Stream<AuthUser?>.value(testUser),
        ),
      ),

      act: (bloc) async {
        // Primero restauramos la sesión simulada.
        bloc.add(const AuthStarted());

        // Esperamos a que el BLoC reconozca al usuario.
        await bloc.stream.firstWhere((state) => state is AuthAuthenticated);

        // Ahora simulamos el botón Cerrar sesión.
        bloc.add(const AuthLogoutRequested());
      },

      expect: () => [
        const AuthLoading(),
        const AuthAuthenticated(testUser),
        const AuthLoading(),

        // Cierre normal, sin mensaje ni advertencia.
        const AuthUnauthenticated(),
      ],

      verify: (bloc) {
        final result = bloc.state as AuthUnauthenticated;

        expect(result.sessionEndedUnexpectedly, isFalse);
        expect(result.message, isNull);
      },
    );

    // PRUEBA 4: error durante el cierre de sesión.
    blocTest<AuthBloc, AuthState>(
      'conserva al usuario si falla el cierre voluntario',
      build: () => AuthBloc(
        repository: FakeAuthRepository(
          user: testUser,
          authStream: Stream<AuthUser?>.value(testUser),

          // Simulamos un fallo de conexión al cerrar sesión.
          signOutError: const AuthException(
            AuthFailureReason.network,
            AuthMessages.network,
          ),
        ),
      ),

      act: (bloc) async {
        bloc.add(const AuthStarted());

        await bloc.stream.firstWhere((state) => state is AuthAuthenticated);

        bloc.add(const AuthLogoutRequested());
      },

      expect: () => [
        const AuthLoading(),
        const AuthAuthenticated(testUser),
        const AuthLoading(),

        // El BLoC restaura el perfil anterior.
        const AuthAuthenticated(testUser, message: AuthMessages.network),
      ],

      verify: (bloc) {
        expect(bloc.state, isA<AuthAuthenticated>());

        final result = bloc.state as AuthAuthenticated;
        expect(result.user.uid, testUser.uid);
      },
    );
  });
}
