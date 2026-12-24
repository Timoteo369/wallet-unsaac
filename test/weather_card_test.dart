import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';
import 'fake_weather_repository.dart';

void main() {
  for (final offline in [false, true]) {
    testWidgets('Consulta y recuperación con offline=$offline', (tester) async {
      final repo = FakeWeatherRepository()..offline = offline;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider(
              create: (_) => WeatherBloc(repository: repo),
              child: const WeatherCard(),
            ),
          ),
        ),
      );
      expect(repo.calls, 0);
      await tester.tap(find.text('Consultar clima'));
      await tester.pumpAndSettle();
      if (offline) {
        expect(find.textContaining('Sin conexión'), findsOneWidget);
        repo.offline = false;
        await tester.tap(find.text('Reintentar'));
        await tester.pumpAndSettle();
      }
      expect(find.textContaining('17.0 °C'), findsOneWidget);
      await tester.tap(find.text('Actualizar'));
      await tester.pumpAndSettle();
      expect(repo.calls, offline ? 3 : 2);
    });
  }
}
