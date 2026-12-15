import 'package:material_ui/material_ui.dart';

import '../domain/pdf_engine.dart';
import 'pdf_engine_provider.dart';
import 'pdf_render_view.dart';
import 'widgets/floating_toolbar.dart';

class PdfViewerPage extends StatefulWidget {
  const PdfViewerPage({super.key});

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  final PdfEngine _pdfEngine = PdfEngine();

  @override
  void dispose() {
    _pdfEngine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PdfEngineProvider(
      engine: _pdfEngine,
      child: Scaffold(
        appBar: _ViewerAppBar(engine: _pdfEngine),
        body: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: PdfRenderView(engine: _pdfEngine),
              ),
            ),
            Positioned.fill(
              child: _ToolbarOverlay(engine: _pdfEngine),
            ),
          ],
        ),
      ),
      // AppBar e barra flutuante escutam a engine separadamente (ver widgets)
      // para que notificações de página/zoom não reconstruam o viewer.
    );
  }
}

/// AppBar que acompanha apenas o que muda nela: nome do arquivo e ações.
class _ViewerAppBar extends StatelessWidget implements PreferredSizeWidget {
  final PdfEngine engine;

  const _ViewerAppBar({required this.engine});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        return AppBar(
          title: Text(engine.archiveName ?? "Detium"),
          backgroundColor: Colors.blue,
          actions: [
            if (engine.hasDocument)
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: engine.clear,
                tooltip: 'Fechar PDF',
              ),
            IconButton(
              icon: const Icon(Icons.folder_open),
              onPressed: engine.selectAndLoad,
              tooltip: 'Abrir PDF',
            ),
          ],
        );
      },
    );
  }
}

/// Mostra a barra flutuante somente quando há documento aberto.
class _ToolbarOverlay extends StatelessWidget {
  final PdfEngine engine;

  const _ToolbarOverlay({required this.engine});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        if (!engine.hasDocument) return const SizedBox.shrink();
        return RepaintBoundary(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: const FloatingToolbar(),
            ),
          ),
        );
      },
    );
  }
}
