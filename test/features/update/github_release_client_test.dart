import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:detium/features/update/data/github_release_client.dart';

void main() {
  test('consulta a última release sem token e lê os arquivos', () async {
    final client = MockClient((request) async {
      expect(
        request.url.toString(),
        'https://api.github.com/repos/Deteriorando/Detium/releases/latest',
      );
      expect(request.headers['Authorization'], isNull);
      expect(request.headers['User-Agent'], 'Detium');
      return http.Response(
        jsonEncode(<String, dynamic>{
          'tag_name': 'v0.8.0',
          'body': 'Correções e melhorias',
          'html_url':
              'https://github.com/Deteriorando/Detium/releases/tag/v0.8.0',
          'assets': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'Detium-0.8.0.apk',
              'browser_download_url':
                  'https://example.invalid/Detium-0.8.0.apk',
              'size': 100,
              'digest': 'sha256:${'b' * 64}',
            },
          ],
        }),
        200,
        headers: const <String, String>{'content-type': 'application/json'},
      );
    });
    final releaseClient = GithubReleaseClient(client: client);
    addTearDown(releaseClient.close);

    final release = await releaseClient.fetchLatest();

    expect(release.version, '0.8.0');
    expect(release.notes, 'Correções e melhorias');
    expect(release.pageUrl, contains('/releases/tag/v0.8.0'));
    expect(release.assets.single.name, 'Detium-0.8.0.apk');
    expect(release.assets.single.expectedSha256, 'b' * 64);
  });

  test('lança HttpException quando o GitHub responde erro', () async {
    final releaseClient = GithubReleaseClient(
      client: MockClient((_) async => http.Response('erro', 503)),
    );
    addTearDown(releaseClient.close);

    await expectLater(
      releaseClient.fetchLatest(),
      throwsA(
        isA<HttpException>().having(
          (error) => error.message,
          'message',
          contains('503'),
        ),
      ),
    );
  });
}
