import 'package:material_ui/material_ui.dart';

/// Espera a que el repositorio resuelva la sesión inicial.
class SessionSplashPage extends StatelessWidget {
  const SessionSplashPage({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Comprobando sesión...'),
        ],
      ),
    ),
  );
}
