import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_unsaac/features/service_access/data/github_access_repository.dart';
import 'package:wallet_unsaac/features/service_access/domain/access_repository.dart';
import 'package:wallet_unsaac/features/service_access/presentation/access_bloc.dart';
import 'package:wallet_unsaac/features/service_access/presentation/access_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/settings_page.dart';

void main() {
  // Marcador efímero usado exclusivamente con MockClient.
  final marker = Random.secure().nextInt(1 << 30).toString();
  var calls = 0;
  setUp(() => calls = 0);
  GithubAccessRepository repository(
    Future<http.Response> Function() answer, {
    String? token,
  }) {
    final client = MockClient((request) {
      calls++;
      expect(request.url, Uri.https('api.github.com', '/user'));
      expect(request.method, 'GET');
      expect(request.followRedirects, isFalse);
      expect(request.headers['Authorization'] == 'Bearer $marker', isTrue);
      expect(request.headers['Accept'], 'application/vnd.github+json');
      expect(request.headers['User-Agent'], isNotEmpty);
      return answer();
    });
    addTearDown(client.close);
    return GithubAccessRepository(
      client: client,
      token: token ?? marker,
      retryDelay: Duration.zero,
      timeout: const Duration(milliseconds: 100),
    );
  }

  for (final (name, answer, reason, count) in [
    ('401', () async => http.Response(marker, 401), AccessProblem.invalid, 1),
    ('403', () async => http.Response(marker, 403), AccessProblem.forbidden, 1),
    (
      '403 por cuota',
      () async =>
          http.Response('', 403, headers: {'x-ratelimit-remaining': '0'}),
      AccessProblem.limited,
      1,
    ),
    ('429', () async => http.Response('', 429), AccessProblem.limited, 1),
    (
      'redirección',
      () async =>
          http.Response('', 302, headers: {'location': 'https://example.org/'}),
      AccessProblem.unknown,
      1,
    ),
    ('404', () async => http.Response('', 404), AccessProblem.unknown, 1),
    (
      'JSON roto',
      () async => http.Response('{', 200),
      AccessProblem.malformed,
      1,
    ),
    (
      'estructura inválida',
      () async => http.Response('{"id":null}', 200),
      AccessProblem.malformed,
      1,
    ),
    (
      'timeout',
      () => Completer<http.Response>().future,
      AccessProblem.timeout,
      2,
    ),
    (
      'red',
      () async => throw http.ClientException(marker),
      AccessProblem.network,
      2,
    ),
    (
      'servidor',
      () async => http.Response('', 503),
      AccessProblem.unavailable,
      2,
    ),
  ]) {
    test('Acceso $name: motivo y límite de intentos', () async {
      await expectLater(
        repository(answer).verify(),
        throwsA(
          isA<AccessException>().having((e) => e.problem, 'causa', reason),
        ),
      );
      expect(calls, count);
      expect(reason.message, isNot(contains(marker)));
    });
  }
  test('No transmite una clave ausente ni cabeceras multilínea', () async {
    for (final value in ['', '   ', '$marker\r\n']) {
      await expectLater(
        repository(
          () async => fail('petición inesperada'),
          token: value,
        ).verify(),
        throwsA(
          isA<AccessException>().having(
            (e) => e.problem,
            'causa',
            AccessProblem.missing,
          ),
        ),
      );
    }
    expect(calls, 0);
  });
  test('Recupera 503 y valida el usuario autenticado', () async {
    await repository(
      () async =>
          calls == 1 ? http.Response('', 503) : http.Response('{"id":1}', 200),
    ).verify();
    expect(calls, 2);
  });
  test('El bloc ignora solicitudes repetidas mientras carga', () async {
    final gate = Completer<http.Response>();
    final bloc = AccessBloc(repository(() => gate.future));
    addTearDown(bloc.close);
    expect(bloc.state, isA<AccessInitial>());
    final sequence = expectLater(
      bloc.stream,
      emitsInOrder([isA<AccessLoading>(), isA<AccessGranted>()]),
    );
    bloc
      ..add(const VerifyAccess())
      ..add(const VerifyAccess());
    await Future<void>.delayed(Duration.zero);
    gate.complete(http.Response('{"id":5}', 200));
    await sequence;
    expect(calls, 1);
  });
  for (final code in [401, 403]) {
    testWidgets('Tarjeta $code, mensaje seguro y recuperación manual', (
      tester,
    ) async {
      final repo = repository(
        () async => calls == 1
            ? http.Response(marker, code)
            : http.Response('{"id":1,"login":"$marker"}', 200),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider(
              create: (_) => AccessBloc(repo),
              child: const AccessCard(),
            ),
          ),
        ),
      );
      expect(calls, 0);
      await tester.tap(find.text('Verificar acceso'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          code == 401 ? '401 · Credencial inválida' : '403 · Acceso denegado',
        ),
        findsOneWidget,
      );
      expect(find.textContaining(marker), findsNothing);
      expect(calls, 1);
      await tester.tap(find.text('Reintentar acceso'));
      await tester.pumpAndSettle();
      expect(find.text('Acceso verificado'), findsOneWidget);
      expect(find.textContaining(marker), findsNothing);
      expect(calls, 2);
    });
  }
  testWidgets('Ajustes sin credencial conserva diagnóstico al desplazarse', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsPage()));
    final button = find.text('Verificar acceso');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.textContaining('Falta configurar'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.textContaining('Falta configurar'), findsOneWidget);
  }, skip: const String.fromEnvironment('GITHUB_TOKEN').isNotEmpty);
}
