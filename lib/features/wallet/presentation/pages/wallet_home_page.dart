import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_repository.dart';
import 'package:wallet_unsaac/features/exchange/presentation/widgets/exchange_card.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/seed_color_picker.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_state.dart';

import 'package:wallet_unsaac/features/wallet/presentation/widgets/balance_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/firebase_status_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';

import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_form_sheet.dart';

import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';

import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';

import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/edit_display_name_dialog.dart';

/// Pantalla principal de Wallet UNSAAC.
///
/// Utiliza MovementsBloc para mostrar y actualizar los movimientos.
/// La interfaz no accede directamente al repositorio.
class WalletHomePage extends StatelessWidget {
  const WalletHomePage({
    super.key,
    required this.firebaseStatus,
    this.user,
    this.weatherRepository,
    this.exchangeRepository,
  });

  final WeatherRepository? weatherRepository;
  final ExchangeRepository? exchangeRepository;
  final FirebaseStatus firebaseStatus;

  /// Usuario autenticado que se mostrará en la billetera.
  ///
  /// Es opcional para conservar la compatibilidad
  /// con las pruebas y el modo local anteriores.
  final AuthUser? user;

  /// Reto 2: permite editar el nombre del usuario autenticado.
  Future<void> _editProfile(BuildContext context) async {
    final currentUser = user;

    // El perfil solamente puede editarse con una sesión activa.
    if (currentUser == null) return;

    final authBloc = context.read<AuthBloc>();

    if (authBloc.state is! AuthAuthenticated) return;

    // Muestra el formulario con los datos actuales.
    final updatedName = await showDialog<String>(
      context: context,
      builder: (_) => EditDisplayNameDialog(user: currentUser),
    );

    // Si el usuario cancela, no se modifica el perfil.
    if (!context.mounted || updatedName == null || authBloc.isClosed) {
      return;
    }

    // Evita solicitar una actualización innecesaria.
    if (updatedName == currentUser.displayName?.trim()) {
      return;
    }

    // La pantalla no llama directamente a Firebase.
    // AuthBloc delegará la operación al repositorio.
    authBloc.add(AuthDisplayNameUpdateRequested(name: updatedName));
  }

