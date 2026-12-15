import 'package:material_ui/material_ui.dart';
import 'package:detium/render/pdf_engine.dart';

// Feito exclusivamente para passar o PdfEngine para os widgets filhos

class PdfEngineProvider extends InheritedNotifier<PdfEngine> {
  const PdfEngineProvider({
    super.key,
    required PdfEngine engine,
    required super.child,
  }) : super(notifier: engine);

  static PdfEngine of(BuildContext context) {
    final provider = context.dependOnInheritedWidgetOfExactType<PdfEngineProvider>();
    assert(provider != null, 'Nenhum PdfEngineProvider encontrado no contexto');
    return provider!.notifier!;
  }
}