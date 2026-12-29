import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../settings/domain/settings_controller.dart';
import '../data/pdf_access.dart';
import 'pdf_discovery.dart';
import 'pdf_discovery_controller.dart';

/// Decide quando pesquisar PDFs, conforme a preferência e a permissão.
class PdfSearchCoordinator extends ChangeNotifier {
  PdfSearchCoordinator({
    required this.settings,
    required this.discovery,
    required this.isAndroid,
    this.access = const PdfAccess(),
  }) {
    settings.addListener(_onSettingsChanged);
    _onSettingsChanged();
  }

  static const List<DiscoveryDirectory> androidDirectories = [
    DiscoveryDirectory(path: '/storage/emulated/0', recursive: true),
  ];

  final SettingsController settings;
  final PdfDiscoveryController discovery;
  final PdfAccess access;
  final bool isAndroid;

  bool? _wasEnabled;
  bool _permissionMissing = false;
  bool _isDisposed = false;
  int? _automaticRunId;

  bool get enabled => settings.settings.autoPdfSearchEnabled;

  /// Recurso ativado no Android, mas sem permissão de acesso.
  bool get permissionMissing => _permissionMissing;

  /// Ativa o recurso. Retorna `false` se a permissão for negada.
  Future<bool> enable() async {
    final granted = !isAndroid || await _safely(access.request);
    if (_isDisposed) return false;
    _setPermissionMissing(!granted);
    await settings.setAutoPdfSearchEnabled(granted);
    return granted;
  }

  Future<void> disable() => settings.setAutoPdfSearchEnabled(false);

  /// Pede novamente a permissão revogada e pesquisa se for concedida.
  Future<void> restoreAccess() async {
    final granted = await _safely(access.request);
    if (_isDisposed) return;
    _setPermissionMissing(!granted);
    if (granted) await search();
  }

  /// Abre as configurações do sistema para reativar a permissão manualmente.
  Future<void> openSystemSettings() async {
    try {
      await access.openSettings();
    } catch (error) {
      debugPrint('Falha ao abrir configurações do Android: $error');
    }
  }

  /// Pesquisa agora. No Android exige o recurso ativado e a permissão.
  Future<void> search({bool automatic = false}) async {
    if (isAndroid) {
      if (!enabled) return;
      final granted = await _safely(access.isGranted);
      if (_isDisposed) return;
      _setPermissionMissing(!granted);
      if (!granted) return;
    }
    // Pode ter sido desativado durante a espera.
    if (_isDisposed || ((automatic || isAndroid) && !enabled)) return;
    final directories = isAndroid
        ? androidDirectories
        : settings.settings.discoveryDirectories;
    if (directories.isEmpty) return;
    final run = discovery.search(directories);
    _automaticRunId = automatic ? discovery.runId : null;
    await run;
  }

  void _onSettingsChanged() {
    if (settings.isLoading || enabled == _wasEnabled) return;
    final previous = _wasEnabled;
    _wasEnabled = enabled;
    if (enabled) {
      unawaited(search(automatic: true));
    } else if (previous == true) {
      _setPermissionMissing(false);
      if (isAndroid) {
        discovery.clear();
      } else if (_automaticRunId == discovery.runId) {
        discovery.cancel();
      }
    }
  }

  Future<bool> _safely(Future<bool> Function() action) async {
    try {
      return await action();
    } catch (error) {
      debugPrint('Falha ao consultar a permissão de arquivos: $error');
      return false;
    }
  }

  void _setPermissionMissing(bool value) {
    if (_isDisposed || value == _permissionMissing) return;
    _permissionMissing = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    settings.removeListener(_onSettingsChanged);
    super.dispose();
  }
}
