import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'fake_weather_repository.dart';

class _Auth extends Mock implements AuthRepository {}

class _Weather extends Mock implements WeatherRepository {}

void main() {
  const user = AuthUser(
    uid: 'fixture',
    email: 'demo@example.org',
    displayName: 'Demo',
  );
  final auth = _Auth();
  final weather = _Weather();
  setUp(() {
    reset(auth);
    reset(weather);
  });
  Future<AuthUser> login() =>
      auth.signIn(email: user.email, password: 'solo-prueba');
  for (final ok in [true, false]) {
    blocTest<AuthBloc, AuthState>(
      'S9 acceso correcto=$ok',
      build: () {
        when(login).thenAnswer((_) async {
          if (!ok) {
            throw const AuthException(
              AuthFailureReason.invalidCredentials,
              'Datos inválidos',
            );
          }
          return user;
        });
        return AuthBloc(repository: auth);
      },
      act: (b) => b.add(
        const AuthLoginRequested(
          email: 'demo@example.org',
          password: 'solo-prueba',
        ),
      ),
      expect: () => [
        const AuthLoading(),
        ok
            ? const AuthAuthenticated(user)
            : const AuthUnauthenticated(message: 'Datos inválidos'),
      ],
      verify: (_) => verify(login).called(1),
    );
  }
  blocTest<AuthBloc, AuthState>(
    'S9 restauración',
    build: () {
      when(auth.authStateChanges).thenAnswer((_) => Stream.value(user));
      return AuthBloc(repository: auth);
    },
    act: (b) => b.add(const AuthStarted()),
    expect: () => [const AuthLoading(), const AuthAuthenticated(user)],
    verify: (_) => verify(auth.authStateChanges).called(1),
  );
  blocTest<AuthBloc, AuthState>(
    'S9 salida',
    build: () {
      when(auth.signOut).thenAnswer((_) async {});
      return AuthBloc(repository: auth);
    },
    seed: () => const AuthAuthenticated(user),
    act: (b) => b.add(const AuthLogoutRequested()),
    expect: () => [const AuthLoading(), const AuthUnauthenticated()],
    verify: (_) => verify(auth.signOut).called(1),
  );
  for (final ok in [true, false]) {
    blocTest<WeatherBloc, WeatherState>(
      'S9 clima éxito=$ok sin caché previa',
      build: () {
        when(weather.fetchCurrentWeather).thenAnswer((_) {
          if (!ok) {
            throw const WeatherException(WeatherFailureReason.timeout);
          }
          return FakeWeatherRepository().fetchCurrentWeather();
        });
        return WeatherBloc(repository: weather);
      },
      act: (b) => b.add(const WeatherRequested()),
      expect: () => [
        isA<WeatherLoading>(),
        ok
            ? isA<WeatherReady>().having(
                (s) => s.weather.temperatureC,
                'grados',
                17,
              )
            : isA<WeatherFailure>().having(
                (s) => s.reason,
                'motivo',
                WeatherFailureReason.timeout,
              ),
      ],
      verify: (_) => verify(weather.fetchCurrentWeather).called(1),
    );
  }
  final summary = WalletSummary(
    movements: [
      Movement(
        id: 'demo',
        title: 'Prueba',
        category: 'Clase',
        type: MovementType.expense,
        amount: 12,
        date: DateTime(2026),
      ),
    ],
  );
  test('S9 filtro sin coincidencia', () {
    expect(
      DashboardCalculator.build(
        summary,
        filter: const DashboardFilter(type: MovementType.income),
      ).isEmpty,
      isTrue,
    );
  });
  test('S9 saldo negativo', () {
    expect(DashboardCalculator.build(summary).balance, -12);
  });
  test('S9 mensajes estables', () {
    expect(WeatherFailureReason.values.map((r) => r.message), [
      'Sin conexión. Revisa tu red e inténtalo de nuevo.',
      'El servicio tardó demasiado. Inténtalo de nuevo.',
      'El servicio rechazó el acceso.',
      'No se encontró el recurso solicitado.',
      'El servicio externo no está disponible en este momento.',
      'La respuesta del servicio tiene un formato inesperado.',
      'Ocurrió un error inesperado al consultar el clima.',
    ]);
  });
  test('S9 conserva mensaje de red', () {
    expect(
      const WeatherException(WeatherFailureReason.network).message,
      WeatherFailureReason.network.message,
    );
  });
}
