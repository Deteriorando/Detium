import 'package:material_ui/material_ui.dart';

/// Folha inferior do painel no celular, igual nas anotações e nas marcações.
///
/// O fundo é sempre opaco e tocar fora fecha o painel.
class MobilePanelSheet extends StatelessWidget {
  const MobilePanelSheet({
    super.key,
    required this.barrierKey,
    required this.sheetKey,
    required this.heightFactor,
    required this.onClose,
    required this.child,
  });

  final Key barrierKey;
  final Key sheetKey;
  final double heightFactor;
  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                key: barrierKey,
                behavior: HitTestBehavior.opaque,
                onTap: onClose,
                child: ColoredBox(color: Colors.black.withValues(alpha: 0.25)),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: constraints.maxHeight * heightFactor,
              child: Material(
                key: sheetKey,
                elevation: 16,
                color: theme.colorScheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                clipBehavior: Clip.antiAlias,
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 28,
                        child: Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.outlineVariant,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                      Expanded(child: child),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
