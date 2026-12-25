import 'package:flutter/foundation.dart';

import 'drawing_stroke.dart';
import 'drawings_repository.dart';

/// Ferramentas da barra de desenho. Novas ferramentas entram aqui.
enum DrawingTool { pen, eraser }

/// Estado da ferramenta de desenho e os traços salvos.
class DrawingController extends ChangeNotifier {
  DrawingController({required this._repository});

  static const colors = [
    0xFF111111,
    0xFFE53935,
    0xFF1E88E5,
    0xFF43A047,
    0xFFFDD835,
  ];

  /// Espessuras em unidades do PDF.
  static const widths = [1.5, 3.0, 6.0];

  /// Raio da borracha na tela, em pixels.
  static const minEraserRadius = 4.0;
  static const maxEraserRadius = 40.0;

  static const _historyLimit = 50;

  final DrawingsRepository _repository;
  final List<DrawingStroke> _strokes = [];
  final List<List<DrawingStroke>> _history = [];
  List<DrawingStroke>? _beforeErase;
  Future<void>? _loading;
  Future<void> _writes = Future<void>.value();
  bool _disposed = false;

  DrawingTool _tool = DrawingTool.pen;
  int _color = colors.first;
  double _width = widths[1];
  double _eraserRadius = 14;

  DrawingTool get tool => _tool;
  int get color => _color;
  double get width => _width;
  double get eraserRadius => _eraserRadius;
  bool get canUndo => _history.isNotEmpty;

  Iterable<DrawingStroke> forDocument(String path) =>
      _strokes.where((stroke) => stroke.documentPath == path);

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      // Traços feitos durante a leitura continuam por cima dos antigos.
      _strokes.insertAll(0, await _repository.loadAll());
    } catch (error) {
      debugPrint('Falha ao carregar desenhos: $error');
    }
    _notify();
  }

  void selectTool(DrawingTool tool) {
    _tool = tool;
    _notify();
  }

  void selectColor(int color) {
    _color = color;
    _tool = DrawingTool.pen;
    _notify();
  }

  void selectWidth(double width) {
    _width = width;
    _notify();
  }

  void selectEraserRadius(double radius) {
    _eraserRadius = radius.clamp(minEraserRadius, maxEraserRadius);
    _notify();
  }

  Future<void> add(DrawingStroke stroke) {
    _remember(List.of(_strokes));
    _strokes.add(stroke);
    return _commit();
  }

  /// Apaga o que estiver dentro do círculo. Chame [endErase] ao soltar, para
  /// que o gesto todo vire um único passo de desfazer.
  void eraseAt(String path, int page, DrawingPoint point, double radius) {
    final before = List.of(_strokes);
    var changed = false;
    for (var i = _strokes.length - 1; i >= 0; i--) {
      final stroke = _strokes[i];
      if (stroke.documentPath != path || stroke.page != page) continue;
      final rest = stroke.erase(point, radius);
      if (rest.length == 1 && identical(rest.single, stroke)) continue;
      _strokes.replaceRange(i, i + 1, rest);
      changed = true;
    }
    if (!changed) return;
    _beforeErase ??= before;
    _notify();
  }

  Future<void> endErase() {
    final before = _beforeErase;
    if (before == null) return _writes;
    _beforeErase = null;
    _remember(before);
    return _commit();
  }

  Future<void> clearPage(String path, int page) {
    bool onPage(DrawingStroke s) => s.documentPath == path && s.page == page;
    if (!_strokes.any(onPage)) return _writes;
    _remember(List.of(_strokes));
    _strokes.removeWhere(onPage);
    return _commit();
  }

  Future<void> undo() {
    if (_history.isEmpty) return _writes;
    final previous = _history.removeLast();
    _strokes
      ..clear()
      ..addAll(previous);
    return _commit();
  }

  void _remember(List<DrawingStroke> snapshot) {
    _history.add(snapshot);
    if (_history.length > _historyLimit) _history.removeAt(0);
  }

  Future<void> _commit() {
    _notify();
    return _writes = _writes.then((_) async {
      try {
        // Sem esperar a leitura, a gravação apagaria o que já estava salvo.
        await load();
        await _repository.saveAll(List.of(_strokes));
      } catch (error) {
        debugPrint('Falha ao salvar desenhos: $error');
      }
    });
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
