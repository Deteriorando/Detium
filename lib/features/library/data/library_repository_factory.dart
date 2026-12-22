import '../domain/library_file_inspector.dart';
import '../domain/library_repository.dart';
import 'io_library_file_inspector.dart';
import 'sqlite_library_repository.dart';

/// Cria o repositório SQLite da biblioteca.
LibraryRepository createLibraryRepository() => SqliteLibraryRepository();

/// Cria o inspetor de arquivos usado pela biblioteca.
LibraryFileInspector createLibraryFileInspector() =>
    const IoLibraryFileInspector();
