import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';

/// Detalle de un movimiento localizado en el resumen completo.
class MovementDetailPage extends StatelessWidget {
  const MovementDetailPage({super.key, required this.movementId});

  final String movementId;

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('home');
    }
  }

  Movement? _find(WalletSummary summary) {
    for (final movement in summary.movements) {
      if (movement.id == movementId) return movement;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Detalle de movimiento'),
      leading: IconButton(
        key: const Key('movement_detail_back'),
        tooltip: 'Volver',
        onPressed: () => _back(context),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
    ),
    body: BlocBuilder<MovementsBloc, MovementsState>(
      builder: (context, state) {
        if (state is MovementsInitial || state is MovementsLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is MovementsFailure && state.summary == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('No se pudo cargar el movimiento.'),
                TextButton(
                  onPressed: () => context.read<MovementsBloc>().add(
                    const MovementsStarted(),
                  ),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          );
        }
        final summary = switch (state) {
          MovementsReady(:final summary) => summary,
          MovementsFailure(:final summary) => summary!,
          _ => throw StateError('Estado de movimientos inesperado'),
        };
        final movement = _find(summary);
        if (movement == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Movimiento no encontrado.'),
                TextButton(
                  key: const Key('movement_missing_home'),
                  onPressed: () => context.goNamed('home'),
                  child: const Text('Volver a la billetera'),
                ),
              ],
            ),
          );
        }
        return BlocBuilder<PrivacyCubit, PrivacyState>(
          builder: (context, privacy) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(movement.title, key: const Key('movement_detail_title')),
              const SizedBox(height: 12),
              Text(movement.category),
              const SizedBox(height: 12),
              Text(formatShortDate(movement.date)),
              const SizedBox(height: 12),
              Text(
                privacy.isHidden
                    ? MovementTile.hiddenAmount
                    : '${movement.isIncome ? '+' : '-'} '
                          '${MoneyFormat.soles(movement.amount)}',
                key: const Key('movement_detail_amount'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
