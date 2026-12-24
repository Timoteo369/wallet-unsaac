import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import '../../data/repositories/frankfurter_repository.dart';
import '../../domain/repositories/exchange_repository.dart';
import '../blocs/exchange_bloc.dart';

class ExchangePanel extends StatelessWidget {
  const ExchangePanel({super.key, required this.child, this.repository});
  final Widget child;
  final ExchangeRepository? repository;

  @override
  Widget build(BuildContext context) => RepositoryProvider<http.Client>(
    create: (_) => http.Client(),
    dispose: (client) => client.close(),
    child: BlocProvider(
      create: (context) => ExchangeBloc(
        repository ??
            FrankfurterRepository(client: context.read<http.Client>()),
      ),
      child: child,
    ),
  );
}

class ExchangeCard extends StatelessWidget {
  const ExchangeCard({super.key});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Tipo de cambio USD/PEN'),
          const SizedBox(height: 8),
          BlocBuilder<ExchangeBloc, ExchangeState>(
            builder: (context, state) {
              void request() =>
                  context.read<ExchangeBloc>().add(const ExchangeRequested());
              return switch (state) {
                ExchangeInitial() => OutlinedButton(
                  onPressed: request,
                  child: const Text('Consultar tipo de cambio'),
                ),
                ExchangeLoading() => const LinearProgressIndicator(),
                ExchangeReady(:final value) => Column(
                  children: [
                    Text(
                      '1 ${value.base} = ${value.rate.toStringAsFixed(4)} ${value.quote}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      'Referencia del ${value.date.toIso8601String().substring(0, 10)} · Frankfurter',
                    ),
                    const Text(
                      'Tasa referencial diaria, sin cotización bancaria en vivo.',
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: request,
                      child: const Text('Actualizar cambio'),
                    ),
                  ],
                ),
                ExchangeFailure(:final reason) => Column(
                  children: [
                    Text(reason.message),
                    TextButton(
                      onPressed: request,
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              };
            },
          ),
        ],
      ),
    ),
  );
}
