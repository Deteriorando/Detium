import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/core/widgets/floating_message.dart';

void main() {
  testWidgets('aviso vira card flutuante animado e some com fade simples', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => showFloatingMessage(
                  context,
                  'Texto copiado.',
                  displayDuration: const Duration(milliseconds: 500),
                ),
                child: const Text('Mostrar'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Mostrar'));
    await tester.pump();

    expect(find.byType(SnackBar), findsNothing);
    expect(find.byKey(const ValueKey('floating-message-card')), findsOneWidget);
    expect(find.text('Texto copiado.'), findsOneWidget);

    final fadeFinder = find.byKey(const ValueKey('floating-message-fade'));
    await tester.pump(const Duration(milliseconds: 90));
    expect(
      tester.widget<FadeTransition>(fadeFinder).opacity.value,
      inExclusiveRange(0, 1),
    );

    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.widget<FadeTransition>(fadeFinder).opacity.value, 1);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 90));
    final fade = tester.widget<FadeTransition>(fadeFinder);
    expect(fade.opacity.value, inExclusiveRange(0, 1));

    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump();
    expect(find.byKey(const ValueKey('floating-message-card')), findsNothing);
  });

  testWidgets('um novo aviso substitui o card ativo', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                TextButton(
                  onPressed: () => showFloatingMessage(context, 'Primeiro'),
                  child: const Text('Primeiro'),
                ),
                TextButton(
                  onPressed: () => showFloatingMessage(context, 'Segundo'),
                  child: const Text('Segundo'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Primeiro'));
    await tester.pump();
    expect(find.text('Primeiro'), findsWidgets);
    expect(find.byKey(const ValueKey('floating-message-card')), findsOneWidget);

    await tester.tap(find.text('Segundo'));
    await tester.pump();

    expect(find.byKey(const ValueKey('floating-message-card')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('floating-message-card')),
        matching: find.text('Segundo'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('floating-message-card')),
        matching: find.text('Primeiro'),
      ),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('card flutuante segue as cores do tema claro e escuro', (
    tester,
  ) async {
    Future<Color?> cardColor(Brightness brightness) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.indigo,
              brightness: brightness,
            ),
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showFloatingMessage(context, 'Aviso'),
                child: const Text('Mostrar'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mostrar'));
      await tester.pump();
      return tester
          .widget<Material>(find.byKey(const ValueKey('floating-message-card')))
          .color;
    }

    final light = await cardColor(Brightness.light);
    final dark = await cardColor(Brightness.dark);

    expect(
      light,
      ColorScheme.fromSeed(
        seedColor: Colors.indigo,
        brightness: Brightness.light,
      ).surfaceContainerHigh,
    );
    expect(
      dark,
      ColorScheme.fromSeed(
        seedColor: Colors.indigo,
        brightness: Brightness.dark,
      ).surfaceContainerHigh,
    );
    expect(light, isNot(dark));
  });
}
