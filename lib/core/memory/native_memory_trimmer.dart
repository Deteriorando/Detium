import 'dart:ffi';
import 'dart:io';

typedef _MallocTrimNative = Int32 Function(IntPtr);
typedef _MallocTrimDart = int Function(int);

/// Devolve ao sistema operacional páginas livres do alocador nativo.
///
/// No Linux (glibc), buffers grandes e temporários (imagens rasterizadas,
/// fontes, texto) podem continuar contando no RSS nas arenas do `malloc`
/// mesmo depois de liberados pelo Dart/PDFium. Depois de descartar o
/// documento chamamos `malloc_trim(0)` para devolver essas páginas ao SO.
///
/// Em outras plataformas ou alocadores o símbolo pode não existir; nesse caso
/// a chamada é um no-op silencioso.
class NativeMemoryTrimmer {
  NativeMemoryTrimmer._();

  static bool _lookedUp = false;
  static _MallocTrimDart? _mallocTrim;

  /// `true` quando a plataforma pode expor `malloc_trim` (Linux/glibc).
  static bool get isSupported => Platform.isLinux;

  /// Tenta devolver memória livre do heap nativo ao sistema operacional.
  ///
  /// Retorna `true` quando `malloc_trim` foi encontrado e executado.
  static bool trim() {
    if (!Platform.isLinux) return false;
    if (!_lookedUp) {
      _lookedUp = true;
      try {
        _mallocTrim = DynamicLibrary.process()
            .lookupFunction<_MallocTrimNative, _MallocTrimDart>(
              'malloc_trim',
            );
      } catch (_) {
        _mallocTrim = null;
      }
    }
    final mallocTrim = _mallocTrim;
    if (mallocTrim == null) return false;
    try {
      mallocTrim(0);
      return true;
    } catch (_) {
      return false;
    }
  }
}
