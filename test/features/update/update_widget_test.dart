import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/app/app.dart';
import 'package:detium/features/history/data/in_memory_history_repository.dart';
import 'package:detium/features/history/domain/reading_history.dart';
import 'package:detium/features/settings/domain/app_settings.dart';
import 'package:detium/features/settings/domain/settings_controller.dart';
import 'package:detium/features/settings/domain/settings_repository.dart';
import 'package:detium/features/settings/presentation/settings_page.dart';
import 'package:detium/features/update/domain/app_release.dart';
import 'package:detium/features/update/domain/update_controller.dart';
import 'package:detium/features/update/domain/update_platform.dart';
import 'package:detium/features/update/presentation/update_dialog.dart';

class _FakePlatform extends UpdatePlatform {
  var notifications = 0;

  @override
  bool matches(String assetName) => assetName == 'Detium-0.8.0.bin';

  @override
  Future<Directory> downloadDirectory() async => Directory.systemTemp;

  @override
  Future<UpdateInstallResult> install(
    File file,
    AppRelease release, {
    void Function(String message)? onStatus,
  }) async => const UpdateInstallResult.started();

  @override
  Future<void> showNotification(AppRelease release) async {
    notifications++;
  }
}

class _MemorySettingsRepository implements SettingsRepository {
  @override
  Future<AppSettings?> load() async => null;

  @override
  Future<void> save(AppSettings settings) async {}

  @override
  Future<void> close() async {}
}

final _release = AppRelease(
  tagName: 'v0.8.0',
  notes: 'Notas da nova versão',
  pageUrl: 'https://github.com/Deteriorando/Detium/releases/tag/v0.8.0',
  assets: <ReleaseAsset>[
    ReleaseAsset(
      name: 'Detium-0.8.0.bin',
      downloadUrl: 'https://example.invalid/Detium-0.8.0.bin',
      size: 3,
      digest: 'sha256:${'0' * 64}',
    ),
  ],
);

UpdateController _controller({Future<AppRelease> Function()? fetchLatest}) {
  return UpdateController(
    platform: _FakePlatform(),
    fetchLatest: fetchLatest ?? () async => _release,
    download: ({
      required asset,
      required directory,
      required isCancelled,
      required onProgress,
    }) async => File('/tmp/nao-usado'),
    loadCurrentVersion: () async => '0.7.0',
  );
}

void main() {
  testWidgets('diálogo mostra versão, notas e botões', (tester) async {
    final controller = _controller();
    addTearDown(controller.dispose);
    await controller.checkForUpdates(manual: false);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: UpdateDialog(controller: controller)),
      ),
    );
    await tester.pump();

    expect(find.text('Atualização disponível'), findsOneWidget);
    expect(find.textContaining('0.8.0'), findsWidgets);
    expect(find.text('Notas da nova versão'), findsOneWidget);
    expect(find.text('Depois'), findsOneWidget);
    expect(find.text('Atualizar'), findsOneWidget);
  });

  testWidgets('DetiumApp abre o diálogo ao encontrar release mais nova', (
    tester,
  ) async {
    final history = ReadingHistory(
      repository: InMemoryReadingHistoryRepository(),
    );
    addTearDown(history.dispose);
    final controller = _controller();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      DetiumApp(history: history, updateController: controller),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('update-dialog')), findsOneWidget);
    expect(find.text('Notas da nova versão'), findsOneWidget);
    expect(find.text('Depois'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('update-later')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('update-dialog')), findsNothing);
  });

  testWidgets('configurações sem escopo de atualização não mostra o botão', (
    tester,
  ) async {
    final settings = SettingsController(
      repository: _MemorySettingsRepository(),
    );
    addTearDown(settings.dispose);
    await settings.load();

    await tester.pumpWidget(
      MaterialApp(home: SettingsPage(controller: settings)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('check-for-updates')), findsNothing);
  });

  testWidgets('configurações mostra versão atual e verifica manualmente', (
    tester,
  ) async {
    final settings = SettingsController(
      repository: _MemorySettingsRepository(),
    );
    addTearDown(settings.dispose);
    await settings.load();
    final controller = _controller(
      fetchLatest: () async => throw const HttpException('rede indisponível'),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      UpdateScope(
        controller: controller,
        child: MaterialApp(home: SettingsPage(controller: settings)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('check-for-updates')), findsOneWidget);
    expect(find.text('Versão atual: 0.7.0'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('check-for-updates')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('check-for-updates')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Não foi possível verificar atualizações'),
      findsOneWidget,
    );
  });
}
