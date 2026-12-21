import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:detium/core/database/app_database.dart';
import 'package:detium/core/platform/app_platform.dart';

void main() {
  tearDown(() {
    setDebugAppPlatformFamily(null);
  });

  test('classifica Android/iOS como mobile e desktop como desktop', () {
    setDebugAppPlatformFamily(AppPlatformFamily.mobile);
    expect(currentAppPlatformFamily, AppPlatformFamily.mobile);
    expect(isMobilePlatform, isTrue);
    expect(isDesktopPlatform, isFalse);

    setDebugAppPlatformFamily(AppPlatformFamily.desktop);
    expect(currentAppPlatformFamily, AppPlatformFamily.desktop);
    expect(isMobilePlatform, isFalse);
    expect(isDesktopPlatform, isTrue);
  });

  test('resolve fábrica nativa no mobile e FFI no desktop', () {
    setDebugAppPlatformFamily(AppPlatformFamily.mobile);
    expect(
      resolveAppDatabaseFactory(),
      same(sqflite.databaseFactorySqflitePlugin),
    );

    setDebugAppPlatformFamily(AppPlatformFamily.desktop);
    expect(resolveAppDatabaseFactory(), same(databaseFactoryFfi));
  });

  test('fábrica injetada tem prioridade sobre a plataforma', () {
    setDebugAppPlatformFamily(AppPlatformFamily.mobile);
    final override = databaseFactoryFfiNoIsolate;
    expect(
      resolveAppDatabaseFactory(databaseFactory: override),
      same(override),
    );
  });
}
