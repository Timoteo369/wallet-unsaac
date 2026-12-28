import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/trash_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

class TrashPage extends StatefulWidget {
  const TrashPage({super.key});

  @override
  State<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<TrashPage> {
  final _restoring = <String>{};
  late final _trash = context.read<WalletRepository>() as TrashRepository;
  late final _items = _trash.watchTrash();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Papelera'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              context.canPop() ? context.pop() : context.goNamed('home'),
        ),
      ),
      body: StreamBuilder<List<Movement>>(
        stream: _items,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('No se pudo cargar la papelera.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data!;
          if (items.isEmpty) {
            return const Center(child: Text('La papelera está vacía.'));
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final movement = items[index];
              return ListTile(
                key: Key('trash_${movement.id}'),
                title: Text(movement.title),
                subtitle: Text(
                  '${movement.category} · Eliminado: ${movement.deletedAt!.day}/${movement.deletedAt!.month}/${movement.deletedAt!.year}',
                ),
                trailing: IconButton(
                  key: Key('restore_${movement.id}'),
                  tooltip: 'Restaurar movimiento',
                  icon: const Icon(Icons.restore),
                  onPressed: _restoring.contains(movement.id)
                      ? null
                      : () async {
                          if (!_restoring.add(movement.id)) return;
                          setState(() {});
                          try {
                            await _trash.restoreMovement(movement.id);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Movimiento restaurado.'),
                              ),
                            );
                          } on Exception {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'No se pudo restaurar el movimiento.',
                                ),
                              ),
                            );
                          } finally {
                            _restoring.remove(movement.id);
                            if (mounted) setState(() {});
                          }
                        },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
