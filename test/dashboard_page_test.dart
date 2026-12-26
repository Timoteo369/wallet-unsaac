import 'package:flutter/services.dart' show SystemChannels;
import 'dart:async';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/widgets/dashboard_charts.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_cubit.dart';
import 'helpers/fake_auth_repository.dart';

const user = AuthUser(
  uid: 'dashboard',
  email: 'panel@example.com',
  displayName: 'Panel de prueba',
);
final sample = [
  Movement(
    id: 'a',
    title: 'Sueldo',
    category: 'Trabajo',
    amount: 100,
    type: MovementType.income,
    date: DateTime(2026, 1, 14),
  ),
  Movement(
    id: 'b',
    title: 'Taxi',
    category: 'Transporte',
    amount: 30,
    type: MovementType.expense,
    date: DateTime(2026, 2, 20, 23, 59),
  ),
];

class _ObservedRepository extends InMemoryWalletRepository {
  _ObservedRepository() : super(movements: sample, latency: Duration.zero);
  int subscriptions = 0;
  @override
  Stream<WalletSummary> watchSummary() {
    subscriptions++;
    return super.watchSummary();
  }
}

class _RetryRepository extends InMemoryWalletRepository {
  _RetryRepository() : super(movements: sample, latency: Duration.zero);
  final gate = Completer<void>();
  int attempts = 0;
  @override
  Future<WalletSummary> loadSummary() async {
    attempts++;
    if (attempts == 1) {
      await gate.future;
      throw Exception('fallo simulado de lectura');
    }
    return super.loadSummary();
  }
}

Future<void> panel(WidgetTester tester, InMemoryWalletRepository repo) async {
  addTearDown(repo.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => PrivacyCubit()),
        BlocProvider(
          create: (_) =>
              MovementsBloc(repository: repo)..add(const MovementsStarted()),
        ),
      ],
      child: MaterialApp(theme: ThemeData.dark(), home: const DashboardPage()),
    ),
  );
  await tester.pump();
}

