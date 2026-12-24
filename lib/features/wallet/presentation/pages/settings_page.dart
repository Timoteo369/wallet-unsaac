import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/features/service_access/data/github_access_repository.dart';
import 'package:wallet_unsaac/features/service_access/presentation/access_bloc.dart';
import 'package:wallet_unsaac/features/service_access/presentation/access_card.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'settings_section_page.dart';

/// Tercera pestaña de la billetera.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => RepositoryProvider<http.Client>(
    create: (_) => http.Client(),
    dispose: (client) => client.close(),
    child: BlocProvider(
      create: (context) => AccessBloc(
        GithubAccessRepository(
          client: context.read<http.Client>(),
          token: ApiConfig.githubToken,
        ),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Ajustes', key: Key('settings_page_title')),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final section in SettingsSection.values)
              ListTile(
                key: Key('settings_${section.id}'),
                title: Text(section.title),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.pushNamed(
                  'settings-section',
                  pathParameters: {'section': section.id},
                ),
              ),
            const SizedBox(height: 12),
            const AccessCard(),
          ],
        ),
      ),
    ),
  );
}
