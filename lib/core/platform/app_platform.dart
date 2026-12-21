import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;

/// Famílias de plataforma atendidas pelo Detium.
///
/// A detecção fica centralizada para que a UI e os serviços adaptativos não
/// espalhem checagens de `Platform.isAndroid`/`Platform.isLinux` pelo código.
enum AppPlatformFamily { desktop, mobile }

AppPlatformFamily? _debugOverride;

/// Substitui a família de plataforma em testes.
///
/// Passe `null` para voltar à detecção real do sistema operacional.
@visibleForTesting
void setDebugAppPlatformFamily(AppPlatformFamily? family) {
  _debugOverride = family;
}

/// Família da plataforma atual.
AppPlatformFamily get currentAppPlatformFamily {
  final override = _debugOverride;
  if (override != null) return override;
  if (Platform.isAndroid || Platform.isIOS) {
    return AppPlatformFamily.mobile;
  }
  return AppPlatformFamily.desktop;
}

/// `true` em Android e iOS.
bool get isMobilePlatform =>
    currentAppPlatformFamily == AppPlatformFamily.mobile;

/// `true` em Linux, Windows e macOS.
bool get isDesktopPlatform => !isMobilePlatform;
