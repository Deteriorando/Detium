// ignore_for_file: no_leading_underscores_for_local_identifiers

import 'package:material_ui/material_ui.dart';
import 'package:detium/render/pdf_engine.dart';
import 'package:detium/render/pdf_render_view.dart';
import 'package:detium/tools/toolbar/floating_toolbar.dart';
import 'package:detium/providers/pdf_engine_provider.dart'; // Importa o teu provider

class PdfViewerPage extends StatefulWidget {
  const PdfViewerPage({super.key});

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  final PdfEngine pdfEngine = PdfEngine();

  @override
  void dispose() {
    pdfEngine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PdfEngineProvider(
      engine: pdfEngine,
      child: Builder(
        builder: (context) {
          // Obtém a engine diretamente do contexto
          final engine = PdfEngineProvider.of(context);

          final _appBar = AppBar(
            title: Text(engine.archiveName ?? "Detium"),
            backgroundColor: Colors.blue,
            actions: [
              IconButton(
                icon: const Icon(Icons.folder_open),
                onPressed: engine.selectAndLoad,
                tooltip: 'Abrir PDF',
              ),
            ],
          );

          final floatingToolbar = Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: const FloatingToolbar(),
            ),
          );

          return Scaffold(
            appBar: _appBar,
            body: Stack(
              children: [
                Positioned.fill(child: PdfRenderView(engine: engine)),
                // Exibe a barra apenas quando houver um PDF
                if (engine.hasDocument) floatingToolbar,
              ],
            ),
          );
        },
      ),
    );
  }
}