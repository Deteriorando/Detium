import 'dart:io' show Platform;

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/core/platform/app_capabilities.dart';
import 'package:detium/features/discovery/data/pdf_discovery_factory.dart';

void main() {
  test('descoberta segue Android, Linux e Windows', () {
    final expected =
        Platform.isAndroid || Platform.isLinux || Platform.isWindows;

    expect(supportsPdfDiscovery, expected);
    expect(createPdfDiscovery() != null, expected);
  });
}
