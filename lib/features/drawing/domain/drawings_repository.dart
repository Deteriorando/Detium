import 'drawing_stroke.dart';

/// Persistência dos desenhos.
abstract class DrawingsRepository {
  Future<List<DrawingStroke>> loadAll();

  Future<void> saveAll(List<DrawingStroke> strokes);
}
