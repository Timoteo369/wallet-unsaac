import 'package:firebase_core/firebase_core.dart';
import 'package:wallet_unsaac/core/config/environment.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';

abstract final class FirebaseBootstrap {
  static Future<FirebaseStatus> initialize(Environment environment) async {
    if (!environment.usesFirebase) return const FirebaseStatus.notConfigured();

    // Android proporciona las opciones desde los recursos del flavor PROD.
    final app = await Firebase.initializeApp();
    const expectedProject = String.fromEnvironment('APP_ENV') == 'prod'
        ? 'wallet-unsaac-fc514'
        : '';
    if (expectedProject.isEmpty || app.options.projectId != expectedProject) {
      throw const FormatException(
        'El proyecto configurado no corresponde a PROD.',
      );
    }
    return const FirebaseStatus.ready();
  }
}
