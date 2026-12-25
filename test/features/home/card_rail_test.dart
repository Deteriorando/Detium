import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/core/platform/app_platform.dart';
import 'package:detium/features/home/presentation/widgets/card_rail.dart';

Widget _rail({required double width, required int count}) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          child: CardRail(
            itemCount: count,
            itemBuilder: (context, index) =>
                Center(child: Text('Cartão $index')),
          ),
        ),
      ),
    ),
  );
}

double _controlsOpacity(WidgetTester tester, String key) {
  final button = find.byKey(ValueKey(key));
  final opacity = find.ancestor(
    of: button,
    matching: find.byType(AnimatedOpacity),
  );
  return tester.widget<AnimatedOpacity>(opacity).opacity;
}

IconButton _button(WidgetTester tester, String key) {
  final button = find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(IconButton),
  );
  return tester.widget<IconButton>(button);
}

void main() {
  testWidgets('setas aparecem no hover e avançam/voltam cartões no desktop', (
    WidgetTester tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.desktop);
    addTearDown(() => setDebugAppPlatformFamily(null));

    await tester.pumpWidget(_rail(width: 460, count: 8));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('card-rail-previous')), findsOneWidget);
    expect(find.byKey(const ValueKey('card-rail-next')), findsOneWidget);
    final listRect = tester.getRect(
      find.descendant(
        of: find.byType(CardRail),
        matching: find.byType(ListView),
      ),
    );
    final previousRect = tester.getRect(
      find.byKey(const ValueKey('card-rail-previous')),
    );
    final nextRect = tester.getRect(
      find.byKey(const ValueKey('card-rail-next')),
    );
    expect(previousRect.right, lessThan(listRect.left));
    expect(nextRect.left, greaterThan(listRect.right));
    expect(_controlsOpacity(tester, 'card-rail-previous'), 0);
    expect(_controlsOpacity(tester, 'card-rail-next'), 0);

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(find.byType(CardRail)));
    await tester.pumpAndSettle();

    expect(_controlsOpacity(tester, 'card-rail-previous'), 1);
    expect(_controlsOpacity(tester, 'card-rail-next'), 1);
    expect(_button(tester, 'card-rail-previous').onPressed, isNull);
    expect(_button(tester, 'card-rail-next').onPressed, isNotNull);

    // Mover o mouse para a seta mantém os controles visíveis.
    await gesture.moveTo(
      tester.getCenter(find.byKey(const ValueKey('card-rail-next'))),
    );
    await tester.pumpAndSettle();
    expect(_controlsOpacity(tester, 'card-rail-next'), 1);

    await tester.tap(find.byKey(const ValueKey('card-rail-next')));
    await tester.pumpAndSettle();

    final list = tester.widget<ListView>(
      find.descendant(
        of: find.byType(CardRail),
        matching: find.byType(ListView),
      ),
    );
    expect(list.controller!.offset, greaterThan(0));
    expect(_button(tester, 'card-rail-previous').onPressed, isNotNull);

    await tester.tap(find.byKey(const ValueKey('card-rail-previous')));
    await tester.pumpAndSettle();
    expect(list.controller!.offset, closeTo(0, 0.5));

    await gesture.moveTo(const Offset(1, 1));
    await tester.pumpAndSettle();
    expect(_controlsOpacity(tester, 'card-rail-next'), 0);
  });

  testWidgets('no celular as setas ficam visíveis sem hover', (
    WidgetTester tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.mobile);
    addTearDown(() => setDebugAppPlatformFamily(null));

    await tester.pumpWidget(_rail(width: 320, count: 6));
    await tester.pumpAndSettle();

    final listRect = tester.getRect(
      find.descendant(
        of: find.byType(CardRail),
        matching: find.byType(ListView),
      ),
    );
    final previousRect = tester.getRect(
      find.byKey(const ValueKey('card-rail-previous')),
    );
    final nextRect = tester.getRect(
      find.byKey(const ValueKey('card-rail-next')),
    );
    expect(previousRect.right, lessThan(listRect.left));
    expect(nextRect.left, greaterThan(listRect.right));
    expect(_controlsOpacity(tester, 'card-rail-previous'), 1);
    expect(_controlsOpacity(tester, 'card-rail-next'), 1);
    expect(_button(tester, 'card-rail-next').onPressed, isNotNull);
  });

  testWidgets('não mostra setas quando todos os cartões cabem', (
    WidgetTester tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.desktop);
    addTearDown(() => setDebugAppPlatformFamily(null));

    await tester.pumpWidget(_rail(width: 1200, count: 2));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('card-rail-previous')), findsNothing);
    expect(find.byKey(const ValueKey('card-rail-next')), findsNothing);
  });
}
