import 'dart:collection';
import 'dart:io';

import '../../../core/files/file_path_identity.dart';
import '../domain/pdf_discovery.dart';

/// Descoberta de PDFs em Android/Linux/Windows usando `dart:io`.
///
/// A varredura é assíncrona, respeita a ordem e a recursividade de cada
/// diretório, deduplica caminhos normalizados de diretórios sobrepostos,
/// interrompe no limite ou cancelamento e continua após erros de acesso.
class IoPdfDiscovery implements PdfDiscovery {
  const IoPdfDiscovery({this.windowsPathStyle});

  /// Sobrescreve a detecção de estilo de caminho em testes.
  final bool? windowsPathStyle;

  @override
  Stream<PdfDiscoveryEvent> discover(PdfDiscoveryRequest request) async* {
    final cancellation = request.cancellation;
    final seenPaths = <String>{};
    final maxResults = request.maxResults
        .clamp(0, PdfDiscoveryRequest.maxAllowedResults)
        .toInt();
    var foundCount = 0;
    var limitReached = false;

    if (maxResults <= 0) {
      yield const PdfDiscoveryCompletedEvent(foundCount: 0);
      return;
    }

    for (final configured in request.directories) {
      if (cancellation.isCancelled || limitReached) break;

      final rawPath = configured.path.trim();
      if (rawPath.isEmpty) {
        yield const PdfDiscoveryIssueEvent(
          PdfDiscoveryIssue(
            path: '',
            message: 'Diretório inválido: caminho vazio.',
          ),
        );
        continue;
      }

      final root = Directory(rawPath);
      if (!await _directoryExists(root)) {
        yield PdfDiscoveryIssueEvent(
          PdfDiscoveryIssue(
            path: rawPath,
            message: 'Diretório não encontrado ou indisponível.',
          ),
        );
        continue;
      }

      final pending = Queue<Directory>()..add(root);
      while (pending.isNotEmpty) {
        if (cancellation.isCancelled || limitReached) break;
        final current = pending.removeFirst();

        try {
          await for (final entity in current.list(followLinks: false)) {
            if (cancellation.isCancelled || limitReached) break;

            if (configured.recursive && entity is Directory) {
              pending.add(entity);
              continue;
            }
            if (entity is! File) continue;
            if (!_looksLikePdf(entity.path)) continue;

            final key = normalizeFilePath(
              entity.path,
              windowsStyle: windowsPathStyle,
            );
            if (!seenPaths.add(key)) continue;

            final FileStat stat;
            try {
              stat = await entity.stat();
            } on FileSystemException {
              yield PdfDiscoveryIssueEvent(
                PdfDiscoveryIssue(
                  path: entity.path,
                  message:
                      'Arquivo removido ou inacessível durante a pesquisa.',
                ),
              );
              continue;
            }
            if (stat.type != FileSystemEntityType.file) continue;

            final hasPdfHeader = await _hasPdfHeader(entity);
            if (hasPdfHeader == null) {
              yield PdfDiscoveryIssueEvent(
                PdfDiscoveryIssue(
                  path: entity.path,
                  message:
                      'Arquivo removido ou inacessível durante a pesquisa.',
                ),
              );
              continue;
            }
            if (!hasPdfHeader) continue;

            foundCount++;
            yield PdfFoundEvent(
              DiscoveredPdf(
                path: entity.path,
                name: fileNameOfPath(entity.path),
                size: stat.size,
                modifiedAt: stat.modified,
              ),
            );

            if (foundCount >= maxResults) {
              limitReached = true;
              break;
            }
          }
        } on FileSystemException catch (error) {
          yield PdfDiscoveryIssueEvent(
            PdfDiscoveryIssue(
              path: current.path,
              message: _describeError(error),
            ),
          );
        }
      }
    }

    yield PdfDiscoveryCompletedEvent(
      foundCount: foundCount,
      limitReached: limitReached,
      cancelled: cancellation.isCancelled && !limitReached,
    );
  }

  static Future<bool> _directoryExists(Directory directory) async {
    try {
      return await directory.exists();
    } on FileSystemException {
      return false;
    }
  }

  static bool _looksLikePdf(String path) => path.toLowerCase().endsWith('.pdf');

  /// Confirma o cabeçalho `%PDF-` nos primeiros 1024 bytes do arquivo.
  ///
  /// Retorna `null` quando o arquivo não pôde ser lido (por exemplo, removido
  /// durante a pesquisa) e `false` quando não parece um PDF válido.
  static Future<bool?> _hasPdfHeader(File file) async {
    const signature = [0x25, 0x50, 0x44, 0x46, 0x2D]; // %PDF-
    RandomAccessFile? handle;
    try {
      handle = await file.open();
      final bytes = await handle.read(1024);
      for (var start = 0; start + signature.length <= bytes.length; start++) {
        var match = true;
        for (var offset = 0; offset < signature.length; offset++) {
          if (bytes[start + offset] != signature[offset]) {
            match = false;
            break;
          }
        }
        if (match) return true;
      }
      return false;
    } on FileSystemException {
      return null;
    } finally {
      try {
        await handle?.close();
      } on FileSystemException {
        // Ignora falha ao fechar após uma leitura já concluída.
      }
    }
  }

  static String _describeError(FileSystemException error) {
    final code = error.osError?.errorCode;
    final message = error.message.toLowerCase();
    if (code == 13 ||
        message.contains('permission') ||
        message.contains('negad')) {
      return 'Sem permissão de acesso ao diretório.';
    }
    return 'Diretório indisponível ou inacessível.';
  }
}
