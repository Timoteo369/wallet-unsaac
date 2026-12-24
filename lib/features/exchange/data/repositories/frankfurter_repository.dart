import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../../../../core/config/api_config.dart';
import '../../domain/entities/exchange_rate.dart';
import '../../domain/failures/exchange_exception.dart';
import '../../domain/repositories/exchange_repository.dart';
import '../frankfurter_mapper.dart';

class FrankfurterRepository implements ExchangeRepository {
  FrankfurterRepository({
    required this.client,
    this.timeout = const Duration(seconds: 8),
    this.retryDelay = const Duration(milliseconds: 400),
  });
  final http.Client client;
  final Duration timeout;
  final Duration retryDelay;

  @override
  Future<ExchangeRate> fetchUsdPen() async {
    try {
      return await _fetch();
    } on ExchangeException catch (error) {
      if (!const {
        ExchangeFailureReason.network,
        ExchangeFailureReason.timeout,
        ExchangeFailureReason.server,
      }.contains(error.reason)) {
        rethrow;
      }
      await Future<void>.delayed(retryDelay);
      return _fetch();
    }
  }

  Future<ExchangeRate> _fetch() async {
    try {
      final response = await client
          .get(
            Uri.parse(ApiConfig.frankfurterUrl),
            headers: {'Accept': 'application/json'},
          )
          .timeout(timeout);
      if (response.statusCode >= 500 && response.statusCode < 600) {
        throw const ExchangeException(ExchangeFailureReason.server);
      }
      if (response.statusCode != 200) {
        throw const ExchangeException(ExchangeFailureReason.rejected);
      }
      return FrankfurterMapper.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)),
      );
    } on TimeoutException {
      throw const ExchangeException(ExchangeFailureReason.timeout);
    } on SocketException {
      throw const ExchangeException(ExchangeFailureReason.network);
    } on http.ClientException {
      throw const ExchangeException(ExchangeFailureReason.network);
    } on FormatException {
      throw const ExchangeException(ExchangeFailureReason.invalid);
    } on ExchangeException {
      rethrow;
    } on Exception {
      throw const ExchangeException(ExchangeFailureReason.unknown);
    }
  }
}
