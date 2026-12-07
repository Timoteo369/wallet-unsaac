import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_state.dart';

enum SettingsSection {
  appearance('appearance', 'Apariencia'),
  privacy('privacy', 'Privacidad');

  const SettingsSection(this.id, this.title);

  final String id;
  final String title;

  static SettingsSection? fromId(String id) {
    for (final section in values) {
      if (section.id == id) return section;
    }
    return null;
  }
}

/// Sección seleccionada mediante el parámetro de /settings/:section.
class SettingsSectionPage extends StatelessWidget {
  const SettingsSectionPage({super.key, required this.sectionId});

  final String sectionId;

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('settings');
    }
  }

  @override
  Widget build(BuildContext context) {
    final section = SettingsSection.fromId(sectionId);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          section?.title ?? 'Ajustes',
          key: const Key('settings_section_title'),
        ),
        leading: IconButton(
          key: const Key('settings_section_back'),
          tooltip: 'Volver a ajustes',
          onPressed: () => _back(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: switch (section) {
        SettingsSection.appearance => const _AppearanceSettings(),
        SettingsSection.privacy => const _PrivacySettings(),
        null => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Sección de ajustes no encontrada.',
                key: Key('settings_invalid_section'),
              ),
              const SizedBox(height: 16),
              TextButton(
                key: const Key('settings_invalid_back'),
                onPressed: () => context.goNamed('settings'),
                child: const Text('Volver a ajustes'),
              ),
            ],
          ),
        ),
      },
    );
  }
}

class _AppearanceSettings extends StatelessWidget {
  const _AppearanceSettings();

  @override
  Widget build(BuildContext context) => BlocBuilder<ThemeCubit, ThemeState>(
    builder: (context, state) => ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Modo de apariencia',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        for (final (mode, id, label) in [
          (ThemeMode.system, 'system', 'Seguir al sistema'),
          (ThemeMode.light, 'light', 'Claro'),
          (ThemeMode.dark, 'dark', 'Oscuro'),
        ])
          ListTile(
            key: Key('settings_theme_$id'),
            title: Text(label),
            selected: state.mode == mode,
            trailing: state.mode == mode ? const Icon(Icons.check) : null,
            onTap: () => context.read<ThemeCubit>().setMode(mode),
          ),
      ],
    ),
  );
}

class _PrivacySettings extends StatelessWidget {
  const _PrivacySettings();

  @override
  Widget build(BuildContext context) => BlocBuilder<PrivacyCubit, PrivacyState>(
    builder: (context, state) => ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SwitchListTile(
          key: const Key('settings_privacy_switch'),
          title: const Text('Ocultar importes'),
          subtitle: const Text('También se aplica a Billetera y movimientos.'),
          value: state.isHidden,
          onChanged: (hidden) {
            final cubit = context.read<PrivacyCubit>();
            if (hidden) {
              cubit.hide();
            } else {
              cubit.show();
            }
          },
        ),
      ],
    ),
  );
}
