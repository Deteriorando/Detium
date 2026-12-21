import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/core/memory/native_memory_trimmer.dart';

void main() {
  test('NativeMemoryTrimmer devolve memória no Linux/glibc sem lançar', () {
    expect(NativeMemoryTrimmer.isSupported, Platform.isLinux);
    expect(NativeMemoryTrimmer.trim, returnsNormally);
    if (Platform.isLinux) {
      expect(NativeMemoryTrimmer.trim(), isTrue);
    } else {
      expect(NativeMemoryTrimmer.trim(), isFalse);
    }
  });
}
