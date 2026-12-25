import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../domain/app_release.dart';
import '../domain/update_platform.dart';

/// Baixa o arquivo da release para `.part`, confere tamanho e SHA-256 e só
/// então renomeia para o nome final.
class UpdateDownloader {
  UpdateDownloader({this.client});

  final http.Client? client;
  http.Client? _ownedClient;

  http.Client get _effectiveClient =>
      client ?? (_ownedClient ??= http.Client());

  void close() => (client ?? _ownedClient)?.close();

  Future<File> download({
    required ReleaseAsset asset,
    required Directory directory,
    required bool Function() isCancelled,
    required void Function(double progress) onProgress,
  }) async {
    final expectedDigest = asset.expectedSha256;
    if (expectedDigest == null) {
      throw const UpdateVerificationException(
        'A release não informa um SHA-256 válido para o arquivo.',
      );
    }
    if (asset.size <= 0) {
      throw const UpdateVerificationException(
        'O tamanho do arquivo da release é inválido.',
      );
    }
    final url = Uri.tryParse(asset.downloadUrl);
    if (url == null || !url.hasScheme) {
      throw const UpdateVerificationException(
        'O endereço de download da release é inválido.',
      );
    }

    await directory.create(recursive: true);
    final target = File(p.join(directory.path, p.basename(asset.name)));
    final part = File('${target.path}.part');

    final request = http.Request('GET', url)..headers['User-Agent'] = 'Detium';
    final response = await _effectiveClient.send(request);
    if (response.statusCode != 200) {
      try {
        await response.stream.drain<void>();
      } catch (_) {}
      await _deleteIfExists(part);
      throw HttpException('Falha no download (HTTP ${response.statusCode}).');
    }

    final sink = part.openWrite();
    var sinkClosed = false;
    var received = 0;
    var completed = false;

    Future<void> closeSink() async {
      if (sinkClosed) return;
      sinkClosed = true;
      try {
        await sink.flush();
      } catch (_) {}
      try {
        await sink.close();
      } catch (_) {}
    }

    try {
      await for (final chunk in response.stream) {
        if (isCancelled()) throw const UpdateCancelled();
        sink.add(chunk);
        received += chunk.length;
        final progress = (received / asset.size).clamp(0.0, 1.0);
        onProgress(progress.toDouble());
      }
      if (isCancelled()) throw const UpdateCancelled();
      await closeSink();
      if (received != asset.size) {
        throw const UpdateVerificationException(
          'O tamanho do arquivo baixado não confere com a release.',
        );
      }
      final digest = await crypto.sha256.bind(part.openRead()).first;
      if (digest.toString() != expectedDigest) {
        throw const UpdateVerificationException(
          'O SHA-256 do arquivo baixado não confere com a release.',
        );
      }
      await part.rename(target.path);
      completed = true;
      onProgress(1);
      return target;
    } finally {
      await closeSink();
      if (!completed) await _deleteIfExists(part);
    }
  }

  static Future<void> _deleteIfExists(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
