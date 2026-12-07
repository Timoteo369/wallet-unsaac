import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/router/app_router.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/auth/data/firebase_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/data/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/firestore_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/balance_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_cubit.dart';

/// Configura dependencias y conserva una instancia de GoRouter durante la app.
class WalletApp extends StatefulWidget {
  const WalletApp({
    super.key,
    required this.firebaseStatus,
    this.initialThemeMode = ThemeMode.system,
    this.repository,
    this.authRepository,
    this.initialLocation = '/splash',
  });

  final FirebaseStatus firebaseStatus;
  final ThemeMode initialThemeMode;
  final WalletRepository? repository;
  final AuthRepository? authRepository;

  /// Permite probar una URL inicial sin depender de Firebase real.
  final String initialLocation;

  @override
  State<WalletApp> createState() => _WalletAppState();
}

class _WalletAppState extends State<WalletApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final WalletRepository _walletRepository;
  late final AuthRepository _authRepository;
  late final ThemeCubit _themeCubit;
  late final PrivacyCubit _privacyCubit;
  late final BalanceCubit _balanceCubit;
  late final MovementsBloc _movementsBloc;
  late final AuthBloc _authBloc;
  late final AppRouter _appRouter;
  late final StreamSubscription<AuthState> _authSubscription;
  String? _walletUid;

  @override
  void initState() {
    super.initState();
    _walletRepository =
        widget.repository ??
        (widget.firebaseStatus.isReady
            ? FirestoreWalletRepository()
            : InMemoryWalletRepository());
    _authRepository =
        widget.authRepository ??
        (widget.firebaseStatus.isReady
            ? FirebaseAuthRepository()
            : InMemoryAuthRepository());
    _themeCubit = ThemeCubit(initialMode: widget.initialThemeMode);
    _privacyCubit = PrivacyCubit();
    _balanceCubit = BalanceCubit(_walletRepository);
    _movementsBloc = MovementsBloc(repository: _walletRepository);
    _authBloc = AuthBloc(repository: _authRepository);
    _authSubscription = _authBloc.stream.listen(_syncWalletSession);
    _authBloc.add(const AuthStarted());
    _appRouter = AppRouter(
      authBloc: _authBloc,
      firebaseStatus: widget.firebaseStatus,
      initialLocation: widget.initialLocation,
    );
  }

  void _syncWalletSession(AuthState state) {
    final String? uid = switch (state) {
      AuthAuthenticated(:final user) => user.uid,
      AuthUnauthenticated() => null,
      _ => _walletUid,
    };
    if (uid == _walletUid) return;
    _walletUid = uid;
    _balanceCubit.resetForSession();
    _movementsBloc.add(MovementsSessionChanged(uid));
  }

  static String? _message(AuthState state) => switch (state) {
    AuthAuthenticated(:final message) => message,
    AuthUnauthenticated(:final message) => message,
    _ => null,
  };

  void _showAuthMessage(AuthState state) {
    final message = _message(state);
    if (message == null || message.isEmpty) return;

    // La redirección se completa antes de mostrar el aviso en la nueva ruta.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final messenger = _messengerKey.currentState;
      if (messenger == null) return;
      messenger.hideCurrentSnackBar();
      final interrupted =
          state is AuthUnauthenticated && state.sessionEndedUnexpectedly;
      messenger.showSnackBar(
        SnackBar(
          content: Text(message),
          action: interrupted
              ? SnackBarAction(
                  label: 'Volver a iniciar sesión',
                  onPressed: () {
                    messenger.hideCurrentSnackBar();
                    _appRouter.router.goNamed('login');
                  },
                )
              : null,
        ),
      );
    });
  }

  @override
  void dispose() {
    _appRouter.dispose();
    unawaited(_authSubscription.cancel());
    unawaited(_authBloc.close());
    unawaited(_movementsBloc.close());
    unawaited(_balanceCubit.close());
    unawaited(_privacyCubit.close());
    unawaited(_themeCubit.close());
    if (widget.repository == null &&
        _walletRepository is InMemoryWalletRepository) {
      unawaited(_walletRepository.dispose());
    }
    if (widget.authRepository == null &&
        _authRepository is InMemoryAuthRepository) {
      unawaited(_authRepository.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<WalletRepository>.value(value: _walletRepository),
      RepositoryProvider<AuthRepository>.value(value: _authRepository),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>.value(value: _themeCubit),
        BlocProvider<PrivacyCubit>.value(value: _privacyCubit),
        BlocProvider<BalanceCubit>.value(value: _balanceCubit),
        BlocProvider<MovementsBloc>.value(value: _movementsBloc),
        BlocProvider<AuthBloc>.value(value: _authBloc),
      ],
      child: BlocBuilder<ThemeCubit, ThemeState>(
        builder: (context, themeState) => MaterialApp.router(
          title: 'Wallet UNSAAC',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: _messengerKey,
          theme: AppTheme.light(seedColor: themeState.seedColor),
          darkTheme: AppTheme.dark(seedColor: themeState.seedColor),
          themeMode: themeState.mode,
          routerConfig: _appRouter.router,
          builder: (context, child) => BlocListener<AuthBloc, AuthState>(
            listenWhen: (previous, current) {
              final message = _message(current);
              return message != null &&
                  message.isNotEmpty &&
                  message != _message(previous);
            },
            listener: (context, state) => _showAuthMessage(state),
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    ),
  );
}
