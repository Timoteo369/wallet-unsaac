import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_bloc.dart';
import '../bloc/auth_state.dart';

/// Controla qué pantalla puede ver el usuario según su sesión.
///
/// Las pantallas se reciben mediante builders para evitar
/// acoplar esta clase a las páginas concretas.
class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    required this.authenticatedBuilder,
    required this.unauthenticatedBuilder,
  });

  /// Construye la billetera cuando existe una sesión.
  final WidgetBuilder authenticatedBuilder;

  /// Construye el formulario cuando no existe una sesión.
  final WidgetBuilder unauthenticatedBuilder;

  /// Obtiene el mensaje opcional del estado actual.
  static String? _message(AuthState state) {
    return switch (state) {
      AuthAuthenticated(:final message) => message,
      AuthUnauthenticated(:final message) => message,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      // Escucha únicamente los mensajes nuevos.
      listenWhen: (previous, current) {
        final message = _message(current);

        return message != null &&
            message.isNotEmpty &&
            message != _message(previous);
      },

      listener: (context, state) {
        final message = _message(state);

        // No mostrar notificaciones si no existe un mensaje.
        if (message == null || message.isEmpty) return;

        // Distinguir una interrupción inesperada
        // de un cierre de sesión voluntario.
        final sessionExpired =
            state is AuthUnauthenticated && state.sessionEndedUnexpectedly;

        final messenger = ScaffoldMessenger.maybeOf(context);

        if (messenger == null) return;

        // Evitar la acumulación de notificaciones.
        messenger.hideCurrentSnackBar();

        messenger.showSnackBar(
          SnackBar(
            content: Text(message),

            // Mostrar esta acción únicamente cuando
            // la sesión termina inesperadamente.
            action: sessionExpired
                ? SnackBarAction(
                    label: 'Volver a iniciar sesión',
                    onPressed: () {
                      messenger.hideCurrentSnackBar();

                      // Volver a la pantalla principal,
                      // donde AuthGate muestra el login.
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                  )
                : null,
          ),
        );
      },

      // No desmonta el formulario durante una operación.
      buildWhen: (previous, current) {
        return current is! AuthLoading || previous is AuthInitial;
      },

      builder: (context, state) {
        return switch (state) {
          AuthAuthenticated() => authenticatedBuilder(context),

          AuthUnauthenticated() => unauthenticatedBuilder(context),

          // Estado inicial o recuperación de sesión.
          _ => const _AuthSplash(),
        };
      },
    );
  }
}

/// Pantalla de espera mientras se recupera la sesión.
class _AuthSplash extends StatelessWidget {
  const _AuthSplash();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.account_balance_wallet_rounded,
              size: 48,
              color: scheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Wallet UNSAAC',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 20),
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            const Text('Verificando sesión...'),
          ],
        ),
      ),
    );
  }
}
