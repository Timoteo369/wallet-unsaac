import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// Conserva el estado de cada pestaña mediante IndexedStack.
class WalletShell extends StatelessWidget {
  const WalletShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: navigationShell,
    bottomNavigationBar: NavigationBar(
      selectedIndex: navigationShell.currentIndex,
      onDestinationSelected: (index) => navigationShell.goBranch(index),
      destinations: const [
        NavigationDestination(
          key: Key('shell_home'),
          icon: Icon(Icons.account_balance_wallet_outlined),
          selectedIcon: Icon(Icons.account_balance_wallet_rounded),
          label: 'Billetera',
        ),
        NavigationDestination(
          key: Key('shell_dashboard'),
          icon: Icon(Icons.pie_chart_outline_rounded),
          selectedIcon: Icon(Icons.pie_chart_rounded),
          label: 'Panel',
        ),
        NavigationDestination(
          key: Key('shell_profile'),
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Perfil',
        ),
        NavigationDestination(
          key: Key('shell_settings'),
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings_rounded),
          label: 'Ajustes',
        ),
      ],
    ),
  );
}
