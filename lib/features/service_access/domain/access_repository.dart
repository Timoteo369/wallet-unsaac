abstract interface class AccessRepository {
  Future<void> verify();
}

enum AccessProblem {
  missing('Falta configurar la credencial de GitHub.'),
  invalid('401 · Credencial inválida o vencida. Renueva la credencial.'),
  forbidden(
    '403 · Acceso denegado. Revisa los permisos y las políticas del servicio.',
  ),
  limited('Límite de consultas alcanzado. Espera antes de reintentar.'),
  unavailable('Servicio temporalmente indisponible.'),
  network('No se pudo conectar. Comprueba tu conexión.'),
  timeout('Se agotó el tiempo de espera.'),
  malformed('El servicio devolvió una respuesta inesperada.'),
  unknown('No se pudo verificar el acceso.');

  const AccessProblem(this.message);
  final String message;

  bool get transient =>
      this == network || this == timeout || this == unavailable;
}

final class AccessException implements Exception {
  const AccessException(this.problem);
  final AccessProblem problem;
}
