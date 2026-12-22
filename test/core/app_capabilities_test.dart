import 'dart:io' show Platform;

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/core/platform/app_capabilities.dart';
import 'package:detium/core/platform/app_platform.dart';
import 'package:detium/features/discovery/data/pdf_discovery_factory.dart';

void main() {
  test('descoberta fica desativada no mobile e segue a plataforma desktop', () {
    addTearDown(() => setDebugAppPlatformFamily(null));

    setDebugAppPlatformFamily(AppPlatformFamily.mobile);
    expect(supportsPdfDiscovery, isFalse);
    expect(createPdfDiscovery(), isNull);

    setDebugAppPlatformFamily(AppPlatformFamily.desktop);
    final expectedDesktop = Platform.isLinux || Platform.isWindows;
    expect(supportsPdfDiscovery, expectedDesktop);
    expect(createPdfDiscovery() != null, expectedDesktop);
  });
}
