import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/app_release.dart';

/// Consulta a última release pública do repositório do Detium no GitHub.
class GithubReleaseClient {
  GithubReleaseClient({
    this.client,
    this.timeout = const Duration(seconds: 8),
    Uri? latestReleaseUri,
  }) : _latestReleaseUri =
           latestReleaseUri ??
           Uri.parse(
             'https://api.github.com/repos/Deteriorando/Detium/releases/latest',
           );

  final http.Client? client;
  http.Client? _ownedClient;
  final Duration timeout;
  final Uri _latestReleaseUri;

  http.Client get _effectiveClient =>
      client ?? (_ownedClient ??= http.Client());

  Future<AppRelease> fetchLatest() async {
    final response = await _effectiveClient
        .get(
          _latestReleaseUri,
          headers: const <String, String>{
            'Accept': 'application/vnd.github+json',
            'User-Agent': 'Detium',
          },
        )
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw HttpException('GitHub respondeu ${response.statusCode}.');
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Resposta inválida do GitHub.');
    }
    return AppRelease.fromJson(decoded);
  }

  void close() => (client ?? _ownedClient)?.close();
}