  /// Solicita confirmación antes de cerrar la sesión.
  ///
  /// La pantalla no llama directamente a Firebase.
  /// Únicamente envía una intención al AuthBloc.
  Future<void> _confirmLogout(BuildContext context) async {
    final authBloc = context.read<AuthBloc>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cerrar sesión'),
          content: const Text('¿Estás seguro de que deseas cerrar tu sesión?'),
          actions: [
            TextButton(
              key: const Key('logout_cancel'),
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancelar'),
            ),
            FilledButton(
              key: const Key('logout_confirm'),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Cerrar sesión'),
            ),
          ],
        );
      },
    );

    // Si el usuario cancela, no se modifica la sesión.
    if (confirmed != true || !context.mounted) {
      return;
    }

    // AuthBloc delegará el cierre al repositorio.
    authBloc.add(const AuthLogoutRequested());
  }

  @override
  Widget build(BuildContext context) {
    return WeatherPanel(
      repository: weatherRepository,
      child: ExchangePanel(
        repository: exchangeRepository,
        child: _buildScaffold(context),
      ),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Icon(
              Icons.account_balance_wallet_rounded,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            const Text(
              'Wallet UNSAAC',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
            ),
          ],
        ),
        actions: [
          // Selector de colores de la sesión 1.
          IconButton(
            key: const Key('seed_color_picker_button'),
            tooltip: 'Personalizar colores',
            icon: const Icon(Icons.palette_outlined),
            onPressed: () {
              final themeCubit = context.read<ThemeCubit>();
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (bottomSheetContext) {
                  return BlocProvider.value(
                    value: themeCubit,
                    child: const SeedColorPicker(),
                  );
                },
              );
            },
          ),
          // Cambio entre tema claro, oscuro y del sistema.
          BlocBuilder<ThemeCubit, ThemeState>(
            builder: (context, state) {
              final IconData icon;
              final String tooltip;
              switch (state.mode) {
                case ThemeMode.light:
                  icon = Icons.light_mode_outlined;
                  tooltip = 'Tema claro. Cambiar a oscuro';
                  break;
                case ThemeMode.dark:
                  icon = Icons.dark_mode_outlined;
                  tooltip = 'Tema oscuro. Cambiar a sistema';
                  break;
                case ThemeMode.system:
                  icon = Icons.brightness_auto_outlined;
                  tooltip = 'Tema del sistema. Cambiar a claro';
                  break;
              }
              return IconButton(
                key: const Key('theme_cycle_button'),
                tooltip: tooltip,
                icon: Icon(icon),
                onPressed: () {
                  context.read<ThemeCubit>().cycleMode();
                },
              );
            },
          ),
          // Menú de sesión de usuario.
          PopupMenuButton<String>(
            key: const Key('wallet_account_menu'),
            tooltip: 'Opciones de cuenta',
            // Muestra la inicial del usuario cuando hay sesión.
            icon: user == null
                ? const Icon(Icons.account_circle_outlined)
                : CircleAvatar(
                    key: const Key('wallet_account_avatar'),
                    radius: 16,
                    child: Text(user!.initial),
                  ),
            onSelected: (value) {
              if (value == 'edit_profile') {
                _editProfile(context);
              } else if (value == 'logout') {
                _confirmLogout(context);
              }
            },
            itemBuilder: (context) => [
              // Reto 2: opción de edición del perfil.
              if (user != null)
                const PopupMenuItem<String>(
                  key: Key('wallet_edit_profile_option'),
                  value: 'edit_profile',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined),
                      SizedBox(width: 12),
                      Text('Editar perfil'),
                    ],
                  ),
                ),
              // Información del perfil autenticado.
              if (user != null)
                PopupMenuItem<String>(
                  enabled: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Muestra el nombre personalizado si existe.
                      // De lo contrario, utiliza un título genérico
                      // para no repetir el correo electrónico.
                      Text(
                        user!.displayName?.trim().isNotEmpty == true
                            ? user!.displayName!.trim()
                            : 'Mi perfil',
                        key: const Key('wallet_profile_name'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user!.email,
                        key: const Key('wallet_profile_email'),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              const PopupMenuItem<String>(
                key: Key('wallet_logout_option'),
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded),
                    SizedBox(width: 12),
                    Text('Cerrar sesión'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      // Escuchar los estados del BLoC de movimientos.
      // Escuchar los errores y actualizar la interfaz por separado.
      body: BlocConsumer<MovementsBloc, MovementsState>(
        // Escuchar únicamente errores nuevos.
        // Evita presentar repetidamente el mismo mensaje.
        listenWhen: (previous, current) =>
            current is MovementsFailure && previous != current,
        listener: (context, state) {
          if (state is! MovementsFailure) return;
          // Obtener el gestor de notificaciones de la pantalla.
          final messenger = ScaffoldMessenger.of(context);
          // Evitar acumular mensajes anteriores.
          messenger.clearSnackBars();
          // Mostrar el error con una acción de reintento.
          messenger.showSnackBar(
            SnackBar(
              key: const Key('movement_error_snackbar'),
              content: Text(state.message),
              behavior: SnackBarBehavior.floating,
              action: SnackBarAction(
                label: 'Reintentar',
                onPressed: () {
                  // Ocultar el error anterior.
                  messenger.hideCurrentSnackBar();
                  // Solicitar una nueva carga.
                  context.read<MovementsBloc>().add(const MovementsStarted());
                },
              ),
            ),
          );
        },
        // BlocBuilder se encarga exclusivamente de construir la vista.
        builder: (context, state) {
          return switch (state) {
            // Estado inicial o de carga.
            MovementsInitial() || MovementsLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
            // Cuando falla la carga inicial, no hay resumen
            // disponible y se conserva la pantalla de error.
            //
            // Si ya existía un resumen, se mantiene el historial.
            MovementsFailure(
              :final message,
              :final summary,
              :final isSyncing,
            ) =>
              summary == null
                  ? _ErrorView(
                      message: message,
                      onRetry: () {
                        context.read<MovementsBloc>().add(
                          const MovementsStarted(),
                        );
                      },
                    )
                  : _MovementsView(
                      summary: summary,
                      isSaving: false,
                      isSyncing: isSyncing,
                      firebaseStatus: firebaseStatus,
                      user: user,
                    ),
            // Estado exitoso: mostrar el resumen financiero.
            MovementsReady(:final summary, :final isSaving, :final isSyncing) =>
              _MovementsView(
                summary: summary,
                isSaving: isSaving,
                isSyncing: isSyncing,
                firebaseStatus: firebaseStatus,
                user: user,
              ),
          };
        },
      ),
    );
  }
}

/// Vista que presenta el saldo y los movimientos financieros.
///
/// Recibe la información preparada por MovementsBloc.

class _MovementsView extends StatelessWidget {
  const _MovementsView({
    required this.summary,
    required this.isSaving,
    required this.isSyncing,
    required this.firebaseStatus,
    this.user,
  });

  /// Resumen financiero que permanece visible durante el guardado.
  final WalletSummary summary;

  /// Indica si se está registrando un movimiento.
  final bool isSaving;
  final bool isSyncing;
  final FirebaseStatus firebaseStatus;

  /// Usuario cuyo nombre aparecerá en el saludo.
  final AuthUser? user;

  /// Actualiza el resumen utilizando MovementsBloc.
  ///
  /// Espera a que finalice la carga para cerrar RefreshIndicator.
  Future<void> _reload(BuildContext context) async {
    final bloc = context.read<MovementsBloc>();

    final completion = bloc.stream.firstWhere(
      (state) => state is MovementsReady || state is MovementsFailure,
    );

    bloc.add(const MovementsStarted());

    await completion;
  }

  /// Abre el formulario de edición de un movimiento.
  ///
  /// Si el usuario guarda los cambios, envía un evento al BLoC.
  /// La pantalla no modifica directamente el repositorio.
  Future<void> _editMovement(BuildContext context, Movement movement) async {
    // Obtener el BLoC antes de abrir el diálogo.
    final bloc = context.read<MovementsBloc>();

    // Mostrar el formulario con los datos actuales.
    final updatedMovement = await showModalBottomSheet<Movement>(
      context: context,
      isScrollControlled: true,
      builder: (_) => MovementFormSheet(movement: movement),
    );

    // No modificar nada si el usuario cancela,
    // cierra el diálogo o no realiza cambios.
    if (!context.mounted ||
        updatedMovement == null ||
        updatedMovement == movement) {
      return;
    }

    // Solicitar la actualización mediante el BLoC.
    bloc.add(MovementUpdated(updatedMovement));
  }

  /// Registra un movimiento financiero de demostración.
  ///
  /// El importe y los datos se determinan según su tipo.
  Future<void> _addDemoMovement(BuildContext context, MovementType type) async {
    final bloc = context.read<MovementsBloc>();
    final movement = await showModalBottomSheet<Movement>(
      context: context,
      isScrollControlled: true,
      builder: (_) => MovementFormSheet(initialType: type),
    );
    if (context.mounted && movement != null && !bloc.isClosed) {
      bloc.add(MovementAdded(movement));
    }
  }

  Future<void> _confirmDelete(BuildContext context, Movement movement) async {
    final bloc = context.read<MovementsBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar movimiento'),
        content: Text(
          '¿Enviar «${movement.title}» a la papelera? Podrás restaurarlo después.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('delete_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed == true && !bloc.isClosed) {
      bloc.add(MovementRemoved(movement.id));
    }
  }

  /// Solicita confirmación antes de eliminar todo el historial.
  Future<void> _confirmClearMovements(BuildContext context) async {
    // Obtener el BLoC antes de abrir el diálogo.
    final bloc = context.read<MovementsBloc>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Vaciar historial'),
          content: const Text(
            '¿Deseas eliminar todos los movimientos? '
            'Podrás restaurarlos desde la papelera.',
          ),
          actions: [
            // Cancelar sin eliminar movimientos.
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancelar'),
            ),

            // Confirmar la eliminación.
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Vaciar'),
            ),
          ],
        );
      },
    );

    // Vaciar solo si el usuario confirmó.
    if (confirmed == true && !bloc.isClosed) {
      bloc.add(const MovementsCleared());
    }
  }

  /// Mensaje temporal para funcionalidades aún no implementadas.
  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$feature estará disponible próximamente.'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () => _reload(context),
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            sliver: SliverMainAxisGroup(
              slivers: [
                SliverList.list(
                  children: [
                    // Saludo principal.
                    // Si todavía no existe un nombre personalizado,
                    // conservamos el saludo original de la aplicación.
                    Text(
                      (user?.displayName?.trim().isNotEmpty ?? false)
                          ? 'Hola, ${user!.displayName!.trim()}'
                          : 'Hola, estudiante UNSAAC',
                      key: const Key('wallet_greeting'),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      'Este es el resumen de tus finanzas en noviembre de 2026.',
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Tarjeta del saldo con control de privacidad.
                    BlocSelector<MovementsBloc, MovementsState, WalletSummary?>(
                      selector: (state) => switch (state) {
                        MovementsReady(:final summary) => summary,
                        MovementsFailure(:final summary) => summary,
                        _ => null,
                      },
                      builder: (context, selectedSummary) =>
                          BlocBuilder<PrivacyCubit, PrivacyState>(
                            builder: (context, privacyState) => BalanceCard(
                              summary: selectedSummary ?? summary,
                              hideBalance: privacyState.isHidden,
                              onToggleVisibility: () =>
                                  context.read<PrivacyCubit>().toggle(),
                            ),
                          ),
                    ),

                    const SizedBox(height: 20),

                    // Botones para registrar ingresos y egresos.
                    Row(
                      children: [
                        // Registrar ingreso de demostración.
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () =>
                                _addDemoMovement(context, MovementType.income),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Ingreso'),
                          ),
                        ),

                        const SizedBox(width: 12),

                        // Registrar egreso de demostración.
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _addDemoMovement(context, MovementType.expense),
                            icon: const Icon(Icons.remove_rounded),
                            label: const Text('Egreso'),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // Encabezado del historial.
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Últimos movimientos',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),

                        // Funcionalidad del historial completo.
                        TextButton(
                          onPressed: () =>
                              _showComingSoon(context, 'El historial completo'),
                          child: const Text('Ver todos'),
                        ),

                        // Menú de opciones del historial.
                        PopupMenuButton<String>(
                          tooltip: 'Opciones del historial',
                          icon: const Icon(Icons.more_vert_rounded),

                          onSelected: (value) {
                            if (value == 'clear') {
                              _confirmClearMovements(context);
                            } else if (value == 'trash') {
                              context.pushNamed('trash');
                            }
                          },

                          itemBuilder: (context) => const [
                            PopupMenuItem<String>(
                              value: 'trash',
                              child: Row(
                                children: [
                                  Icon(Icons.delete_outline),
                                  SizedBox(width: 12),
                                  Text('Papelera'),
                                ],
                              ),
                            ),
                            PopupMenuItem<String>(
                              value: 'clear',
                              child: Row(
                                children: [
                                  Icon(Icons.delete_sweep_outlined),
                                  SizedBox(width: 12),
                                  Text('Vaciar historial'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // =====================================================
                    // RETO 4: CONTROLES PARA FILTRAR MOVIMIENTOS
                    // =====================================================
                    const SizedBox(height: 8),

                    // Observar únicamente el filtro seleccionado y
                    // si el estado permite cambiarlo.
                    //
                    // BlocSelector evita reconstruir estos controles
                    // cuando únicamente cambia el saldo o el guardado.
                    BlocSelector<
                      MovementsBloc,
                      MovementsState,
                      ({MovementFilter filter, bool enabled})
                    >(
                      selector: (state) {
                        return switch (state) {
                          // Permitir cambios cuando el resumen está listo.
                          MovementsReady(:final filter) => (
                            filter: filter,
                            enabled: true,
                          ),

                          // Conservar visualmente el filtro tras un error.
                          // El manejador actual solo acepta MovementsReady.
                          MovementsFailure(:final filter) => (
                            filter: filter,
                            enabled: false,
                          ),

                          // No permitir cambios durante la carga inicial.
                          _ => (filter: MovementFilter.all, enabled: false),
                        };
                      },

                      builder: (context, selection) {
                        return Wrap(
                          key: const Key('movement_filter_controls'),
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (final filter in MovementFilter.values)
                              ChoiceChip(
                                key: Key('movement_filter_${filter.name}'),

                                // Nombre que verá el usuario.
                                label: Text(switch (filter) {
                                  MovementFilter.all => 'Todos',
                                  MovementFilter.income => 'Ingresos',
                                  MovementFilter.expense => 'Egresos',
                                }),

                                // Marcar el filtro actualmente seleccionado.
                                selected: selection.filter == filter,

                                // No consultar el repositorio directamente.
                                // El cambio se solicita mediante un evento.
                                onSelected: selection.enabled
                                    ? (isSelected) {
                                        if (!isSelected) return;

                                        context.read<MovementsBloc>().add(
                                          MovementsFilterChanged(filter),
                                        );
                                      }
                                    : null,
                              ),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 12),
                    const _MovementSearchField(),

                    const SizedBox(height: 4),

                    // Mostrar el progreso mientras se registra un movimiento.
                    // El saldo y el historial permanecen visibles.
                    if (isSaving) ...[
                      const LinearProgressIndicator(
                        key: Key('movement_saving_progress'),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Guardando...',
                        key: Key('movement_saving_text'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      const SizedBox(height: 12),
                    ],
                    if (isSyncing) ...[
                      const LinearProgressIndicator(
                        key: Key('movement_sync_progress'),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Sincronizando...',
                        key: Key('movement_sync_text'),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // =====================================================
                  ],
                ),
                // RETO 4: LISTA FILTRADA CON BLOCSELECTOR
                // =====================================================

                // Seleccionar únicamente el resumen financiero y el
                // filtro. Los cambios de isSaving no necesitan
                // reconstruir innecesariamente la lista.
                BlocSelector<
                  MovementsBloc,
                  MovementsState,
                  ({
                    WalletSummary summary,
                    MovementFilter filter,
                    String query,
                  })?
                >(
                  selector: (state) {
                    // Estado normal: utilizar el resumen y filtro
                    // proporcionados por MovementsReady.
                    if (state is MovementsReady) {
                      return (
                        summary: state.summary,
                        filter: state.filter,
                        query: state.query,
                      );
                    }

                    // Reto 3: conservar los movimientos visibles
                    // cuando ocurre un error de operación.
                    if (state is MovementsFailure && state.summary != null) {
                      return (
                        summary: state.summary!,
                        filter: state.filter,
                        query: state.query,
                      );
                    }

                    // No hay información financiera disponible.
                    return null;
                  },

                  builder: (context, selection) {
                    // No construir una lista si no existe resumen.
                    if (selection == null) {
                      return const SliverToBoxAdapter();
                    }

                    // Utilizar el getter visibleMovements del Reto 4.
                    //
                    // La lógica de filtrado permanece en MovementsReady,
                    // no se duplica dentro de la interfaz.
                    final visibleMovements = MovementsReady(
                      selection.summary,
                      filter: selection.filter,
                      query: selection.query,
                    ).visibleMovements;

                    // Caso 1: el historial completo está vacío.
                    if (!selection.summary.movements.any(
                      (movement) => !movement.isDeleted,
                    )) {
                      return SliverToBoxAdapter(
                        child: _EmptyMovements(
                          onCreate: () =>
                              _addDemoMovement(context, MovementType.expense),
                        ),
                      );
                    }

                    // Caso 2: existen movimientos, pero ninguno
                    // coincide con el filtro seleccionado.
                    if (visibleMovements.isEmpty) {
                      return SliverToBoxAdapter(
                        child: Padding(
                          key: const Key('movement_filter_empty'),
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Text(
                              selection.query.trim().isEmpty
                                  ? 'No hay movimientos para este filtro.'
                                  : 'No hay movimientos que coincidan con la búsqueda.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      );
                    }

                    // Caso 3: mostrar los movimientos filtrados.
                    final hidden = context.select(
                      (PrivacyCubit c) => c.state.isHidden,
                    );
                    final indices = <Key, int>{
                      for (final (index, item) in visibleMovements.indexed)
                        ValueKey(item.id): index,
                    };
                    return SliverList.builder(
                      key: const Key('movements_list'),
                      findChildIndexCallback: (key) => indices[key],
                      itemCount: visibleMovements.length,
                      itemBuilder: (context, index) {
                        final movement = visibleMovements[index];
                        return Padding(
                          key: ValueKey(movement.id),
                          padding: const EdgeInsets.only(bottom: 10),
                          child: MovementTile(
                            key: Key('movement_tile_${movement.id}'),
                            movement: movement,
                            hideAmount: hidden,
                            onTap: () => context.pushNamed(
                              'movement-detail',
                              pathParameters: {'id': movement.id},
                            ),

                            // Abrir el formulario de edición.
                            onEdit: () {
                              _editMovement(context, movement);
                            },

                            // Solicitar eliminación mediante el BLoC.
                            onDelete: () {
                              _confirmDelete(context, movement);
                            },
                          ),
                        );
                      },
                    );
                  },
                ),

                SliverList.list(
                  children: [
                    const SizedBox(height: 12),

                    const WeatherCard(),
                    const SizedBox(height: 12),
                    const ExchangeCard(),
                    const SizedBox(height: 16),
                    // Estado de conexión con Firebase.
                    FirebaseStatusCard(status: firebaseStatus),

                    const SizedBox(height: 16),

                    // Información de la aplicación.
                    Center(
                      child: Text(
                        'Datos de demostración · Wallet UNSAAC 1.0.0',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Vista de error con opción de reintento.
class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 56, color: scheme.error),

            const SizedBox(height: 16),

            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),

            const SizedBox(height: 8),

            Text(
              'Revisa la conexión y vuelve a intentarlo.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),

            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Búsqueda local sobre el resumen ya cargado.
class _MovementSearchField extends StatefulWidget {
  const _MovementSearchField();

  @override
  State<_MovementSearchField> createState() => _MovementSearchFieldState();
}

class _MovementSearchFieldState extends State<_MovementSearchField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    final state = context.read<MovementsBloc>().state;
    _controller = TextEditingController(
      text: switch (state) {
        MovementsReady(:final query) => query,
        MovementsFailure(:final query) => query,
        _ => '',
      },
    )..addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _controller.removeListener(_refresh);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('movement_search_field'),
      controller: _controller,
      onChanged: (query) =>
          context.read<MovementsBloc>().add(MovementsSearchChanged(query)),
      decoration: InputDecoration(
        hintText: 'Buscar por título o categoría',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                key: const Key('movement_search_clear'),
                tooltip: 'Limpiar búsqueda',
                onPressed: () {
                  _controller.clear();
                  context.read<MovementsBloc>().add(
                    const MovementsSearchChanged(''),
                  );
                },
                icon: const Icon(Icons.close),
              ),
      ),
    );
  }
}

/// Vista que aparece cuando no existen movimientos.
class _EmptyMovements extends StatelessWidget {
  const _EmptyMovements({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 40,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),

            const SizedBox(height: 12),

            const Text('Todavía no registraste movimientos.'),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('empty_add_movement'),
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nueva transacción'),
            ),
          ],
        ),
      ),
    );
  }
}
