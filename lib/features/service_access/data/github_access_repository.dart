import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/access_repository.dart';

final class GithubAccessRepository implements AccessRepository {
  const GithubAccessRepository({
    required this.client,
    required this._token,
    this.timeout = const Duration(seconds: 8),
    this.retryDelay = const Duration(milliseconds: 400),
  });

  final http.Client client;
  final String _token;
  final Duration timeout;
  final Duration retryDelay;

  @override
  Future<void> verify() async {
    if (_token.isEmpty || _token.contains(RegExp(r'[\s\x00-\x1f\x7f]'))) {
      throw const AccessException(AccessProblem.missing);
    }
    try {
      await _check();
    } on AccessException catch (error) {
      if (!error.problem.transient) rethrow;
      await Future<void>.delayed(retryDelay);
      await _check();
    }
  }

  Future<void> _check() async {
    try {
      // Destino fijo: la cabecera nunca se reenvía a una URL redirigida.
      final request = http.Request('GET', Uri.https('api.github.com', '/user'))
        ..followRedirects = false
        ..headers.addAll({
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'Wallet-UNSAAC',
          'Authorization': 'Bearer $_token',
        });
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
      if (response.statusCode != 200) {
        throw AccessException(switch (response.statusCode) {
          401 => AccessProblem.invalid,
          403
              when response.headers['x-ratelimit-remaining'] == '0' ||
                  response.headers.containsKey('retry-after') =>
            AccessProblem.limited,
          403 => AccessProblem.forbidden,
          429 => AccessProblem.limited,
          >= 500 && < 600 => AccessProblem.unavailable,
          _ => AccessProblem.unknown,
        });
      }
      // Solo se verifica la forma de la respuesta. El perfil se descarta.
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      if (json case {'id': int id} when id > 0) return;
      throw const AccessException(AccessProblem.malformed);
    } on TimeoutException {
      throw const AccessException(AccessProblem.timeout);
    } on SocketException {
      throw const AccessException(AccessProblem.network);
    } on http.ClientException {
      throw const AccessException(AccessProblem.network);
    } on FormatException {
      throw const AccessException(AccessProblem.malformed);
    } on AccessException {
      rethrow;
    } on Exception {
      throw const AccessException(AccessProblem.unknown);
    }
  }
}
