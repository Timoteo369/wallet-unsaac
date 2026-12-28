/// Fallo esperado de sesión, documento inexistente o auditoría inválida.
final class WalletException implements Exception {
  const WalletException(this.message);
  final String message;
}
