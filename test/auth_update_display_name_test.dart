import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/core/config/demo_credentials.dart';
import 'package:wallet_unsaac/features/auth/data/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_failure.dart';

void main() {
  group('Reto 2: Actualización del nombre de usuario', () {
    late InMemoryAuthRepository repository;
    late String demoPassword;

    setUp(() {
      // Se crea un repositorio independiente para cada prueba.
      // Sin latencia para que las pruebas sean rápidas.
      demoPassword = Random.secure()
          .nextInt(1 << 30)
          .toString()
          .padLeft(10, '0');
      repository = InMemoryAuthRepository(
        latency: Duration.zero,
        demoPassword: demoPassword,
      );
    });

    tearDown(() async {
      // Libera el controlador de eventos del repositorio.
      await repository.dispose();
    });

    test('actualiza el nombre conservando UID y correo', () async {
      // Inicia sesión con la cuenta local de demostración.
      final original = await repository.signIn(
        email: DemoCredentials.email,
        password: demoPassword,
      );

      // Modifica únicamente el nombre visible.
      final updated = await repository.updateDisplayName('Timoteo Quispe');

      // La identidad no debe cambiar.
      expect(updated.uid, original.uid);
      expect(updated.email, original.email);

      // Verifica los nuevos datos del perfil.
      expect(updated.displayName, 'Timoteo Quispe');
      expect(updated.label, 'Timoteo Quispe');
      expect(updated.initial, 'T');

      // El repositorio conserva el usuario actualizado.
      expect(repository.currentUser, updated);

      // Equatable reconoce que el perfil cambió.
      expect(updated, isNot(original));
    });

    test('elimina espacios y conserva el nombre al volver a entrar', () async {
      await repository.signIn(
        email: DemoCredentials.email,
        password: demoPassword,
      );

      // Introduce espacios al inicio y al final.
      final updated = await repository.updateDisplayName('  Ana Quispe  ');

      expect(updated.displayName, 'Ana Quispe');

      // Cierra sesión y vuelve a iniciar.
      await repository.signOut();

      final restored = await repository.signIn(
        email: DemoCredentials.email,
        password: demoPassword,
      );

      // La actualización persiste mientras exista el repositorio.
      expect(restored.displayName, 'Ana Quispe');
      expect(restored.initial, 'A');
    });

    test('rechaza nombres vacíos sin modificar el perfil', () async {
      final original = await repository.signIn(
        email: DemoCredentials.email,
        password: demoPassword,
      );

      // Un nombre compuesto solamente por espacios no es válido.
      await expectLater(
        repository.updateDisplayName('   '),
        throwsA(
          isA<AuthException>().having(
            (error) => error.message,
            'mensaje',
            'El nombre no puede estar vacío.',
          ),
        ),
      );

      // Después del error, el usuario sigue siendo el mismo.
      expect(repository.currentUser, original);
    });

    test('impide actualizar el perfil sin iniciar sesión', () async {
      // No se realiza ningún inicio de sesión.
      expect(repository.currentUser, isNull);

      await expectLater(
        repository.updateDisplayName('Ana Quispe'),
        throwsA(
          isA<AuthException>().having(
            (error) => error.reason,
            'motivo',
            AuthFailureReason.invalidCredentials,
          ),
        ),
      );

      // No debe crearse una sesión como consecuencia.
      expect(repository.currentUser, isNull);
    });
  });
}
