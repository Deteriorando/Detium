import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/core/platform/app_platform.dart';
import 'package:detium/features/settings/domain/app_information.dart';
import 'package:detium/features/settings/presentation/widgets/general_settings/app_information_settings.dart';

void main() {
  test('template do Sobre substitui as variáveis disponíveis', () {
    final text = AppInformation.render(version: '1.2.3', platform: 'Desktop');

    expect(text, contains(AppInformation.appName));
    expect(text, contains('1.2.3'));
    expect(text, contains(AppInformation.creator));
    expect(text, contains('Desktop'));
    expect(text, isNot(contains('{{')));
  });

  testWidgets(
    'seção Sobre exibe versão, criador e texto preenchido no mobile',
    (tester) async {
      setDebugAppPlatformFamily(AppPlatformFamily.mobile);
      addTearDown(() => setDebugAppPlatformFamily(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AppInformationSettings(loadVersion: () async => '1.2.3'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sobre o aplicativo'), findsOneWidget);
      expect(find.byKey(const ValueKey('about-version')), findsOneWidget);
      expect(find.text('1.2.3'), findsOneWidget);
      expect(find.byKey(const ValueKey('about-creator')), findsOneWidget);
      expect(find.text('Criado por'), findsOneWidget);
      expect(find.text(AppInformation.creator), findsOneWidget);

      final text = tester
          .widget<SelectableText>(find.byKey(const ValueKey('about-text')))
          .data!;
      expect(text, contains(AppInformation.appName));
      expect(text, contains('1.2.3'));
      expect(text, contains(AppInformation.creator));
      expect(text, contains('Mobile'));
      expect(text, isNot(contains('{{')));
    },
  );

  testWidgets('seção Sobre usa o texto padrão quando a versão não é lida', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AppInformationSettings(loadVersion: () async => null),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppInformation.fallbackVersion), findsOneWidget);
  });
}
