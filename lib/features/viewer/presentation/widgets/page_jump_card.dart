import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Card compacto exibido acima dos botões de página para digitar um número
/// de página existente e navegar até ela.
class PageJumpCard extends StatefulWidget {
  const PageJumpCard({
    super.key,
    required this.currentPage,
    required this.pageCount,
    required this.onJump,
    required this.onCancel,
  });

  final int currentPage;
  final int pageCount;
  final ValueChanged<int> onJump;
  final VoidCallback onCancel;

  @override
  State<PageJumpCard> createState() => _PageJumpCardState();
}

class _PageJumpCardState extends State<PageJumpCard> {
  final TextEditingController _pageController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _pageController.text.trim();
    final page = int.tryParse(value);
    if (page == null || page < 1 || page > widget.pageCount) {
      setState(() {
        _errorText = value.isEmpty
            ? 'Digite o número da página.'
            : 'Escolha uma página entre 1 e ${widget.pageCount}.';
      });
      return;
    }
    widget.onJump(page);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      key: const ValueKey('page-jump-card'),
      elevation: 10,
      borderRadius: BorderRadius.circular(14),
      color: theme.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): widget.onCancel,
          },
          child: SizedBox(
            width: 250,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('page-jump-field'),
                        controller: _pageController,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onSubmitted: (_) => _submit(),
                        onChanged: (_) {
                          if (_errorText != null) {
                            setState(() => _errorText = null);
                          }
                        },
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: 'Ir para página',
                          hintText: '1 a ${widget.pageCount}',
                          errorText: _errorText,
                          errorMaxLines: 2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: FilledButton(
                        key: const ValueKey('page-jump-confirm'),
                        onPressed: _submit,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(44, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: const Text('Ir'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Página atual: ${widget.currentPage} de ${widget.pageCount}',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
