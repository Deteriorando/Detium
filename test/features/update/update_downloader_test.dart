import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:detium/features/update/data/update_downloader.dart';
import 'package:detium/features/update/domain/app_release.dart';
import 'package:detium/features/update/domain/update_platform.dart';

String _digest(List<int> bytes) => 'sha256:${crypto.sha256.convert(bytes)}';

MockClient _chunkedClient(List<List<int>> chunks) {
  return MockClient.streaming((request, bodyStream) async {
    expect(request.method, 'GET');
    expect(request.url.toString(), 'https://example.invalid/update.bin');
    return http.StreamedResponse(
      Stream<List<int>>.fromIterable(chunks),
      200,
      contentLength: chunks.fold<int>(0, (sum, chunk) => sum + chunk.length),
    );
  });
}

void main() {
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('detium-update-download');
  });

  tearDown(() async {
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  test('baixa para .part, confere tamanho e SHA-256 e renomeia', () async {
    final chunks = <List<int>>[
      <int>[1, 2, 3],
      <int>[4, 5],
      <int>[6, 7, 8, 9],
    ];
    final bytes = chunks.expand((chunk) => chunk).toList();
    final asset = ReleaseAsset(
      name: 'Detium-0.8.0.bin',
      downloadUrl: 'https://example.invalid/update.bin',
      size: bytes.length,
      digest: _digest(bytes),
    );
    final downloader = UpdateDownloader(client: _chunkedClient(chunks));
    addTearDown(downloader.close);
    final progress = <double>[];

    final file = await downloader.download(
      asset: asset,
      directory: temp,
      isCancelled: () => false,
      onProgress: progress.add,
    );

    expect(file.path, endsWith('Detium-0.8.0.bin'));
    expect(await file.readAsBytes(), bytes);
    expect(await File('${file.path}.part').exists(), isFalse);
    expect(progress, isNotEmpty);
    expect(progress.last, 1);
  });

  test('cancelar no meio do download apaga o .part e não renomeia', () async {
    final chunks = <List<int>>[
      <int>[1, 2, 3, 4],
      <int>[5, 6, 7, 8],
    ];
    final bytes = chunks.expand((chunk) => chunk).toList();
    final asset = ReleaseAsset(
      name: 'Detium-0.8.0.bin',
      downloadUrl: 'https://example.invalid/update.bin',
      size: bytes.length,
      digest: _digest(bytes),
    );
    final downloader = UpdateDownloader(client: _chunkedClient(chunks));
    addTearDown(downloader.close);
    var cancelled = false;

    await expectLater(
      downloader.download(
        asset: asset,
        directory: temp,
        isCancelled: () => cancelled,
        onProgress: (_) => cancelled = true,
      ),
      throwsA(isA<UpdateCancelled>()),
    );

    final target = File('${temp.path}${Platform.pathSeparator}${asset.name}');
    expect(await target.exists(), isFalse);
    expect(await File('${target.path}.part').exists(), isFalse);
  });

  test('SHA-256 divergente apaga o arquivo e não instala', () async {
    final chunks = <List<int>>[
      <int>[1, 2, 3],
    ];
    final bytes = chunks.expand((chunk) => chunk).toList();
    final asset = ReleaseAsset(
      name: 'Detium-0.8.0.bin',
      downloadUrl: 'https://example.invalid/update.bin',
      size: bytes.length,
      digest: _digest(<int>[9, 9, 9]),
    );
    final downloader = UpdateDownloader(client: _chunkedClient(chunks));
    addTearDown(downloader.close);

    await expectLater(
      downloader.download(
        asset: asset,
        directory: temp,
        isCancelled: () => false,
        onProgress: (_) {},
      ),
      throwsA(isA<UpdateVerificationException>()),
    );

    final target = File('${temp.path}${Platform.pathSeparator}${asset.name}');
    expect(await target.exists(), isFalse);
    expect(await File('${target.path}.part').exists(), isFalse);
  });

  test('tamanho divergente apaga o arquivo e não instala', () async {
    final chunks = <List<int>>[
      <int>[1, 2, 3],
    ];
    final bytes = chunks.expand((chunk) => chunk).toList();
    final asset = ReleaseAsset(
      name: 'Detium-0.8.0.bin',
      downloadUrl: 'https://example.invalid/update.bin',
      size: bytes.length + 1,
      digest: _digest(bytes),
    );
    final downloader = UpdateDownloader(client: _chunkedClient(chunks));
    addTearDown(downloader.close);

    await expectLater(
      downloader.download(
        asset: asset,
        directory: temp,
        isCancelled: () => false,
        onProgress: (_) {},
      ),
      throwsA(isA<UpdateVerificationException>()),
    );

    final target = File('${temp.path}${Platform.pathSeparator}${asset.name}');
    expect(await target.exists(), isFalse);
    expect(await File('${target.path}.part').exists(), isFalse);
  });

  test('release sem digest não inicia o download', () async {
    final asset = ReleaseAsset(
      name: 'Detium-0.8.0.bin',
      downloadUrl: 'https://example.invalid/update.bin',
      size: 3,
    );
    var requested = false;
    final downloader = UpdateDownloader(
      client: MockClient((_) async {
        requested = true;
        return http.Response('', 200);
      }),
    );
    addTearDown(downloader.close);

    await expectLater(
      downloader.download(
        asset: asset,
        directory: temp,
        isCancelled: () => false,
        onProgress: (_) {},
      ),
      throwsA(isA<UpdateVerificationException>()),
    );
    expect(requested, isFalse);
  });
}
