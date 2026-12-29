import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:detium/features/discovery/data/pdf_access.dart';

void main() {
  test('escolhe a permissão conforme a versão do Android', () {
    expect(PdfAccess.permissionForSdk(29), Permission.storage);
    expect(PdfAccess.permissionForSdk(33), Permission.manageExternalStorage);
  });

  test('funções de permissão injetadas controlam o acesso', () async {
    var granted = false;
    var requestCalls = 0;
    var openSettingsCalls = 0;
    final access = PdfAccess(
      isGranted: () async => granted,
      request: () async {
        requestCalls++;
        return granted;
      },
      androidSdkInt: () async => 33,
      openSettings: () async {
        openSettingsCalls++;
        return true;
      },
    );

    expect(await access.isGranted(), isFalse);
    expect(await access.request(), isFalse);
    expect(requestCalls, 1);

    granted = true;
    expect(await access.isGranted(), isTrue);
    expect(await access.request(), isTrue);
    expect(requestCalls, 2);
    expect(await access.openSettings(), isTrue);
    expect(openSettingsCalls, 1);
  });
}
