import 'package:material_ui/material_ui.dart';
import 'package:detium/features/viewer/domain/pdf_engine.dart';

// Feito exclusivamente para passar o PdfEngine para os widgets filhos

class PdfEngineProvider extends InheritedNotifier<PdfEngine> {
  const PdfEngineProvider({
    super.key,
    required PdfEngine engine,
    required super.child,
  }) : super(notifier: engine);

  /// Lê a engine e registra dependência: o widget reconstrói a cada notificação.
  static PdfEngine of(BuildContext context) {
    final provider =
        context.dependOnInheritedWidgetOfExactType<PdfEngineProvider>();
    assert(provider != null, 'Nenhum PdfEngineProvider encontrado no contexto');
    return provider!.notifier!;
  }

  /// Lê a engine sem registrar dependência (para widgets que já controlam seu
  /// próprio listener, evitando rebuilds desnecessários).
  static PdfEngine read(BuildContext context) {
    final provider =
        context.getInheritedWidgetOfExactType<PdfEngineProvider>();
    assert(provider != null, 'Nenhum PdfEngineProvider encontrado no contexto');
    return provider!.notifier!;
  }
}
