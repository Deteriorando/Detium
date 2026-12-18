import 'package:material_ui/material_ui.dart';

/// Indicador exibido enquanto um documento PDF é carregado.
class PdfViewerLoadingState extends StatelessWidget {
  const PdfViewerLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: LinearProgressIndicator());
  }
}

/// Estado vazio/erro exibido quando não há documento para renderizar.
class PdfViewerEmptyState extends StatelessWidget {
  const PdfViewerEmptyState({
    super.key,
    required this.onSelectPdf,
    this.error,
  });

  final VoidCallback onSelectPdf;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    if (error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(error, textAlign: TextAlign.center),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onSelectPdf,
              icon: const Icon(Icons.folder_open),
              label: const Text("Abrir outro PDF"),
            ),
          ],
        ),
      );
    }
    return Center(
      child: ElevatedButton.icon(
        onPressed: onSelectPdf,
        icon: const Icon(Icons.picture_as_pdf),
        label: const Text("Selecionar arquivo PDF"),
      ),
    );
  }
}
