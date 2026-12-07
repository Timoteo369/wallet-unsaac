import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/auth/domain/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';

import 'helpers/fake_auth_repository.dart';

void main() {
  group('Reto 1: Recuperación de contraseña', () {
    // Prueba 1: operación exitosa.
    blocTest<AuthBloc, AuthState>(
      'solicita la recuperación y muestra un mensaje genérico',
      build: () {
        return AuthBloc(repository: FakeAuthRepository());
      },
      act: (bloc) {
        bloc.add(
          const AuthPasswordResetRequested(email: ' estudiante@unsaac.edu.pe '),
        );
      },
      expect: () => [
        const AuthLoading(),
        const AuthUnauthenticated(message: AuthBloc.passwordResetConfirmation),
      ],
    );

    // Prueba 2: fallo técnico durante la solicitud.
    blocTest<AuthBloc, AuthState>(
      'informa un error de conexión',
      build: () {
        final repository = FakeAuthRepository();

        repository.passwordResetError = const AuthException(
          AuthFailureReason.network,
          AuthMessages.network,
        );

        return AuthBloc(repository: repository);
      },
      act: (bloc) {
        bloc.add(
          const AuthPasswordResetRequested(email: 'estudiante@unsaac.edu.pe'),
        );
      },
      expect: () => [
        const AuthLoading(),
        const AuthUnauthenticated(message: AuthMessages.network),
      ],
    );

    // Prueba 3: protección frente a enumeración de cuentas.
    //
    // Aunque el repositorio informe un usuario inexistente,
    // la respuesta visible no debe revelar esa información.
    blocTest<AuthBloc, AuthState>(
      'no revela si una cuenta está registrada',
      build: () {
        final repository = FakeAuthRepository();

        repository.passwordResetError = const AuthException(
          AuthFailureReason.invalidCredentials,
          'No existe una cuenta con este correo.',
        );

        return AuthBloc(repository: repository);
      },
      act: (bloc) {
        bloc.add(
          const AuthPasswordResetRequested(email: 'desconocido@unsaac.edu.pe'),
        );
      },
      expect: () => [
        const AuthLoading(),
        const AuthUnauthenticated(message: AuthBloc.passwordResetConfirmation),
      ],
    );
  });
}
