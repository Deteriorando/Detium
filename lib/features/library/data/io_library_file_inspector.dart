import 'dart:io';

import '../../../core/files/content_hash.dart';
import '../domain/library_file_inspector.dart';

/// Implementação de [LibraryFileInspector] usando `dart:io` e SHA-256.
class IoLibraryFileInspector implements LibraryFileInspector {
  const IoLibraryFileInspector();

  @override
  Future<LibraryFileMetadata?> inspect(String path) async {
    try {
      final file = File(path);
      final stat = await file.stat();
      if (stat.type != FileSystemEntityType.file) return null;
      return LibraryFileMetadata(size: stat.size, modifiedAt: stat.modified);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> hash(String path) => hashFile(path);
}
