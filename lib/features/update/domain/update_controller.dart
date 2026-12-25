import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_release.dart';
import 'update_platform.dart';

/// Baixa e verifica o arquivo de uma release.
typedef UpdateFileDownloader = Future<File> Function({
  required ReleaseAsset asset,
  required Directory directory,
  required bool Function() isCancelled,
  required void Function(double progress) onProgress,
});

/// Fase atual do fluxo de atualização.
enum UpdatePhase {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  awaitingConfirmation,
  installing,
  installLaunched,
  restartRequired,
  failed,
}

/// Estado observável da verificação, download e instalação de atualizações.
class UpdateController extends ChangeNotifier {
  UpdateController({
    required this.platform,
    required this.fetchLatest,
    required this.download,
    Future<String> Function()? loadCurrentVersion,
    this.savePendingData,
    Future<bool> Function(Uri url)? openUrl,
    this.onDispose,
  }) : _loadCurrentVersion = loadCurrentVersion ?? _defaultLoadCurrentVersion,
       _openUrl = openUrl ?? _defaultOpenUrl;

  final UpdatePlatform platform;
  final Future<AppRelease> Function() fetchLatest;
  final UpdateFileDownloader download;
  final Future<String> Function() _loadCurrentVersion;
  final Future<void> Function()? savePendingData;
  final Future<bool> Function(Uri url) _openUrl;
  final void Function()? onDispose;

  UpdatePhase _phase = UpdatePhase.idle;
  String? _currentVersion;
  AppRelease? _latestRelease;
  ReleaseAsset? _selectedAsset;
  File? _downloadedFile;
  double? _progress;
  String? _message;
  String? _checkMessage;
  int _dialogRevision = 0;
  bool _initialized = false;
  bool _checking = false;
  bool _cancelRequested = false;
  bool _disposed = false;
  Future<String?>? _versionLoad;

  UpdatePhase get phase => _phase;
  String? get currentVersion => _currentVersion;
  AppRelease? get latestRelease => _latestRelease;
  ReleaseAsset? get selectedAsset => _selectedAsset;
  double? get progress => _progress;

  /// Mensagem do fluxo de atualização (download/instalação).
  String? get message => _message;

  /// Resultado da última verificação manual (erro ou "já atualizado").
  String? get checkMessage => _checkMessage;

  /// Incrementa quando uma release nova deve abrir o diálogo no app.
  int get dialogRevision => _dialogRevision;

  bool get isChecking => _phase == UpdatePhase.checking;

