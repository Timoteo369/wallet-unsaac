import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/features/weather/data/preferences_weather_cache.dart';
import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';
import 'fake_weather_repository.dart';

class _PendingWeather extends FakeWeatherRepository {
  final gate = Completer<void>();
  @override
  Future<Weather> fetchCurrentWeather() async {
    final result = super.fetchCurrentWeather();
    await gate.future;
    return result;
  }
}

void main() {
  setUp(() => SharedPreferencesAsync().remove(PreferencesWeatherCache.key));
  final card = find.byType(WeatherCard);
  Future<void> scroll(WidgetTester tester, bool bottom) async {
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(bottom ? position.maxScrollExtent : 0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(
      find.byType(WeatherCard, skipOffstage: false),
      bottom ? findsOneWidget : findsNothing,
    );
  }

  Future<MovementsBloc> start(
    WidgetTester tester,
    FakeWeatherRepository repo,
  ) async {
    tester.view.physicalSize = const Size(800, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final wallet = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [],
    );
    final bloc = MovementsBloc(repository: wallet)
      ..add(const MovementsStarted());
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ThemeCubit()),
          BlocProvider(create: (_) => PrivacyCubit()),
          BlocProvider<MovementsBloc>(create: (_) => bloc),
        ],
        child: MaterialApp(
          home: WalletHomePage(
            firebaseStatus: const FirebaseStatus.notConfigured(),
            weatherRepository: repo,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await scroll(tester, true);
    await tester.ensureVisible(find.text('Consultar clima'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consultar clima'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    return bloc;
  }

  for (final offline in [true, false]) {
    testWidgets(
      'Desmontar y volver a montar conserva ${offline ? "error" : "datos"}',
      (tester) async {
        final repo = FakeWeatherRepository()..offline = offline;
        await start(tester, repo);
        final expected = find.textContaining(
          offline ? 'Sin conexión' : '17.0 °C',
        );
        expect(expected, findsOneWidget);
        await scroll(tester, false);
        await scroll(tester, true);
        expect(expected, findsOneWidget);
        expect(
          find.text(offline ? 'Reintentar' : 'Actualizar'),
          findsOneWidget,
        );
        expect(repo.calls, 1);
      },
    );
  }

  testWidgets('Ingreso de 50 conserva el fallo del clima', (tester) async {
    final repo = FakeWeatherRepository()..offline = true;
    final bloc = await start(tester, repo);
    await scroll(tester, false);
    bloc.add(
      MovementAdded(
        Movement(
          id: 'income',
          title: 'Ingreso',
          category: 'Trabajo',
          amount: 50,
          type: MovementType.income,
          date: DateTime.now(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect((bloc.state as MovementsReady).summary.balance, 50);
    await scroll(tester, true);
    expect(find.textContaining('Sin conexión'), findsOneWidget);
    expect(repo.calls, 1);
  });

  testWidgets('El dato desactualizado sobrevive al ingreso y desplazamiento', (
    tester,
  ) async {
    final repo = FakeWeatherRepository();
    final bloc = await start(tester, repo);
    repo.offline = true;
    await tester.ensureVisible(find.text('Actualizar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Actualizar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Desactualizado'), findsOneWidget);
    await scroll(tester, false);
    bloc.add(
      MovementAdded(
        Movement(
          id: 'income',
          title: 'Ingreso',
          category: 'Trabajo',
          amount: 50,
          type: MovementType.income,
          date: DateTime.now(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect((bloc.state as MovementsReady).summary.balance, 50);
    await scroll(tester, true);
    expect(find.textContaining('Desactualizado'), findsOneWidget);
    expect(find.textContaining('17.0 °C'), findsOneWidget);
    expect(repo.calls, 2);
  });

  testWidgets('Consulta pendiente sobrevive al desplazamiento sin duplicarse', (
    tester,
  ) async {
    final repo = _PendingWeather();
    await start(tester, repo);
    expect(
      find.descendant(of: card, matching: find.byType(LinearProgressIndicator)),
      findsOneWidget,
    );
    await scroll(tester, false);
    await scroll(tester, true);
    expect(find.text('Consultar clima'), findsNothing);
    repo.gate.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('17.0 °C'), findsOneWidget);
    expect(repo.calls, 1);
  });
}
