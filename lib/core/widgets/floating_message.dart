import 'dart:async';

import 'package:material_ui/material_ui.dart';

const Duration _fadeDuration = Duration(milliseconds: 180);
const Duration _defaultDisplayDuration = Duration(milliseconds: 1800);

_FloatingMessageHandle? _activeMessage;

/// Mostra um aviso breve em um card flutuante sobre o app.
///
/// O card aparece com fade, fica visível por [displayDuration] e desaparece
/// com um fade simples. Um novo aviso substitui o anterior, mantendo sempre
/// apenas um card ativo.
void showFloatingMessage(
  BuildContext context,
  String message, {
  Duration displayDuration = _defaultDisplayDuration,
}) {
  if (message.isEmpty) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  _activeMessage?.dismiss();
  late final _FloatingMessageHandle handle;
  final entry = OverlayEntry(
    builder: (context) => FloatingMessageToast(
      message: message,
      displayDuration: displayDuration,
      onDismissed: () => handle.dismiss(),
    ),
  );
  handle = _FloatingMessageHandle(entry);
  _activeMessage = handle;
  overlay.insert(entry);
}

class _FloatingMessageHandle {
  _FloatingMessageHandle(this.entry);

  final OverlayEntry entry;
  bool _dismissed = false;

  void dismiss() {
    if (_dismissed) return;
    _dismissed = true;
    if (entry.mounted) entry.remove();
    if (identical(_activeMessage, this)) _activeMessage = null;
  }
}

/// Card flutuante de aviso, com entrada e saída em fade.
class FloatingMessageToast extends StatefulWidget {
  const FloatingMessageToast({
    super.key,
    required this.message,
    required this.onDismissed,
    this.displayDuration = _defaultDisplayDuration,
  });

  final String message;
  final Duration displayDuration;
  final VoidCallback onDismissed;

  @override
  State<FloatingMessageToast> createState() => _FloatingMessageToastState();
}

class _FloatingMessageToastState extends State<FloatingMessageToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final Animation<double> _opacity;
  Timer? _displayTimer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(vsync: this, duration: _fadeDuration);
    _opacity = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
      reverseCurve: Curves.linear,
    );
    _fadeController.forward().whenComplete(() {
      if (!mounted) return;
      _displayTimer = Timer(widget.displayDuration, _dismiss);
    });
  }

  void _dismiss() {
    if (!mounted || _dismissing) return;
    _dismissing = true;
    _displayTimer?.cancel();
    _displayTimer = null;
    _fadeController.reverse().whenComplete(() {
      if (!mounted) return;
      widget.onDismissed();
    });
  }

  @override
  void dispose() {
    _displayTimer?.cancel();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final topInset = MediaQuery.paddingOf(context).top;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, topInset + 68, 16, 0),
        child: IgnorePointer(
          child: Align(
            alignment: Alignment.topCenter,
            child: FadeTransition(
              key: const ValueKey('floating-message-fade'),
              opacity: _opacity,
              child: Semantics(
                liveRegion: true,
                container: true,
                child: Material(
                  key: const ValueKey('floating-message-card'),
                  color: colors.surfaceContainerHigh,
                  elevation: 8,
                  shadowColor: colors.shadow.withValues(alpha: 0.45),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: colors.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 13,
                      ),
                      child: Text(
                        widget.message,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
