enum ExchangeFailureReason {
  network('Sin conexión con Frankfurter. Revisa la red.'),
  timeout('Frankfurter tardó demasiado en responder.'),
  server('Frankfurter no está disponible por el momento.'),
  rejected('Frankfurter rechazó la consulta USD/PEN.'),
  invalid('La respuesta de Frankfurter no contiene una tasa USD/PEN válida.'),
  unknown('No se pudo consultar el tipo de cambio.');

  const ExchangeFailureReason(this.message);
  final String message;
}

final class ExchangeException implements Exception {
  const ExchangeException(this.reason);
  final ExchangeFailureReason reason;
}
