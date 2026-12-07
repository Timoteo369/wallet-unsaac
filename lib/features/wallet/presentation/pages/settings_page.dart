import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'settings_section_page.dart';

/// Tercera pestaña de la billetera.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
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
      ],
    ),
  );
}
