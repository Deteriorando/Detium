import 'dart:io';

/// SHA-256 incremental, usado para comparar o conteúdo de PDFs apenas quando
/// os metadados (tamanho e data de modificação) já coincidem.
class Sha256 {
  static const int _mask = 0xFFFFFFFF;
  static const List<int> _k = [
    0x428a2f98,
    0x71374491,
    0xb5c0fbcf,
    0xe9b5dba5,
    0x3956c25b,
    0x59f111f1,
    0x923f82a4,
    0xab1c5ed5,
    0xd807aa98,
    0x12835b01,
    0x243185be,
    0x550c7dc3,
    0x72be5d74,
    0x80deb1fe,
    0x9bdc06a7,
    0xc19bf174,
    0xe49b69c1,
    0xefbe4786,
    0x0fc19dc6,
    0x240ca1cc,
    0x2de92c6f,
    0x4a7484aa,
    0x5cb0a9dc,
    0x76f988da,
    0x983e5152,
    0xa831c66d,
    0xb00327c8,
    0xbf597fc7,
    0xc6e00bf3,
    0xd5a79147,
    0x06ca6351,
    0x14292967,
    0x27b70a85,
    0x2e1b2138,
    0x4d2c6dfc,
    0x53380d13,
    0x650a7354,
    0x766a0abb,
    0x81c2c92e,
    0x92722c85,
    0xa2bfe8a1,
    0xa81a664b,
    0xc24b8b70,
    0xc76c51a3,
    0xd192e819,
    0xd6990624,
    0xf40e3585,
    0x106aa070,
    0x19a4c116,
    0x1e376c08,
    0x2748774c,
    0x34b0bcb5,
    0x391c0cb3,
    0x4ed8aa4a,
    0x5b9cca4f,
    0x682e6ff3,
    0x748f82ee,
    0x78a5636f,
    0x84c87814,
    0x8cc70208,
    0x90befffa,
    0xa4506ceb,
    0xbef9a3f7,
    0xc67178f2,
  ];

  final List<int> _h = [
    0x6a09e667,
    0xbb67ae85,
    0x3c6ef372,
    0xa54ff53a,
    0x510e527f,
    0x9b05688c,
    0x1f83d9ab,
    0x5be0cd19,
  ];
  final List<int> _pending = <int>[];
  final List<int> _w = List<int>.filled(64, 0);
  int _lengthBytes = 0;
  bool _closed = false;

  /// Alimenta o digest com mais bytes do conteúdo.
  void add(List<int> bytes) {
    if (_closed) throw StateError('Sha256 já finalizado.');
    for (final byte in bytes) {
      _pending.add(byte & 0xFF);
      _lengthBytes++;
      if (_pending.length == 64) {
        _compress(_pending);
        _pending.clear();
      }
    }
  }

  /// Finaliza o digest e devolve o hexadecimal em minúsculas.
  String close() {
    if (_closed) throw StateError('Sha256 já finalizado.');
    _closed = true;
    final bitLength = _lengthBytes * 8;
    _pending.add(0x80);
    while (_pending.length % 64 != 56) {
      _pending.add(0);
    }
    for (var shift = 56; shift >= 0; shift -= 8) {
      _pending.add((bitLength >> shift) & 0xFF);
    }
    for (var offset = 0; offset < _pending.length; offset += 64) {
      _compress(_pending.sublist(offset, offset + 64));
    }
    return _h.map((value) => value.toRadixString(16).padLeft(8, '0')).join();
  }

  void _compress(List<int> block) {
    for (var i = 0; i < 16; i++) {
      final j = i * 4;
      _w[i] =
          (block[j] << 24) |
          (block[j + 1] << 16) |
          (block[j + 2] << 8) |
          block[j + 3];
    }
    for (var i = 16; i < 64; i++) {
      final x = _w[i - 15];
      final y = _w[i - 2];
      final s0 = _rotr(x, 7) ^ _rotr(x, 18) ^ (x >>> 3);
      final s1 = _rotr(y, 17) ^ _rotr(y, 19) ^ (y >>> 10);
      _w[i] = (_w[i - 16] + s0 + _w[i - 7] + s1) & _mask;
    }

    var a = _h[0];
    var b = _h[1];
    var c = _h[2];
    var d = _h[3];
    var e = _h[4];
    var f = _h[5];
    var g = _h[6];
    var h = _h[7];

    for (var i = 0; i < 64; i++) {
      final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
      final ch = (e & f) ^ ((~e & _mask) & g);
      final temp1 = (h + s1 + ch + _k[i] + _w[i]) & _mask;
      final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final temp2 = (s0 + maj) & _mask;
      h = g;
      g = f;
      f = e;
      e = (d + temp1) & _mask;
      d = c;
      c = b;
      b = a;
      a = (temp1 + temp2) & _mask;
    }

    _h[0] = (_h[0] + a) & _mask;
    _h[1] = (_h[1] + b) & _mask;
    _h[2] = (_h[2] + c) & _mask;
    _h[3] = (_h[3] + d) & _mask;
    _h[4] = (_h[4] + e) & _mask;
    _h[5] = (_h[5] + f) & _mask;
    _h[6] = (_h[6] + g) & _mask;
    _h[7] = (_h[7] + h) & _mask;
  }

  static int _rotr(int value, int shift) {
    return ((value >>> shift) | (value << (32 - shift))) & _mask;
  }
}

/// Calcula o SHA-256 de [bytes].
String sha256Hex(List<int> bytes) {
  final digest = Sha256()..add(bytes);
  return digest.close();
}

/// Calcula o SHA-256 de um arquivo em blocos; devolve `null` se não puder ler.
Future<String?> hashFile(String path) async {
  RandomAccessFile? handle;
  try {
    final file = File(path);
    if (!await file.exists()) return null;
    handle = await file.open();
    final digest = Sha256();
    while (true) {
      final chunk = await handle.read(64 * 1024);
      if (chunk.isEmpty) break;
      digest.add(chunk);
    }
    return digest.close();
  } catch (_) {
    return null;
  } finally {
    try {
      await handle?.close();
    } catch (_) {}
  }
}