Future<void> route(
  WidgetTester tester,
  String path, {
  bool signedIn = true,
}) async {
  await tester.pumpWidget(
    WalletApp(
      firebaseStatus: const FirebaseStatus.notConfigured(),
      repository: InMemoryWalletRepository(
        latency: Duration.zero,
        movements: sample,
      ),
      authRepository: FakeAuthRepository(user: signedIn ? user : null),
      initialLocation: path,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester t, String name) async {
  await t.tap(find.byKey(Key(name)));
  await t.pumpAndSettle();
}

void main() {
  List<double> balances(WidgetTester t) => t
      .widget<LineChart>(find.byType(LineChart))
      .data
      .lineBarsData
      .single
      .spots
      .map((s) => s.y)
      .toList();

  testWidgets(
    'El panel representa los cierres conocidos y permite consultar una fecha',
    (t) async {
      await route(t, '/dashboard');
      expect(find.text('Saldo acumulado por día'), findsOneWidget);
      expect(balances(t), [100, 70]);
      await t.ensureVisible(find.byType(LineChart));
      await t.pumpAndSettle();
      final chart = t.widget<LineChart>(find.byType(LineChart));
      final bar = chart.data.lineBarsData.single;
      final tip = chart.data.lineTouchData.touchTooltipData.getTooltipItems([
        LineBarSpot(bar, 0, bar.spots.last),
      ]).single!;
      expect(tip.text, contains('20/02/2026'));
      expect(tip.text, contains('S/ 70.00'));
    },
  );
  testWidgets(
    'Filtrar egresos genera un punto negativo, ingresos vuelve a positivo',
    (t) async {
      await route(t, '/dashboard');
      await tap(t, 'dashboard_filter_expense');
      final chart = t.widget<LineChart>(find.byType(LineChart));
      expect(balances(t), [-30]);
      expect(chart.data.minY, lessThanOrEqualTo(-30));
      expect(chart.data.maxY, greaterThanOrEqualTo(0));
      expect(chart.data.minX, lessThan(0));
      expect(chart.data.maxX, greaterThan(0));
      await tap(t, 'dashboard_filter_income');
      expect(balances(t), [100]);
    },
  );
  testWidgets(
    'El rango del panel reinicia la serie y quitarlo recupera el historial',
    (t) async {
      await route(t, '/dashboard');
      await tap(t, 'dashboard_range');
      Navigator.of(t.element(find.byType(DateRangePickerDialog))).pop(
        DateTimeRange(start: DateTime(2026, 2, 1), end: DateTime(2026, 2, 20)),
      );
      await t.pumpAndSettle();
      expect(balances(t), [-30]);
      expect(find.text('20/02/2026'), findsWidgets);
      await tap(t, 'dashboard_clear_range');
      expect(balances(t), [100, 70]);
    },
  );
  testWidgets(
    'La línea se actualiza al editar, eliminar y restaurar sin otra suscripción',
    (t) async {
      final repo = _ObservedRepository();
      await t.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          repository: repo,
          authRepository: FakeAuthRepository(user: user),
          initialLocation: '/dashboard',
        ),
      );
      await t.pumpAndSettle();
      expect(balances(t), [100, 70]);
      await repo.updateMovement(sample.first.copyWith(amount: 10));
      await t.pumpAndSettle();
      expect(balances(t), [10, -20]);
      await repo.softDelete(sample.last.id);
      await t.pumpAndSettle();
      expect(balances(t), [10]);
      await repo.restoreMovement(sample.last.id);
      await t.pumpAndSettle();
      expect(balances(t), [10, -20]);
      expect(repo.subscriptions, 1);
    },
  );
  testWidgets('Serie vacía y cierre de cero se distinguen', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: DailyBalanceChart(days: [])),
      ),
    );
    expect(find.byType(LineChart), findsNothing);
    expect(find.textContaining('Sin datos'), findsOneWidget);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DailyBalanceChart(days: [DailyBalance(DateTime(2026), 0)]),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(balances(t), [0]);
    final chart = t.widget<LineChart>(find.byType(LineChart));
    expect(chart.data.maxY, greaterThan(chart.data.minY));
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'Editar, enviar a papelera y restaurar usan la misma suscripción',
    (t) async {
      final repo = _ObservedRepository();
      await t.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          repository: repo,
          authRepository: FakeAuthRepository(user: user),
          initialLocation: '/dashboard',
        ),
      );
      await t.pumpAndSettle();
      expect(repo.subscriptions, 1);
      await tap(t, 'dashboard_filter_expense');
      await tap(t, 'shell_home');
      await repo.updateMovement(sample.last.copyWith(amount: 45));
      await t.pumpAndSettle();
      await tap(t, 'shell_dashboard');
      expect(find.text('-S/ 45.00'), findsOneWidget);
      await repo.softDelete(sample.last.id);
      await t.pumpAndSettle();
      expect(find.text('0 movimientos'), findsOneWidget);
      expect(find.byType(BarChart), findsNothing);
      expect(find.byType(LineChart), findsNothing);
      await repo.restoreMovement(sample.last.id);
      await t.pumpAndSettle();
      expect(find.text('-S/ 45.00'), findsOneWidget);
      expect(repo.subscriptions, 1);
    },
  );

  testWidgets(
    'El 8 % se etiqueta y una categoría menor sigue visible en la leyenda',
    (t) async {
      final items = [
        for (final n in [85, 8, 7])
          sample.last.copyWith(
            title: 'Pago $n',
            category: 'Grupo $n',
            amount: n.toDouble(),
          ),
      ];
      await panel(
        t,
        InMemoryWalletRepository(latency: Duration.zero, movements: items),
      );
      await t.pumpAndSettle();
      final pie = t.widget<PieChart>(find.byType(PieChart));
      expect(pie.data.sections.map((item) => item.showTitle), [
        true,
        true,
        false,
      ]);
      expect(find.text('Grupo 7'), findsOneWidget);
      expect(find.text('S/ 7.00'), findsOneWidget);
    },
  );

  testWidgets('Muestra totales del período, sectores y pares de barras', (
    t,
  ) async {
    await route(t, '/dashboard');
    expect(find.text('S/ 70.00'), findsOneWidget);
    expect(find.text('2 movimientos'), findsOneWidget);
    expect(find.text('S/ 100.00'), findsWidgets);
    expect(find.text('S/ 30.00'), findsWidgets);
    final pie = t.widget<PieChart>(find.byType(PieChart));
    expect(pie.data.sections.map((s) => s.value), [100, 30]);
    expect(pie.data.sections.first.title, '77%');
    final bars = t.widget<BarChart>(find.byType(BarChart));
    expect(bars.data.minY, 0);
    expect(bars.data.maxY, 125);
    expect(bars.data.barGroups.map((g) => g.barRods.length), [2, 2]);
  });
  testWidgets('Los tres filtros actualizan indicadores y gráficas', (t) async {
    await route(t, '/dashboard');
    await tap(t, 'dashboard_filter_income');
    expect(find.text('S/ 0.00'), findsOneWidget);
    expect(find.text('1 movimiento'), findsOneWidget);
    expect(
      t.widget<PieChart>(find.byType(PieChart)).data.sections.single.title,
      '100%',
    );
    await tap(t, 'dashboard_filter_expense');
    expect(find.text('-S/ 30.00'), findsOneWidget);
    expect(
      t
          .widget<BarChart>(find.byType(BarChart))
          .data
          .barGroups
          .single
          .barRods
          .first
          .toY,
      0,
    );
    await tap(t, 'dashboard_filter_all');
    expect(find.text('2 movimientos'), findsOneWidget);
  });
  testWidgets(
    'Seleccionar y quitar fechas conserva el tipo y permite un período vacío',
    (t) async {
      await route(t, '/dashboard');
      await tap(t, 'dashboard_filter_expense');
      await tap(t, 'dashboard_range');
      final dialog = t.element(find.byType(DateRangePickerDialog));
      Navigator.of(dialog).pop(
        DateTimeRange(start: DateTime(2026, 1, 1), end: DateTime(2026, 1, 31)),
      );
      await t.pumpAndSettle();
      expect(find.textContaining('31/01/2026'), findsOneWidget);
      expect(find.textContaining('No hay movimientos'), findsOneWidget);
      await tap(t, 'dashboard_clear_range');
      expect(find.text('-S/ 30.00'), findsOneWidget);
    },
  );
  testWidgets('Carga, error y recuperación usan el bloc disponible', (t) async {
    final repo = _RetryRepository();
    await panel(t, repo);
    await t.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    repo.gate.complete();
    await t.pumpAndSettle();
    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.byType(PieChart), findsNothing);
    await t.tap(find.text('Reintentar'));
    await t.pumpAndSettle();
    expect(find.text('2 movimientos'), findsOneWidget);
    expect(repo.attempts, 2);
  });
  testWidgets('Sin movimientos presenta tres ceros, contador y explicación', (
    t,
  ) async {
    await panel(
      t,
      InMemoryWalletRepository(latency: Duration.zero, movements: []),
    );
    await t.pumpAndSettle();
    expect(find.text('S/ 0.00'), findsNWidgets(3));
    expect(find.text('0 movimientos'), findsOneWidget);
    expect(find.textContaining('No hay movimientos'), findsOneWidget);
    expect(find.byType(PieChart), findsNothing);
    expect(find.byType(BarChart), findsNothing);
    expect(find.byType(LineChart), findsNothing);
  });
  testWidgets('Ruta directa protegida exige sesión', (t) async {
    await route(t, '/dashboard', signedIn: false);
    expect(find.text('Inicia sesión'), findsOneWidget);
    expect(find.byType(DashboardPage), findsNothing);
  });
  testWidgets('Las cuatro ramas mantienen orden y selección local del panel', (
    t,
  ) async {
    await route(t, '/home');
    expect(
      t.widget<NavigationBar>(find.byType(NavigationBar)).destinations,
      hasLength(4),
    );
    await tap(t, 'shell_dashboard');
    await tap(t, 'dashboard_filter_expense');
    for (final (key, index) in [
      ('shell_profile', 2),
      ('shell_settings', 3),
      ('shell_home', 0),
      ('shell_dashboard', 1),
    ]) {
      await tap(t, key);
      expect(
        t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        index,
      );
    }
    expect(find.text('-S/ 30.00'), findsOneWidget);
  });
  testWidgets(
    'La búsqueda no altera el panel y el alta se refleja en ambas series',
    (t) async {
      await route(t, '/dashboard');
      final bloc = t.element(find.byType(DashboardPage)).read<MovementsBloc>();
      final pie = t.widget<PieChart>(find.byType(PieChart));
      bloc
        ..add(const MovementsSearchChanged('ningún título'))
        ..add(const MovementsFilterChanged(MovementFilter.expense));
      await t.pumpAndSettle();
      expect((bloc.state as MovementsReady).visibleMovements, isEmpty);
      expect(t.widget<PieChart>(find.byType(PieChart)), same(pie));
      expect(find.text('2 movimientos'), findsOneWidget);
      bloc.add(
        MovementAdded(
          Movement(
            id: 'c',
            title: 'Beca',
            category: 'Beca',
            amount: 10,
            type: MovementType.income,
            date: DateTime(2026, 3),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('3 movimientos'), findsOneWidget);
      expect(find.text('S/ 80.00'), findsOneWidget);
      expect(
        t.widget<BarChart>(find.byType(BarChart)).data.barGroups,
        hasLength(3),
      );
      expect(
        t.widget<PieChart>(find.byType(PieChart)).data.sections,
        hasLength(3),
      );
    },
  );
  testWidgets('Privacidad oculta importes y gráficas', (t) async {
    await route(t, '/dashboard');
    await t.tap(find.byTooltip('Ocultar importes'));
    await t.pumpAndSettle();
    expect(find.text('S/ 70.00'), findsNothing);
    expect(find.byType(PieChart), findsNothing);
    expect(find.byType(BarChart), findsNothing);
    expect(find.byType(LineChart), findsNothing);
    await t.tap(find.byTooltip('Mostrar importes'));
    await t.pumpAndSettle();
    expect(find.text('S/ 70.00'), findsOneWidget);
  });
  testWidgets(
    'Pantalla compacta, tema oscuro, categorías largas y muchos meses',
    (t) async {
      t.view.physicalSize = const Size(360, 740);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final items = [
        for (var i = 0; i < 25; i++)
          Movement(
            id: '$i',
            title: 'Prueba',
            category: 'Categoría $i con nombre extenso en la billetera',
            amount: 10000 + i.toDouble(),
            type: MovementType.expense,
            date: DateTime(2024, i + 1),
          ),
      ];
      await panel(
        t,
        InMemoryWalletRepository(latency: Duration.zero, movements: items),
      );
      await t.pumpAndSettle();
      expect(
        t.widget<PieChart>(find.byType(PieChart)).data.sections,
        hasLength(6),
      );
      expect(
        t.widget<BarChart>(find.byType(BarChart)).data.barGroups,
        hasLength(25),
      );
      await t.ensureVisible(find.byType(BarChart));
      await t.pumpAndSettle();
      await t.dragFrom(
        t
            .getRect(
              find.byKey(const PageStorageKey('dashboard_monthly_scroll')),
            )
            .center,
        const Offset(-450, 0),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'Desplazar y alternar filtros conserva el detalle de categorías sin colisión de estado',
    (t) async {
      final items = [
        sample.first,
        for (var i = 0; i < 8; i++)
          sample.last.copyWith(category: 'Grupo $i', amount: 1.0 + i),
      ];
      await panel(
        t,
        InMemoryWalletRepository(latency: Duration.zero, movements: items),
      );
      await t.pumpAndSettle();
      final outer = find.byKey(const PageStorageKey('dashboard_scroll'));
      await t.drag(outer, const Offset(0, -450));
      await t.pumpAndSettle();
      await t.drag(outer, const Offset(0, 650));
      await t.pumpAndSettle();
      await tap(t, 'dashboard_filter_income');
      expect(find.byType(ExpansionTile), findsNothing);
      await tap(t, 'dashboard_filter_all');
      expect(find.byType(ExpansionTile), findsOneWidget);
      await t.ensureVisible(find.text('Detalle de otras categorías'));
      await t.pumpAndSettle();
      await t.tap(find.text('Detalle de otras categorías'));
      await t.pumpAndSettle();
      await t.drag(outer, const Offset(0, 1200));
      await t.pumpAndSettle();
      await tap(t, 'dashboard_filter_income');
      await tap(t, 'dashboard_filter_all');
      expect(find.text('Grupo 0'), findsOneWidget);
    },
  );

  for (final (name, values) in <(String, List<double>)>[
    ('único', [1083.90]),
    ('tres cierres', [883.90, 983.90, 1083.90]),
    ('cero', [0, 0, 0]),
    ('negativo', [-0.01, -0.02, -0.05]),
    ('mixto', [-350, 0, 1083.90]),
    ('largo', [for (var i = 0; i < 45; i++) i * 100.0 - 125]),
  ]) {
    testWidgets('Ejes de saldo en Pixel compacto: $name', (t) async {
      t.view.physicalSize = const Size(360, 740);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final days = [
        for (final (i, value) in values.indexed)
          DailyBalance(DateTime(2026, 1, i + 1), value),
      ];
      await t.pumpWidget(
        MaterialApp(
          theme: name == 'negativo' ? ThemeData.dark() : ThemeData.light(),
          home: Scaffold(body: DailyBalanceChart(days: days)),
        ),
      );
      await t.pumpAndSettle();
      final line = find.byType(LineChart);
      final data = t.widget<LineChart>(line).data;
      final step = data.gridData.horizontalInterval!;
      expect(data.maxY, greaterThan(0));
      expect(data.minY, lessThan(0));
      for (final amount in values) {
        expect(data.maxY - amount, greaterThanOrEqualTo(step * 0.49));
        expect(amount - data.minY, greaterThanOrEqualTo(step * 0.49));
      }
      if (name == 'único' || name == 'tres cierres') {
        expect(step, 250);
        expect(find.text('270.98'), findsNothing);
      }
      final scroll = find.descendant(
        of: find.byKey(const PageStorageKey('dashboard_daily_scroll')),
        matching: find.byType(Scrollable),
      );
      final position = t.state<ScrollableState>(scroll).position;
      expect(
        position.maxScrollExtent,
        name == 'largo' ? greaterThan(0) : equals(0),
      );
      final area = t.getRect(scroll);
      void checkLabel(String date) {
        final label = t.getRect(find.text(date).last);
        expect(label.left, greaterThanOrEqualTo(area.left - 0.01));
        expect(label.right, lessThanOrEqualTo(area.right + 0.01));
        expect(label.bottom, lessThanOrEqualTo(area.bottom + 0.01));
      }

      if (name == 'tres cierres') {
        final top = t.getRect(find.text('1.3k'));
        expect(top.top, greaterThanOrEqualTo(area.top));
        expect(top.right, lessThanOrEqualTo(area.right));
        expect(top.left, greaterThanOrEqualTo(area.left));
      }
      checkLabel('01/01/2026');
      position.jumpTo(position.maxScrollExtent);
      await t.pumpAndSettle();
      checkLabel(
        name == 'largo'
            ? '14/02/2026'
            : values.length == 1
            ? '01/01/2026'
            : '03/01/2026',
      );
      final tooltip = data.lineTouchData.touchTooltipData;
      expect(tooltip.fitInsideHorizontally, isTrue);
      expect(tooltip.fitInsideVertically, isTrue);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('La comparación respeta fechas, privacidad y tipo', (t) async {
    await route(t, '/dashboard');
    await tap(t, 'dashboard_range');
    Navigator.of(
      t.element(find.byType(DateRangePickerDialog)),
    ).pop(DateTimeRange(start: DateTime(2026, 2), end: DateTime(2026, 2, 28)));
    await t.pumpAndSettle();
    expect(find.text('Sin base de comparación'), findsOneWidget);
    await t.tap(find.byTooltip('Ocultar importes'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('expense_change')), findsNothing);
    await t.tap(find.byTooltip('Mostrar importes'));
    await t.pumpAndSettle();
    await tap(t, 'dashboard_filter_income');
    expect(find.byKey(const Key('expense_change')), findsNothing);
  });
  for (final (value, percent, icon) in [
    (120, '+20.00 %', Icons.arrow_upward),
    (70, '-30.00 %', Icons.arrow_downward),
    (100, '0.00 %', Icons.remove),
  ]) {
    testWidgets('Variación $percent con flecha y base anterior', (t) async {
      final now = DateTime.now();
      await panel(
        t,
        InMemoryWalletRepository(
          latency: Duration.zero,
          movements: [
            sample.last.copyWith(
              date: DateTime(now.year, now.month - 1),
              amount: 100,
            ),
            sample.last.copyWith(
              date: DateTime(now.year, now.month),
              amount: value.toDouble(),
            ),
          ],
        ),
      );
      await t.pumpAndSettle();
      expect(find.text(percent), findsOneWidget);
      expect(find.byIcon(icon), findsWidgets);
    });
  }

  testWidgets('CSV respeta tipo, selección y confirmación', (t) async {
    await route(t, '/dashboard');
    String? copied;
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = call.arguments['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tap(t, 'dashboard_filter_expense');
    await tap(t, 'dashboard_csv');
    await t.tap(find.text('Cancelar'));
    await t.pumpAndSettle();
    expect(copied, isNull);
    await tap(t, 'dashboard_csv');
    await t.tap(find.text('Copiar'));
    await t.pumpAndSettle();
    expect(copied, 'Categoría,Total\r\n"Transporte",30.00\r\n');
    expect(find.text('Resumen CSV copiado'), findsOneWidget);
  });
  testWidgets('Privacidad y vacío impiden copiar', (t) async {
    await route(t, '/dashboard');
    final copy = find.byKey(const Key('dashboard_csv'));
    expect(copy, findsOneWidget);
    await t.tap(find.byTooltip('Ocultar importes'));
    await t.pumpAndSettle();
    expect(copy, findsNothing);
    await t.tap(find.byTooltip('Mostrar importes'));
    await t.pumpAndSettle();
    await tap(t, 'dashboard_range');
    Navigator.of(
      t.element(find.byType(DateRangePickerDialog)),
    ).pop(DateTimeRange(start: DateTime(2024), end: DateTime(2024, 2)));
    await t.pumpAndSettle();
    expect(copy, findsNothing);
  });
}
