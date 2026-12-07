import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/edit_display_name_dialog.dart';

/// Perfil del usuario autenticado en la segunda rama del shell.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.user});

  final AuthUser? user;

  Future<void> _edit(BuildContext context, AuthUser currentUser) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => EditDisplayNameDialog(user: currentUser),
    );
    if (!context.mounted || name == null || context.read<AuthBloc>().isClosed) {
      return;
    }
    if (name != currentUser.displayName?.trim()) {
      context.read<AuthBloc>().add(AuthDisplayNameUpdateRequested(name: name));
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = user;
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: currentUser == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                CircleAvatar(radius: 30, child: Text(currentUser.initial)),
                const SizedBox(height: 24),
                Text(
                  currentUser.label,
                  key: const Key('profile_name'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  currentUser.email,
                  key: const Key('profile_email'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const Key('profile_edit'),
                  onPressed: context.read<AuthBloc>().state is AuthLoading
                      ? null
                      : () => _edit(context, currentUser),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Editar perfil'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('profile_logout'),
                  onPressed: context.read<AuthBloc>().state is AuthLoading
                      ? null
                      : () => context.read<AuthBloc>().add(
                          const AuthLogoutRequested(),
                        ),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Cerrar sesión'),
                ),
              ],
            ),
    );
  }
}
