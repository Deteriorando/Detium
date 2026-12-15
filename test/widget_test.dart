import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/app/app.dart';
import 'package:detium/features/viewer/domain/pdf_engine.dart';
import 'package:detium/features/viewer/domain/pdf_tool.dart';
import 'package:detium/features/viewer/presentation/pdf_engine_provider.dart';
import 'package:detium/features/viewer/presentation/widgets/floating_toolbar.dart';

void main() {
  testWidgets('Mostra o estado inicial sem PDF aberto', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const DetiumApp());

    expect(find.text('Detium'), findsOneWidget);
    expect(find.text('Selecionar arquivo PDF'), findsOneWidget);
  });

  testWidgets('Barra flutuante reflete o estado da engine', (
    WidgetTester tester,
  ) async {
    final engine = PdfEngine();
    addTearDown(engine.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PdfEngineProvider(
            engine: engine,
            child: const FloatingToolbar(),
          ),
        ),
      ),
    );

    expect(find.text('100%'), findsOneWidget);
    expect(find.text('– / –'), findsOneWidget);
    expect(find.byIcon(Icons.pan_tool_outlined), findsOneWidget);
    expect(find.byIcon(Icons.text_fields), findsOneWidget);

    await tester.tap(find.byIcon(Icons.text_fields));
    await tester.pump();

    expect(engine.tool, PdfTool.selection);
    expect(engine.isSelection, isTrue);
  });
}