  /// Carrega a versão instalada e faz a verificação automática silenciosa.
  ///
  /// Deve ser chamado sem `await` na inicialização do app.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    await checkForUpdates(manual: false);
  }

  /// Lê a versão instalada, se ainda não estiver carregada.
  Future<void> loadCurrentVersion() async {
    final version = await _ensureCurrentVersion();
    if (version != null) _notify();
  }

  /// Consulta a última release e compara com a versão instalada.
  ///
  /// Em [manual] os erros e o estado "já atualizado" vão para [checkMessage].
  Future<void> checkForUpdates({bool manual = false}) async {
    if (_disposed || _checking) return;
    if (_phase == UpdatePhase.downloading || _phase == UpdatePhase.installing) {
      return;
    }
    _checking = true;
    _phase = UpdatePhase.checking;
    _message = null;
    _checkMessage = null;
    _notify();
    try {
      final current = await _ensureCurrentVersion();
      if (current == null) {
        _phase = UpdatePhase.idle;
        if (manual) {
          _checkMessage = 'Não foi possível ler a versão instalada do Detium.';
        }
        _notify();
        return;
      }
      final release = await fetchLatest();
      if (!isNewerVersion(release.version, current)) {
        _latestRelease = null;
        _selectedAsset = null;
        _phase = UpdatePhase.upToDate;
        _message = null;
        if (manual) {
          _checkMessage = 'Você já está na versão mais recente ($current).';
        }
        _notify();
        return;
      }
      _latestRelease = release;
      _selectedAsset = release.assetFor(platform.matches);
      _phase = UpdatePhase.available;
      _progress = null;
      _message = null;
      if (manual) _checkMessage = null;
      _dialogRevision++;
      _notify();
      unawaited(_showNotification(release));
    } catch (error) {
      _phase = UpdatePhase.idle;
      if (manual) {
        _checkMessage =
            'Não foi possível verificar atualizações: ${_describe(error)}';
      }
      _notify();
    } finally {
      _checking = false;
    }
  }

  /// Inicia o download após o usuário escolher "Atualizar".
  Future<void> startUpdate() async {
    if (_disposed) return;
    final release = _latestRelease;
    if (release == null) return;
    if (_phase == UpdatePhase.downloading || _phase == UpdatePhase.installing) {
      return;
    }
    final asset = _selectedAsset;
    if (asset == null) {
      _phase = UpdatePhase.failed;
      _message =
          'A release ${release.version} não tem um arquivo compatível com '
          'esta plataforma.';
      _notify();
      await _openReleasePage();
      return;
    }
    if (asset.expectedSha256 == null) {
      _phase = UpdatePhase.failed;
      _message =
          'A release não informa um SHA-256 válido para o arquivo; por '
          'segurança o download não foi iniciado.';
      _notify();
      return;
    }

    _phase = UpdatePhase.downloading;
    _progress = 0;
    _cancelRequested = false;
    _message = null;
    _notify();
    try {
      final directory = await platform.downloadDirectory();
      if (_cancelRequested) throw const UpdateCancelled();
      final file = await download(
        asset: asset,
        directory: directory,
        isCancelled: () => _cancelRequested || _disposed,
        onProgress: (value) {
          if (_disposed) return;
          _progress = value;
          _notify();
        },
      );
      if (_cancelRequested || _disposed) throw const UpdateCancelled();
      _downloadedFile = file;
      _progress = 1;
      if (platform.requiresInstallConfirmation) {
        _phase = UpdatePhase.awaitingConfirmation;
        _message = null;
        _notify();
        return;
      }
      await _installDownloaded(file, release);
    } on UpdateCancelled {
      _phase = UpdatePhase.available;
      _progress = null;
      _message = 'Download cancelado.';
      _notify();
    } on UpdateUnsupportedException catch (error) {
      _phase = UpdatePhase.failed;
      _progress = null;
      _message = error.message;
      _notify();
      await _openReleasePage();
    } on UpdateVerificationException catch (error) {
      _phase = UpdatePhase.failed;
      _progress = null;
      _message = error.message;
      _notify();
    } catch (error) {
      _phase = UpdatePhase.failed;
      _progress = null;
      _message = 'Não foi possível baixar a atualização: ${_describe(error)}';
      _notify();
    }
  }

  /// Cancela o download em andamento.
  void cancelDownload() {
    if (_phase != UpdatePhase.downloading) return;
    _cancelRequested = true;
  }

  /// Confirma a instalação no Windows: salva os dados e inicia o instalador.
  Future<void> confirmInstall() async {
    if (_phase != UpdatePhase.awaitingConfirmation) return;
    final file = _downloadedFile;
    final release = _latestRelease;
    if (file == null || release == null) return;
    if (!await file.exists()) {
      _phase = UpdatePhase.failed;
      _message = 'O instalador baixado não foi encontrado.';
      _notify();
      await _openReleasePage();
      return;
    }
    try {
      await savePendingData?.call();
    } catch (error) {
      _phase = UpdatePhase.failed;
      _message =
          'Não foi possível salvar os dados pendentes: ${_describe(error)}';
      _notify();
      return;
    }
    if (_disposed) return;
    await _installDownloaded(file, release);
  }

  /// Reinicia o app no Linux depois de salvar os dados pendentes.
  Future<void> restartNow() async {
    if (_phase != UpdatePhase.restartRequired) return;
    try {
      await savePendingData?.call();
    } catch (error) {
      _phase = UpdatePhase.failed;
      _message =
          'Não foi possível salvar os dados pendentes: ${_describe(error)}';
      _notify();
      return;
    }
    if (_disposed) return;
    try {
      await platform.restart();
    } catch (error) {
      _phase = UpdatePhase.failed;
      _message = 'Não foi possível reiniciar o Detium: ${_describe(error)}';
      _notify();
    }
  }

  /// Abre a página da release no navegador padrão.
  Future<void> openReleasePage() => _openReleasePage();

  Future<void> _installDownloaded(File file, AppRelease release) async {
    _phase = UpdatePhase.installing;
    _message = null;
    _notify();
    try {
      final result = await platform.install(
        file,
        release,
        onStatus: (message) {
          if (_disposed) return;
          _message = message;
          _notify();
        },
      );
      if (_disposed) return;
      switch (result.outcome) {
        case UpdateInstallOutcome.started:
          _phase = UpdatePhase.installLaunched;
          _message = result.message ?? 'O instalador foi iniciado.';
          _notify();
        case UpdateInstallOutcome.restartRequired:
          _phase = UpdatePhase.restartRequired;
          _currentVersion = release.version;
          _message =
              result.message ??
              'A nova versão foi baixada. Reinicie o Detium para usá-la.';
          _notify();
        case UpdateInstallOutcome.permissionDenied:
          _phase = UpdatePhase.failed;
          _message =
              result.message ??
              'Permissão para instalar aplicativos não concedida.';
          _notify();
        case UpdateInstallOutcome.failed:
          _phase = UpdatePhase.failed;
          _message =
              result.message ?? 'Não foi possível iniciar a atualização.';
          _notify();
          if (result.openReleasePage) await _openReleasePage();
      }
    } catch (error) {
      _phase = UpdatePhase.failed;
      _message = 'Não foi possível iniciar a atualização: ${_describe(error)}';
      _notify();
    }
  }

  Future<String?> _ensureCurrentVersion() {
    if (_currentVersion != null) return Future.value(_currentVersion);
    return _versionLoad ??= _loadVersion();
  }

  Future<String?> _loadVersion() async {
    try {
      final version = (await _loadCurrentVersion()).trim();
      if (version.isEmpty) return null;
      _currentVersion = normalizeVersion(version);
      return _currentVersion;
    } catch (_) {
      return null;
    }
  }

  Future<void> _showNotification(AppRelease release) async {
    try {
      await platform.showNotification(release);
    } catch (_) {}
  }

  Future<void> _openReleasePage() async {
    final url = _latestRelease?.pageUrl.trim();
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) return;
    try {
      await _openUrl(uri);
    } catch (_) {}
  }

  String _describe(Object error) {
    if (error is HttpException) return error.message;
    if (error is FormatException) return error.message;
    if (error is UpdateVerificationException) return error.message;
    if (error is UpdateUnsupportedException) return error.message;
    final text = error.toString();
    return text.startsWith('Exception: ') ? text.substring(11) : text;
  }

  static Future<String> _defaultLoadCurrentVersion() async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }

  static Future<bool> _defaultOpenUrl(Uri url) {
    return launchUrl(url, mode: LaunchMode.externalApplication);
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelRequested = true;
    onDispose?.call();
    super.dispose();
  }
}

/// Expõe o [UpdateController] para a interface (configurações e diálogo).
class UpdateScope extends InheritedNotifier<UpdateController> {
  const UpdateScope({
    super.key,
    required UpdateController controller,
    required super.child,
  }) : super(notifier: controller);

  static UpdateController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<UpdateScope>()?.notifier;
  }
}
