import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/auth/data/firebase_auth_error_mapper.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_failure.dart';

void main() {
  group('FirebaseAuthErrorMapper', () {
    // Relaciona los códigos del SDK de Firebase con
    // los motivos definidos en nuestro dominio.
    const cases = <String, AuthFailureReason>{
      'invalid-email': AuthFailureReason.invalidEmail,
      'user-disabled': AuthFailureReason.userDisabled,
      'user-not-found': AuthFailureReason.invalidCredentials,
      'wrong-password': AuthFailureReason.invalidCredentials,
      'invalid-credential': AuthFailureReason.invalidCredentials,
      'email-already-in-use': AuthFailureReason.emailAlreadyInUse,
      'weak-password': AuthFailureReason.weakPassword,
      'operation-not-allowed': AuthFailureReason.operationNotAllowed,
      'too-many-requests': AuthFailureReason.tooManyRequests,
      'network-request-failed': AuthFailureReason.network,
    };

    // Cada código se evalúa como una prueba independiente.
    for (final entry in cases.entries) {
      test('traduce ${entry.key} al motivo correspondiente', () {
        // Simulamos una excepción del SDK sin conectar Firebase.
        final firebaseError = FirebaseAuthException(
          code: entry.key,
          message: 'Error técnico de prueba',
        );

        // El mapper transforma la excepción externa
        // en una excepción de nuestro dominio.
        final result = FirebaseAuthErrorMapper.map(firebaseError);

        expect(result.reason, entry.value);

        // El mensaje mostrado debe ser el definido
        // por la aplicación, no el del SDK.
        expect(result.message, AuthMessages.forReason(entry.value));
      });
    }

    // Los códigos desconocidos no deben propagarse
    // directamente hasta la interfaz.
    test('un código desconocido produce un error genérico', () {
      final firebaseError = FirebaseAuthException(
        code: 'error-no-registrado',
        message: 'Detalle interno confidencial',
      );

      final result = FirebaseAuthErrorMapper.map(firebaseError);

      expect(result.reason, AuthFailureReason.unknown);
      expect(result.message, AuthMessages.unknown);
      expect(result.message, isNot(contains('Detalle interno confidencial')));
    });

    // Firebase devuelve códigos sin el prefijo "auth/".
    // Un código con ese prefijo no coincide con los casos
    // documentados y debe recibir el tratamiento genérico.
    test('un código con prefijo incorrecto no coincide', () {
      final firebaseError = FirebaseAuthException(code: 'auth/wrong-password');

      final result = FirebaseAuthErrorMapper.map(firebaseError);

      expect(result.reason, AuthFailureReason.unknown);
    });
  });
}
