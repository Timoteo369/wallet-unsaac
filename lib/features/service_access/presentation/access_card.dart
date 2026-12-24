import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'access_bloc.dart';

class AccessCard extends StatelessWidget {
  const AccessCard({super.key});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Acceso a GitHub'),
          const SizedBox(height: 8),
          BlocBuilder<AccessBloc, AccessState>(
            builder: (context, state) {
              if (state is AccessLoading) {
                return const LinearProgressIndicator();
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state is AccessGranted) const Text('Acceso verificado'),
                  if (state is AccessDenied) Text(state.problem.message),
                  OutlinedButton(
                    onPressed: () =>
                        context.read<AccessBloc>().add(const VerifyAccess()),
                    child: Text(
                      state is AccessDenied
                          ? 'Reintentar acceso'
                          : 'Verificar acceso',
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}
