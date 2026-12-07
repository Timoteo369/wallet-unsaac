import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';

/// Notifica al router cada cambio de sesión emitido por AuthBloc.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(
    Stream<AuthState> stream, {
    required void Function(AuthState state) onState,
  }) {
    _subscription = stream.listen((state) {
      onState(state);
      notifyListeners();
    });
  }

  late final StreamSubscription<AuthState> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
