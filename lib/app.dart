import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';

// Autenticación: Sesión 03.
import 'package:wallet_unsaac/features/auth/data/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';

// Billetera: Sesiones anteriores.
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/balance_cubit.dart';

import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';

import 'package:wallet_unsaac/features/auth/data/firebase_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/auth_gate.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/register_page.dart';

import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';

/// Widget principal de Wallet UNSAAC.
///
/// Integra los repositorios, BLoC y Cubits de la billetera,
/// conservando las funcionalidades de las sesiones anteriores.
class WalletApp extends StatelessWidget {
  const WalletApp({
    super.key,
    required this.firebaseStatus,
    this.initialThemeMode = ThemeMode.system,
    this.repository,
    this.authRepository,
  });

  /// Estado de inicialización de Firebase.
  final FirebaseStatus firebaseStatus;

  /// Tema recuperado al iniciar la aplicación.
  final ThemeMode initialThemeMode;

  /// Repositorio opcional de movimientos.
  final WalletRepository? repository;

  /// Repositorio opcional de autenticación.
  ///
  /// Permite inyectar implementaciones reales o simuladas.
  final AuthRepository? authRepository;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        // Repositorio de movimientos: Sesión 02.
        RepositoryProvider<WalletRepository>(
          create: (_) => repository ?? InMemoryWalletRepository(),
        ),

        // Repositorio de autenticación: Sesión 03.
        //
        // Temporalmente usa el modo local por defecto.
        // La selección automática de Firebase se incorporará
        // cuando conectemos el formulario de acceso.

        // Repositorio de autenticación.
        //
        // Prioridad:
        // 1. Repositorio inyectado para pruebas.
        // 2. Firebase real si está inicializado.
        // 3. Implementación local si Firebase no está disponible.
        RepositoryProvider<AuthRepository>(
          create: (_) =>
              authRepository ??
              (firebaseStatus.isReady
                  ? FirebaseAuthRepository()
                  : InMemoryAuthRepository()),
          dispose: (authRepo) {
            if (authRepo is InMemoryAuthRepository) {
              unawaited(authRepo.dispose());
            }
          },
        ),
      ],

      child: BlocProvider<ThemeCubit>(
        // Conserva el tema recuperado al iniciar.
        create: (_) => ThemeCubit(initialMode: initialThemeMode),

        child: BlocBuilder<ThemeCubit, ThemeState>(
          builder: (context, themeState) {
            return MaterialApp(
              title: 'Wallet UNSAAC',
              debugShowCheckedModeBanner: false,

              // Conservar el sistema de temas personalizado.
              theme: AppTheme.light(seedColor: themeState.seedColor),
              darkTheme: AppTheme.dark(seedColor: themeState.seedColor),
              themeMode: themeState.mode,

              home: MultiBlocProvider(
                providers: [
                  // NUEVO: BLoC de autenticación.
                  //
                  // Observa la sesión desde el inicio.
                  BlocProvider<AuthBloc>(
                    lazy: false,
                    create: (context) =>
                        AuthBloc(repository: context.read<AuthRepository>())
                          ..add(const AuthStarted()),
                  ),

                  // Cubit de privacidad: se conserva.
                  BlocProvider<PrivacyCubit>(create: (_) => PrivacyCubit()),

                  // Cubit de saldo: se conserva.
                  BlocProvider<BalanceCubit>(
                    create: (context) =>
                        BalanceCubit(context.read<WalletRepository>()),
                  ),

                  // BLoC de movimientos: se conserva.
                  BlocProvider<MovementsBloc>(
                    lazy: false,
                    create: (context) => MovementsBloc(
                      repository: context.read<WalletRepository>(),
                    )..add(const MovementsStarted()),
                  ),
                ],

                // Temporalmente seguimos mostrando la billetera.
                // En los siguientes pasos se sustituirá por
                // AuthGate cuando exista LoginPage.

                // Activa la protección cuando Firebase está
                // disponible o se inyecta un repositorio de
                // autenticación para pruebas.
                //
                // En el modo local heredado se conserva la
                // billetera para no romper las pruebas previas.
                child: firebaseStatus.isReady || authRepository != null
                    ? AuthGate(
                        // Construye la billetera con el usuario autenticado.
                        authenticatedBuilder: (context) {
                          final authState = context.read<AuthBloc>().state;

                          return WalletHomePage(
                            firebaseStatus: firebaseStatus,

                            // Solo entregamos datos cuando hay una sesión válida.
                            user: authState is AuthAuthenticated
                                ? authState.user
                                : null,
                          );
                        },

                        // Pantalla para usuarios sin sesión.
                        unauthenticatedBuilder: (context) {
                          return LoginPage(
                            onRegister: () {
                              // Guardar la referencia al mismo
                              // AuthBloc antes de navegar.
                              final authBloc = context.read<AuthBloc>();

                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => BlocProvider.value(
                                    value: authBloc,
                                    child: const RegisterPage(),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      )
                    : WalletHomePage(firebaseStatus: firebaseStatus),
              ),
            );
          },
        ),
      ),
    );
  }
}
