import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/features/viewer/presentation/widgets/pdf_viewer_states.dart';

void main() {
  testWidgets('estado de carregamento exibe progresso', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: PdfViewerLoadingState())),
    );

    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('estado vazio com erro mostra mensagem e ação', (tester) async {
    var selections = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PdfViewerEmptyState(
            error: 'Arquivo não encontrado',
            onSelectPdf: () => selections++,
          ),
        ),
      ),
    );

    expect(find.text('Arquivo não encontrado'), findsOneWidget);
    await tester.tap(find.text('Abrir outro PDF'));
    expect(selections, 1);
  });

  testWidgets('estado vazio sem erro mostra botão de selecionar', (
    tester,
  ) async {
    var selections = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PdfViewerEmptyState(onSelectPdf: () => selections++),
        ),
      ),
    );

    expect(find.text('Selecionar arquivo PDF'), findsOneWidget);
    await tester.tap(find.text('Selecionar arquivo PDF'));
    expect(selections, 1);
  });
}
