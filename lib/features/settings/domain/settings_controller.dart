import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/files/file_path_identity.dart';
import 'app_settings.dart';
import 'settings_repository.dart';

/// Estado observável das preferências do app.
///
/// A interface reage na hora às mudanças (tema/cor/ferramenta inicial) e cada
/// alteração é gravada em sequência no repositório JSON.
class SettingsController extends ChangeNotifier {
  SettingsController({required this._repository});

  final SettingsRepository _repository;
  AppSettings _settings = const AppSettings();
  bool _isLoading = true;
  bool _isDisposed = false;
  Future<void>? _loadFuture;
  Future<void> _writes = Future<void>.value();

  /// Preferências atuais.
  AppSettings get settings => _settings;

  /// True enquanto a leitura inicial do repositório não terminou.
  bool get isLoading => _isLoading;

  /// Carrega as preferências persistidas uma única vez.
  Future<void> load() => _loadFuture ??= _load();

  Future<void> _load() async {
    try {
      final loaded = await _repository.load();
      if (loaded != null) _settings = loaded;
    } catch (error) {
      debugPrint('Falha ao carregar configurações: $error');
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  Future<void> setThemeMode(AppThemeMode mode) {
    return _apply(_settings.copyWith(themeMode: mode));
  }

  Future<void> setAccentColor(AppAccentColor color) {
    return _apply(_settings.copyWith(accentColor: color));
  }

  /// Ajusta o arredondamento dos cartões de PDF (0 a 24 px, passo de 1 px).
  Future<void> setPdfCardCornerRadius(double value) {
    if (!value.isFinite ||
        value < AppSettings.minPdfCardCornerRadius ||
        value > AppSettings.maxPdfCardCornerRadius) {
      return Future.value();
    }
    return _apply(
      _settings.copyWith(pdfCardCornerRadius: value.roundToDouble()),
    );
  }

  /// Adiciona um diretório de pesquisa; caminhos vazios/inválidos são ignorados.
  Future<void> addDiscoveryDirectory(String path, {bool recursive = false}) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return Future.value();
    final key = normalizeFilePath(trimmed);
    final directories = [..._settings.discoveryDirectories];
    final index = directories.indexWhere((d) => d.normalizedPath == key);
    if (index >= 0) {
      directories[index] = directories[index].copyWith(recursive: recursive);
    } else {
      directories.add(DiscoveryDirectory(path: trimmed, recursive: recursive));
    }
    return _apply(
      _settings.copyWith(discoveryDirectories: List.unmodifiable(directories)),
    );
  }

  /// Remove um diretório cadastrado pelo caminho normalizado.
  Future<void> removeDiscoveryDirectory(String path) {
    final key = normalizeFilePath(path.trim());
    final directories = _settings.discoveryDirectories
        .where((directory) => directory.normalizedPath != key)
        .toList(growable: false);
    if (directories.length == _settings.discoveryDirectories.length) {
      return Future.value();
    }
    return _apply(
      _settings.copyWith(discoveryDirectories: List.unmodifiable(directories)),
    );
  }

  /// Liga/desliga a recursividade de um diretório configurado.
  Future<void> setDiscoveryDirectoryRecursive(
    String path, {
    required bool recursive,
  }) {
    final key = normalizeFilePath(path.trim());
    var changed = false;
    final directories = <DiscoveryDirectory>[];
    for (final directory in _settings.discoveryDirectories) {
      if (directory.normalizedPath == key && directory.recursive != recursive) {
        directories.add(directory.copyWith(recursive: recursive));
        changed = true;
      } else {
        directories.add(directory);
      }
    }
    if (!changed) return Future.value();
    return _apply(
      _settings.copyWith(discoveryDirectories: List.unmodifiable(directories)),
    );
  }

  Future<void> setAutoPdfSearchEnabled(bool value) {
    return _apply(_settings.copyWith(autoPdfSearchEnabled: value));
  }

  Future<void> setSelectionHandleShape(SelectionHandleShape shape) {
    return _apply(_settings.copyWith(selectionHandleShape: shape));
  }

  Future<void> setViewerAdvancedSelection(bool value) {
    return _apply(_settings.copyWith(viewerAdvancedSelection: value));
  }

  Future<void> setViewerDrawingBarSide(ViewerDrawingBarSide side) {
    return _apply(_settings.copyWith(viewerDrawingBarSide: side));
  }

  Future<void> setViewerStartWithSelection(bool value) {
    return _apply(_settings.copyWith(viewerStartWithSelection: value));
  }

  Future<void> setViewerOpenAnnotationsOnStart(bool value) {
    return _apply(_settings.copyWith(viewerOpenAnnotationsOnStart: value));
  }

  Future<void> setViewerHighlightColor(ViewerHighlightColor color) {
    return _apply(_settings.copyWith(viewerHighlightColor: color));
  }

  Future<void> setViewerChooseColorBeforeMarking(bool value) {
    return _apply(_settings.copyWith(viewerChooseColorBeforeMarking: value));
  }

  /// Ajusta o quanto a roda do mouse rola por evento (0.1 a 1.0, passo 0.1).
  Future<void> setViewerMouseScrollAmount(double value) {
    if (!value.isFinite ||
        value < AppSettings.minViewerMouseScrollAmount ||
        value > AppSettings.maxViewerMouseScrollAmount) {
      return Future.value();
    }
    final rounded = (value * 10).round() / 10;
    return _apply(_settings.copyWith(viewerMouseScrollAmount: rounded));
  }

  Future<void> setViewerContextMenuPosition(
    ViewerContextMenuPosition position,
  ) {
    return _apply(_settings.copyWith(viewerContextMenuPosition: position));
  }

  Future<void> setTransparencyUseGlobal(bool value) {
    return _apply(_settings.copyWith(transparencyUseGlobal: value));
  }

  /// Ajusta a transparência global (0% a 90%, passo de 5%).
  Future<void> setGlobalTransparency(double value) {
    final rounded = _normalizeTransparency(value);
    if (rounded == null) return Future.value();
    return _apply(_settings.copyWith(globalTransparency: rounded));
  }

  /// Ajusta a transparência local de um componente (0% a 90%, passo de 5%).
  Future<void> setComponentTransparency(
    TransparentComponent component,
    double value,
  ) {
    final rounded = _normalizeTransparency(value);
    if (rounded == null) return Future.value();
    return _apply(
      _settings.copyWith(
        componentTransparency: {
          ..._settings.componentTransparency,
          component: rounded,
        },
      ),
    );
  }

  Future<void> setBlurUseGlobal(bool value) {
    return _apply(_settings.copyWith(blurUseGlobal: value));
  }

  /// Ajusta o desfoque global (0 a 32 px, passo de 1 px).
  Future<void> setGlobalBlur(double value) {
    final rounded = _normalizeBlur(value);
    if (rounded == null) return Future.value();
    return _apply(_settings.copyWith(globalBlur: rounded));
  }

  /// Ajusta o desfoque local de um componente (0 a 32 px, passo de 1 px).
  Future<void> setComponentBlur(TransparentComponent component, double value) {
    final rounded = _normalizeBlur(value);
    if (rounded == null) return Future.value();
    return _apply(
      _settings.copyWith(
        componentBlur: {..._settings.componentBlur, component: rounded},
      ),
    );
  }

  /// Valida o intervalo e arredonda para o passo de 5%; nulo se inválido.
  double? _normalizeTransparency(double value) {
    if (!value.isFinite ||
        value < AppSettings.minTransparency ||
        value > AppSettings.maxTransparency) {
      return null;
    }
    // Divide em vez de multiplicar pelo passo para evitar ruído de ponto
    // flutuante (ex.: 3 * 0.05 != 0.15).
    return (value * 20).round() / 20;
  }

  /// Valida o intervalo e arredonda para o passo de 1 px; nulo se inválido.
  double? _normalizeBlur(double value) {
    if (!value.isFinite ||
        value < AppSettings.minBlur ||
        value > AppSettings.maxBlur) {
      return null;
    }
    return (value / AppSettings.blurStep).round() * AppSettings.blurStep;
  }

  Future<void> setDebugEnabled(bool value) {
    return _apply(_settings.copyWith(debugEnabled: value));
  }

  Future<void> setDebugRefreshIntervalMs(int value) {
    if (!AppSettings.debugRefreshIntervalOptions.contains(value)) {
      return Future.value();
    }
    return _apply(_settings.copyWith(debugRefreshIntervalMs: value));
  }

  Future<void> setDebugShowFps(bool value) {
    return _apply(_settings.copyWith(debugShowFps: value));
  }

  Future<void> setDebugShowPageLoad(bool value) {
    return _apply(_settings.copyWith(debugShowPageLoad: value));
  }

  Future<void> setDebugShowMemory(bool value) {
    return _apply(_settings.copyWith(debugShowMemory: value));
  }

  Future<void> setDebugShowStorage(bool value) {
    return _apply(_settings.copyWith(debugShowStorage: value));
  }

  /// Volta todas as preferências para o padrão de fábrica e persiste.
  Future<void> reset() => _apply(const AppSettings());

  Future<void> _apply(AppSettings next) async {
    if (next == _settings) return;
    _settings = next;
    _notify();
    await (_loadFuture ?? Future<void>.value());
    await _enqueue(() => _repository.save(next));
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final next = _writes.then((_) async {
      try {
        await action();
      } catch (error) {
        debugPrint('Falha ao salvar configurações: $error');
      }
    });
    _writes = next;
    return next;
  }

  /// Aguarda as gravações enfileiradas.
  Future<void> flush() => _writes;

  /// Aguarda as gravações e fecha o repositório.
  Future<void> close() async {
    await _writes;
    try {
      await _repository.close();
    } catch (error) {
      debugPrint('Falha ao fechar repositório de configurações: $error');
    }
  }

  void _notify() {
    if (_isDisposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    unawaited(close());
    super.dispose();
  }
}
