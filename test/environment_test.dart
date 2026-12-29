import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/config/environment.dart';
import 'package:wallet_unsaac/core/config/firebase_bootstrap.dart';
import 'package:firebase_core/firebase_core.dart';

void main() {
  test('DEV usa memoria sin inicializar el SDK de producción', () async {
    final env = Environment.resolve('dev', 'dev');
    expect(env.packageId, 'pe.edu.unsaac.wallet_unsaac.dev');
    expect(env.usesFirebase, isFalse);
    expect((await FirebaseBootstrap.initialize(env)).isReady, isFalse);
    expect(Firebase.apps, isEmpty);
  });
  test('PROD conserva paquete y exige Firebase', () {
    final env = Environment.resolve('prod', 'prod');
    expect(env.packageId, 'pe.edu.unsaac.wallet_unsaac');
    expect(env.usesFirebase, isTrue);
    expect(env.packageId, isNot(Environment.dev.packageId));
  });
  for (final pair in [
    (null, 'prod'),
    ('dev', 'prod'),
    ('prod', 'dev'),
    ('dev', ''),
    ('prod', ''),
    ('qa', 'qa'),
  ]) {
    test('Bloquea flavor y configuración $pair', () {
      expect(
        () => Environment.resolve(pair.$1, pair.$2),
        throwsFormatException,
      );
    });
  }
}
