enum WeatherFailureReason {
  network('Sin conexión. Revisa tu red e inténtalo de nuevo.'),
  timeout('El servicio tardó demasiado. Inténtalo de nuevo.'),
  unauthorized('El servicio rechazó el acceso.'),
  notFound('No se encontró el recurso solicitado.'),
  server('El servicio externo no está disponible en este momento.'),
  invalidResponse('La respuesta del servicio tiene un formato inesperado.'),
  unknown('Ocurrió un error inesperado al consultar el clima.');

  const WeatherFailureReason(this.message);
  final String message;
}

class WeatherException implements Exception {
  const WeatherException(this.reason);
  final WeatherFailureReason reason;
  String get message => reason.message;
}
