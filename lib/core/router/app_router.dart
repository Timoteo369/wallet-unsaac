import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/router/go_router_refresh_stream.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/register_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/session_splash_page.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/movement_detail_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/profile_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/route_error_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/settings_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/settings_section_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_shell.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/trash_page.dart';

/// Define las rutas y el control de acceso de Wallet UNSAAC.
class AppRouter {
  AppRouter({
    required AuthBloc authBloc,
    required this._firebaseStatus,
    String initialLocation = '/splash',
  }) : _authBloc = authBloc {
    _remember(authBloc.state);
    _refresh = GoRouterRefreshStream(authBloc.stream, onState: _remember);
    router = GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation: initialLocation,
      refreshListenable: _refresh,
      redirect: _redirect,
      errorBuilder: (context, state) => const RouteErrorPage(),
      routes: [
        GoRoute(
          path: '/splash',
          name: 'splash',
          builder: (context, state) => const SessionSplashPage(),
        ),
        GoRoute(
          path: '/login',
          name: 'login',
          builder: (context, state) =>
              LoginPage(onRegister: () => context.pushNamed('register')),
        ),
        GoRoute(
          path: '/register',
          name: 'register',
          builder: (context, state) => RegisterPage(
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.goNamed('login');
              }
            },
          ),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              WalletShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  name: 'home',
                  builder: (context, state) => BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, authState) => WalletHomePage(
                      firebaseStatus: _firebaseStatus,
                      user: authState is AuthAuthenticated
                          ? authState.user
                          : _lastUser,
                    ),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/dashboard',
                  name: 'dashboard',
                  builder: (context, state) => const DashboardPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  name: 'profile',
                  builder: (context, state) => BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, authState) => ProfilePage(
                      user: authState is AuthAuthenticated
                          ? authState.user
                          : _lastUser,
                    ),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/settings',
                  name: 'settings',
                  builder: (context, state) => const SettingsPage(),
                  routes: [
                    GoRoute(
                      path: ':section',
                      name: 'settings-section',
                      builder: (context, state) => SettingsSectionPage(
                        sectionId: state.pathParameters['section'] ?? '',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/movement/:id',
          name: 'movement-detail',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) =>
              MovementDetailPage(movementId: state.pathParameters['id'] ?? ''),
        ),
        GoRoute(
          path: '/trash',
          name: 'trash',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) => const TrashPage(),
        ),
      ],
    );
  }

  final AuthBloc _authBloc;
  final FirebaseStatus _firebaseStatus;
  final GlobalKey<NavigatorState> _rootNavigatorKey =
      GlobalKey<NavigatorState>();
  late final GoRouterRefreshStream _refresh;
  late final GoRouter router;

  AuthUser? _lastUser;
  bool _sessionResolved = false;
  String? _pendingInitialLocation;
  String? _returnAfterLogin;
  bool _leftProtectedRouteBySessionLoss = false;

  void _remember(AuthState state) {
    if (state is AuthAuthenticated) {
      _lastUser = state.user;
      _sessionResolved = true;
    } else if (state is AuthUnauthenticated) {
      _leftProtectedRouteBySessionLoss = _lastUser != null;
      if (_leftProtectedRouteBySessionLoss) _returnAfterLogin = null;
      _lastUser = null;
      _sessionResolved = true;
    }
  }

  static bool _knownPath(String path) =>
      path == '/splash' ||
      path == '/login' ||
      path == '/register' ||
      path == '/home' ||
      path == '/dashboard' ||
      path == '/profile' ||
      path == '/settings' ||
      path == '/trash' ||
      RegExp(r'^/settings/[^/]+$').hasMatch(path) ||
      RegExp(r'^/movement/[^/]+$').hasMatch(path);

  static bool _protectedPath(String path) =>
      path == '/home' ||
      path == '/dashboard' ||
      path == '/profile' ||
      path == '/settings' ||
      path == '/trash' ||
      RegExp(r'^/settings/[^/]+$').hasMatch(path) ||
      RegExp(r'^/movement/[^/]+$').hasMatch(path);

  String? _redirect(BuildContext context, GoRouterState route) {
    final path = route.uri.path;
    if (!_knownPath(path)) return null;

    final session = _authBloc.state;
    if (session is AuthInitial ||
        (session is AuthLoading && !_sessionResolved)) {
      if (path != '/splash') {
        _pendingInitialLocation ??= route.uri.toString();
      }
      return path == '/splash' ? null : '/splash';
    }

    // Mantiene el formulario o la vista actual durante una operación.
    if (session is AuthLoading) return null;

    if (session is AuthUnauthenticated) {
      if (path == '/splash') {
        final pending = _pendingInitialLocation;
        _pendingInitialLocation = null;
        if (pending != null) {
          final requestedPath = Uri.parse(pending).path;
          if (requestedPath == '/register') return pending;
          if (_protectedPath(requestedPath)) _returnAfterLogin = pending;
        }
        return '/login';
      }
      if (path == '/login' || path == '/register') return null;
      if (!_leftProtectedRouteBySessionLoss) {
        _returnAfterLogin = route.uri.toString();
      }
      _leftProtectedRouteBySessionLoss = false;
      return '/login';
    }

    if (session is AuthAuthenticated) {
      if (path == '/splash') {
        final pending = _pendingInitialLocation;
        _pendingInitialLocation = null;
        if (pending != null && _protectedPath(Uri.parse(pending).path)) {
          return pending;
        }
        return '/home';
      }
      if (path == '/login' || path == '/register') {
        final destination = _returnAfterLogin;
        _returnAfterLogin = null;
        return destination ?? '/home';
      }
    }
    return null;
  }

  void dispose() {
    router.dispose();
    _refresh.dispose();
  }
}
