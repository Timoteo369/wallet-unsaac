import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/exchange/data/repositories/frankfurter_repository.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_exception.dart';

const sample = '{"base":"USD","quote":"PEN","date":"2026-12-24","rate":3.4892}';

void main() {
  var calls = 0;
  setUp(() => calls = 0);
  FrankfurterRepository repo(Future<http.Response> Function() answer) =>
      FrankfurterRepository(
        client: MockClient((request) {
          calls++;
          expect(request.method, 'GET');
          expect(
            request.url.toString(),
            'https://api.frankfurter.dev/v2/rate/USD/PEN',
          );
          expect(request.headers.containsKey('Authorization'), isFalse);
          return answer();
        }),
        retryDelay: Duration.zero,
        timeout: const Duration(milliseconds: 50),
      );

  for (final code in [200, 503]) {
    test('USD/PEN con primera respuesta $code', () async {
      final value = await repo(
        () async => http.Response(sample, calls == 1 ? code : 200),
      ).fetchUsdPen();
      expect(value.rate, 3.4892);
      expect(value.date, DateTime(2026, 12, 24));
      expect(value.base, 'USD');
      expect(value.quote, 'PEN');
      expect(calls, code == 200 ? 1 : 2);
    });
  }
  for (final bad in [
    '{',
    '{}',
    sample.replaceFirst('USD', 'EUR'),
    sample.replaceFirst('PEN', 'USD'),
    sample.replaceFirst('12-24', '02-31'),
    sample.replaceFirst('3.4892', '0'),
    sample.replaceFirst('3.4892', '"3"'),
  ]) {
    test('Rechaza $bad sin repetir', () async {
      await expectLater(
        repo(() async => http.Response(bad, 200)).fetchUsdPen(),
        throwsA(
          isA<ExchangeException>().having(
            (e) => e.reason,
            'motivo',
            ExchangeFailureReason.invalid,
          ),
        ),
      );
      expect(calls, 1);
    });
  }
  for (final (name, answer, reason, count) in [
    (
      '404',
      () async => http.Response('', 404),
      ExchangeFailureReason.rejected,
      1,
    ),
    (
      '429',
      () async => http.Response('', 429),
      ExchangeFailureReason.rejected,
      1,
    ),
    (
      '500',
      () async => http.Response('', 500),
      ExchangeFailureReason.server,
      2,
    ),
    (
      'red',
      () async => throw http.ClientException('offline'),
      ExchangeFailureReason.network,
      2,
    ),
    (
      'timeout',
      () => Completer<http.Response>().future,
      ExchangeFailureReason.timeout,
      2,
    ),
  ]) {
    test(name, () async {
      await expectLater(
        repo(answer).fetchUsdPen(),
        throwsA(
          isA<ExchangeException>().having((e) => e.reason, 'motivo', reason),
        ),
      );
      expect(calls, count);
    });
  }
}
