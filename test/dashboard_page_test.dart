import 'dart:async';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/auth_user.dart';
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
      await t.drag(find.byType(BarChart), const Offset(-450, 0));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );
}
