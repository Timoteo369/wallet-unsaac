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

import 'fake_weather_repository.dart';

import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_exception.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_repository.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange_bloc.dart';
import 'package:wallet_unsaac/features/exchange/presentation/widgets/exchange_card.dart';

class _Rates implements ExchangeRepository {
  int calls = 0;
  bool offline = false;
  @override
  Future<ExchangeRate> fetchUsdPen() async {
    calls++;
    if (offline) throw const ExchangeException(ExchangeFailureReason.network);
    return ExchangeRate(
      base: 'USD',
      quote: 'PEN',
      rate: 3.4892,
      date: DateTime(2026, 12, 24),
    );
  }
}

void main() {
  test('Bloc emite carga, fallo, carga y tasa', () async {
    final repo = _Rates()..offline = true;
    final bloc = ExchangeBloc(repo);
    addTearDown(bloc.close);
    expect(bloc.state, isA<ExchangeInitial>());
    final first = expectLater(
      bloc.stream,
      emitsInOrder([isA<ExchangeLoading>(), isA<ExchangeFailure>()]),
    );
    bloc.add(const ExchangeRequested());
    await first;
    repo.offline = false;
    final second = expectLater(
      bloc.stream,
      emitsInOrder([isA<ExchangeLoading>(), isA<ExchangeReady>()]),
    );
    bloc.add(const ExchangeRequested());
    await second;
  });
  Future<void> scroll(WidgetTester tester, bool bottom) async {
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(bottom ? position.maxScrollExtent : 0);
    // El encabezado diferido ajusta la extensión al medir las tarjetas.
    await tester.pump();
    if (bottom) position.jumpTo(position.maxScrollExtent);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(
      find.byType(ExchangeCard, skipOffstage: false),
      bottom ? findsOneWidget : findsNothing,
    );
  }

  Future<MovementsBloc> start(
    WidgetTester tester,
    FakeWeatherRepository repo,
    _Rates rates,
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
            exchangeRepository: rates,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await scroll(tester, true);

    return bloc;
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'El fallo del clima no afecta a USD/PEN y el ingreso conserva la tasa',
    (tester) async {
      final rates = _Rates();
      final bloc = await start(
        tester,
        FakeWeatherRepository()..offline = true,
        rates,
      );
      await tap(tester, 'Consultar clima');
      await tap(tester, 'Consultar tipo de cambio');
      expect(find.textContaining('Sin conexión'), findsOneWidget);
      expect(find.text('1 USD = 3.4892 PEN'), findsOneWidget);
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

      expect(find.textContaining('2026-12-24'), findsOneWidget);
      expect(rates.calls, 1);
    },
  );
  testWidgets('Fallo de Frankfurter conserva clima y permite reintento', (
    tester,
  ) async {
    final rates = _Rates()..offline = true;
    final weather = FakeWeatherRepository();
    await start(tester, weather, rates);
    await tap(tester, 'Consultar tipo de cambio');
    await tap(tester, 'Consultar clima');
    await scroll(tester, false);
    await scroll(tester, true);
    expect(find.textContaining('Sin conexión con Frankfurter'), findsOneWidget);
    rates.offline = false;
    await tap(tester, 'Reintentar');
    expect(find.text('1 USD = 3.4892 PEN'), findsOneWidget);
    expect(rates.calls, 2);
    expect(weather.calls, 1);
  });
}
