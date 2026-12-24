import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/features/viewer/presentation/widgets/toolbar_button.dart';

void main() {
  testWidgets('a ferramenta selecionada usa a cor de destaque do app', (
    tester,
  ) async {
    final colors = ColorScheme.fromSeed(seedColor: Colors.green);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(colorScheme: colors),
        home: Scaffold(
          body: ToolbarButton(
            icon: Icons.text_fields,
            tooltip: 'Selecionar texto',
            selected: true,
            onPressed: () {},
          ),
        ),
      ),
    );

    final box = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    expect((box.decoration! as BoxDecoration).color, colors.primary);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.text_fields)).color,
      colors.onPrimary,
    );
  });
}
