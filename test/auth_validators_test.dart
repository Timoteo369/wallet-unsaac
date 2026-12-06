import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/auth/presentation/validators/auth_validators.dart';

void main() {
  group('AuthValidators - correo electrónico', () {
    test('rechaza un correo vacío o nulo', () {
      expect(AuthValidators.email(null), isNotNull);
      expect(AuthValidators.email(''), isNotNull);
    });

    test('rechaza correos con formato incorrecto', () {
      expect(AuthValidators.email('correo-invalido'), isNotNull);
      expect(AuthValidators.email('usuario@'), isNotNull);
      expect(AuthValidators.email('usuario@dominio'), isNotNull);
    });

    test('acepta un correo electrónico válido', () {
      expect(AuthValidators.email('estudiante@unsaac.edu.pe'), isNull);
    });
  });

  group('AuthValidators - contraseña', () {
    test('rechaza una contraseña vacía o nula', () {
      expect(AuthValidators.password(null), isNotNull);
      expect(AuthValidators.password(''), isNotNull);
    });

    test('rechaza una contraseña demasiado corta', () {
      expect(AuthValidators.password('123'), isNotNull);
    });

    test('acepta una contraseña válida', () {
      expect(AuthValidators.password('Clave123!'), isNull);
    });
  });

  group('AuthValidators - confirmación', () {
    test('requiere confirmar la contraseña', () {
      expect(AuthValidators.confirmPassword(null, 'Clave123!'), isNotNull);
    });

    test('rechaza contraseñas que no coinciden', () {
      expect(
        AuthValidators.confirmPassword('OtraClave123!', 'Clave123!'),
        isNotNull,
      );
    });

    test('acepta contraseñas coincidentes', () {
      expect(AuthValidators.confirmPassword('Clave123!', 'Clave123!'), isNull);
    });
  });
}
