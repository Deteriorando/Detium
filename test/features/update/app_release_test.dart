import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/update/domain/app_release.dart';

void main() {
  group('comparação de versões', () {
    test('compara componentes numéricos e ignora prefixo e build', () {
      expect(isNewerVersion('v0.8.0', '0.7.0'), isTrue);
      expect(isNewerVersion('0.10.0', '0.9.9'), isTrue);
      expect(isNewerVersion('v1.0.0+12', '1.0.0+7'), isFalse);
      expect(isNewerVersion('0.7.0', '0.7.0'), isFalse);
      expect(isNewerVersion('0.6.9', '0.7.0'), isFalse);
      expect(compareVersions('1.2', '1.2.0'), 0);
      expect(compareVersions('1.2.0', '1.2.1'), lessThan(0));
      expect(compareVersions('2.0.0', '1.99.99'), greaterThan(0));
    });
  });

  group('AppRelease', () {
    test('lê notas, página, arquivos e digest SHA-256', () {
      final release = AppRelease.fromJson(<String, dynamic>{
        'tag_name': 'v0.8.0',
        'body': 'Notas da versão',
        'html_url':
            'https://github.com/Deteriorando/Detium/releases/tag/v0.8.0',
        'assets': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'Detium-0.8.0.apk',
            'browser_download_url': 'https://example.invalid/Detium-0.8.0.apk',
            'size': 1234,
            'digest': 'sha256:${'a' * 64}',
          },
          <String, dynamic>{
            'name': 'Detium-0.8.0-x86_64.AppImage',
            'browser_download_url':
                'https://example.invalid/Detium-0.8.0-x86_64.AppImage',
            'size': 5678,
          },
        ],
      });

      expect(release.version, '0.8.0');
      expect(release.notes, 'Notas da versão');
      expect(release.pageUrl, contains('/releases/tag/v0.8.0'));
      expect(release.assets, hasLength(2));

      final apk = release.assetFor((name) => name.endsWith('.apk'));
      expect(apk, isNotNull);
      expect(apk!.size, 1234);
      expect(apk.expectedSha256, 'a' * 64);

      final appImage = release.assetFor((name) => name.endsWith('.AppImage'));
      expect(appImage, isNotNull);
      expect(appImage!.expectedSha256, isNull);
    });

    test('rejeita digest ausente, malformado ou com outro algoritmo', () {
      const base = ReleaseAsset(
        name: 'Detium-0.8.0.apk',
        downloadUrl: 'https://example.invalid/Detium-0.8.0.apk',
        size: 10,
      );
      expect(base.expectedSha256, isNull);
      expect(
        const ReleaseAsset(
          name: 'a',
          downloadUrl: 'https://example.invalid/a',
          size: 1,
          digest: 'md5:abc',
        ).expectedSha256,
        isNull,
      );
      expect(
        const ReleaseAsset(
          name: 'a',
          downloadUrl: 'https://example.invalid/a',
          size: 1,
          digest: 'sha256:xyz',
        ).expectedSha256,
        isNull,
      );
      expect(
        ReleaseAsset(
          name: 'a',
          downloadUrl: 'https://example.invalid/a',
          size: 1,
          digest: 'SHA256:${'A' * 64}',
        ).expectedSha256,
        'a' * 64,
      );
    });
  });
}
