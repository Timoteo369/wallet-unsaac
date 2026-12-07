import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// Respuesta estable para rutas desconocidas, sin detalles internos.
class RouteErrorPage extends StatelessWidget {
  const RouteErrorPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ruta no disponible')),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('No encontramos esa página.'),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('route_error_home'),
              onPressed: () => context.goNamed('home'),
              child: const Text('Volver al inicio'),
            ),
          ],
        ),
      ),
    ),
  );
}
