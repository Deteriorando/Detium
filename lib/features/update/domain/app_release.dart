/// Release mais recente publicada no GitHub e seus arquivos baixáveis.
class AppRelease {
  const AppRelease({
    required this.tagName,
    required this.notes,
    required this.pageUrl,
    required this.assets,
  });

  factory AppRelease.fromJson(Map<String, dynamic> json) {
    final rawAssets = json['assets'];
    final assets = <ReleaseAsset>[];
    if (rawAssets is List) {
      for (final rawAsset in rawAssets) {
        if (rawAsset is Map) {
          assets.add(
            ReleaseAsset.fromJson(Map<String, dynamic>.from(rawAsset)),
          );
        }
      }
    }
    return AppRelease(
      tagName: json['tag_name'] as String? ?? '',
      notes: json['body'] as String? ?? '',
      pageUrl: json['html_url'] as String? ?? '',
      assets: List.unmodifiable(assets),
    );
  }

  /// Nome da tag, por exemplo `v0.8.0`.
  final String tagName;

  /// Notas de versão em texto puro.
  final String notes;

  /// Página da release no GitHub.
  final String pageUrl;

  final List<ReleaseAsset> assets;

  /// Versão normalizada (sem o prefixo `v` e sem metadados de build).
  String get version => normalizeVersion(tagName);

  /// Primeiro arquivo da release cujo nome é aceito por [matches].
  ReleaseAsset? assetFor(bool Function(String name) matches) {
    for (final asset in assets) {
      if (matches(asset.name)) return asset;
    }
    return null;
  }
}

/// Arquivo (asset) anexado a uma release do GitHub.
class ReleaseAsset {
  const ReleaseAsset({
    required this.name,
    required this.downloadUrl,
    required this.size,
    this.digest,
  });

  factory ReleaseAsset.fromJson(Map<String, dynamic> json) {
    return ReleaseAsset(
      name: json['name'] as String? ?? '',
      downloadUrl: json['browser_download_url'] as String? ?? '',
      size: (json['size'] as num?)?.toInt() ?? 0,
      digest: json['digest'] as String?,
    );
  }

  final String name;
  final String downloadUrl;

  /// Tamanho em bytes informado pela API.
  final int size;

  /// Digest informado pela API, normalmente `sha256:<hex>`.
  final String? digest;

  /// Hexadecimal SHA-256 quando a API informa um digest SHA-256 válido.
  String? get expectedSha256 {
    final value = digest?.trim();
    if (value == null) return null;
    if (!value.toLowerCase().startsWith('sha256:')) return null;
    final hex = value.substring('sha256:'.length).trim().toLowerCase();
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(hex)) return null;
    return hex;
  }
}

/// Remove prefixo `v`/`V` e metadados de build (`+...`).
String normalizeVersion(String raw) {
  var text = raw.trim();
  if (text.startsWith('v') || text.startsWith('V')) {
    text = text.substring(1);
  }
  final plus = text.indexOf('+');
  if (plus >= 0) text = text.substring(0, plus);
  return text;
}

/// Componentes numéricos da versão, da esquerda para a direita.
List<int> parseVersionParts(String raw) {
  var text = normalizeVersion(raw);
  final dash = text.indexOf('-');
  if (dash >= 0) text = text.substring(0, dash);
  if (text.isEmpty) return const <int>[];
  return [
    for (final part in text.split('.'))
      int.tryParse(RegExp(r'^\d+').stringMatch(part.trim()) ?? '') ?? 0,
  ];
}

/// Compara duas versões numericamente.
///
/// Devolve positivo quando [a] é mais nova que [b], zero quando equivalentes
/// e negativo quando [a] é mais antiga. Componentes ausentes valem zero.
int compareVersions(String a, String b) {
  final left = parseVersionParts(a);
  final right = parseVersionParts(b);
  final length = left.length > right.length ? left.length : right.length;
  for (var i = 0; i < length; i++) {
    final l = i < left.length ? left[i] : 0;
    final r = i < right.length ? right[i] : 0;
    if (l != r) return l.compareTo(r);
  }
  return 0;
}

/// `true` quando [candidate] é numericamente mais nova que [current].
bool isNewerVersion(String candidate, String current) =>
    compareVersions(candidate, current) > 0;
