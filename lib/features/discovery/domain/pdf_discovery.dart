import '../../../core/files/file_path_identity.dart';
import 'discovery_directory.dart';

export 'discovery_directory.dart';

/// PDF localizado por uma pesquisa em diretórios configurados.
///
/// Resultados de descoberta são temporários e não são persistidos na
/// biblioteca até uma ação explícita do usuário.
class DiscoveredPdf {
  const DiscoveredPdf({
    required this.path,
    required this.name,
    required this.size,
    required this.modifiedAt,
  });

  final String path;
  final String name;
  final int size;
  final DateTime modifiedAt;

  String get normalizedPath => normalizeFilePath(path);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DiscoveredPdf &&
            other.path == path &&
            other.name == name &&
            other.size == size &&
            other.modifiedAt == modifiedAt;
  }

  @override
  int get hashCode => Object.hash(path, name, size, modifiedAt);

  @override
  String toString() => 'DiscoveredPdf(path: $path, size: $size)';
}

/// Token de cancelamento cooperativo para uma execução de descoberta.
///
/// A pesquisa verifica o token entre arquivos/diretórios, encerra de forma
/// controlada e preserva os resultados já emitidos.
class DiscoveryCancellation {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() {
    _cancelled = true;
  }
}

/// Problema não fatal encontrado durante a descoberta (por exemplo, um
/// diretório removido ou sem permissão).
class PdfDiscoveryIssue {
  const PdfDiscoveryIssue({required this.path, required this.message});

  final String path;
  final String message;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is PdfDiscoveryIssue &&
            other.path == path &&
            other.message == message;
  }

  @override
  int get hashCode => Object.hash(path, message);

  @override
  String toString() => 'PdfDiscoveryIssue(path: $path, message: $message)';
}

/// Eventos emitidos por [PdfDiscovery.discover].
sealed class PdfDiscoveryEvent {
  const PdfDiscoveryEvent();
}

/// Um PDF foi localizado.
final class PdfFoundEvent extends PdfDiscoveryEvent {
  const PdfFoundEvent(this.pdf);

  final DiscoveredPdf pdf;
}

/// Um diretório/arquivo não pôde ser lido, mas a pesquisa continua.
final class PdfDiscoveryIssueEvent extends PdfDiscoveryEvent {
  const PdfDiscoveryIssueEvent(this.issue);

  final PdfDiscoveryIssue issue;
}

/// Fim da execução, normal ou interrompido.
final class PdfDiscoveryCompletedEvent extends PdfDiscoveryEvent {
  const PdfDiscoveryCompletedEvent({
    required this.foundCount,
    this.limitReached = false,
    this.cancelled = false,
  });

  final int foundCount;

  /// `true` quando a pesquisa parou por atingir o limite de resultados.
  final bool limitReached;

  /// `true` quando a pesquisa foi cancelada pelo usuário.
  final bool cancelled;
}

/// Solicitação de descoberta com opções por diretório, limite e cancelamento.
class PdfDiscoveryRequest {
  const PdfDiscoveryRequest({
    required this.directories,
    this.maxResults = defaultMaxResults,
    required this.cancellation,
  });

  /// Limite fixo de PDFs permitidos por execução.
  static const int maxAllowedResults = 100;

  static const int defaultMaxResults = maxAllowedResults;

  /// Diretórios na ordem de prioridade definida pelo usuário.
  final List<DiscoveryDirectory> directories;

  /// Limite máximo de arquivos emitidos nesta execução, limitado a
  /// [maxAllowedResults].
  final int maxResults;

  final DiscoveryCancellation cancellation;
}

/// Serviço de descoberta de PDFs locais.
abstract interface class PdfDiscovery {
  Stream<PdfDiscoveryEvent> discover(PdfDiscoveryRequest request);
}
