import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';

import 'fake_auth_repository.dart';

/// Sesión local simulada para pruebas de billetera anteriores a S3.
FakeAuthRepository authenticatedAuthRepository() => FakeAuthRepository(
  user: const AuthUser(
    uid: 'wallet-test-user',
    email: 'wallet-test@example.com',
    displayName: 'Estudiante UNSAAC',
  ),
);
