import 'package:flutter_test/flutter_test.dart';

import 'package:detium/core/files/content_hash.dart';
import 'package:detium/core/files/file_path_identity.dart';

void main() {
  test('SHA-256 confere vetores conhecidos', () {
    expect(
      sha256Hex('abc'.codeUnits),
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
    expect(
      sha256Hex(''.codeUnits),
      'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
    );
    expect(
      sha256Hex('The quick brown fox jumps over the lazy dog'.codeUnits),
      'd7a8fbb307d7809469ca9abcb0082e4f8d5651e46d3cdb762d02d0bf37c9e592',
    );
  });

  test('normalização de caminho respeita POSIX e Windows', () {
    expect(
      normalizeFilePath('/tmp/dir/../livro.pdf', windowsStyle: false),
      '/tmp/livro.pdf',
    );
    expect(
      normalizeFilePath(
        r'C:\Users\User\Documents\..\Documents\Livro.PDF',
        windowsStyle: true,
      ),
      r'c:\users\user\documents\livro.pdf',
    );
    expect(
      normalizeFilePath('C:/Users/User/Livro.pdf', windowsStyle: true),
      r'c:\users\user\livro.pdf',
    );
    expect(fileNameOfPath(r'C:\dir\Livro.pdf'), 'Livro.pdf');
    expect(fileNameOfPath('/dir/Livro.pdf'), 'Livro.pdf');
  });
}
