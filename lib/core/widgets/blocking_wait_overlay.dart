import 'package:material_ui/material_ui.dart';

/// Bloqueia toda a interface enquanto uma operação de abertura está em curso.
///
/// Cobre a página inteira (inclusive AppBar) e impede interação/toques
/// repetidos; combine com `AbsorbPointer`/`ExcludeFocus` e `PopScope` na página.
class BlockingWaitOverlay extends StatelessWidget {
  const BlockingWaitOverlay({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      children: [
        const ModalBarrier(dismissible: false, color: Color(0x80000000)),
        Material(
          type: MaterialType.transparency,
          child: Center(
            child: Semantics(
              liveRegion: true,
              label: message,
              child: Card(
                elevation: 4,
                margin: const EdgeInsets.symmetric(horizontal: 24),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                      const SizedBox(width: 16),
                      Flexible(
                        child: Text(message, style: theme.textTheme.bodyMedium),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
