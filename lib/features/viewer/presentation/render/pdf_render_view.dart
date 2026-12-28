import 'dart:async';

import 'package:detium/features/markings/domain/marking.dart';
import 'package:detium/features/markings/domain/marking_overlay.dart';
import 'package:detium/features/markings/presentation/widgets/marking_color_dialog.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/widgets/floating_message.dart';
import '../../domain/overlay_appearance.dart';
import '../../domain/pdf_engine.dart';
import '../../domain/pdf_tool.dart';
import '../../../drawing/presentation/drawing_input_layer.dart';
import '../../../drawing/presentation/drawing_paint.dart';
import '../../../drawing/presentation/drawing_scope.dart';
import '../../domain/selection/selection_markup.dart';
import '../../domain/selection_behavior.dart';
import '../selection/pdf_selection_controller.dart';
import '../selection/pdf_selection_menu.dart';
import '../input/pdf_viewer_key_handler.dart';
import 'pdf_render_view_listeners.dart';
import 'pdf_selection_handles.dart';
import 'pdf_viewer_params.dart';
import '../widgets/pdf_viewer_states.dart';

/// Cria uma marcação livre a partir da seleção atual.
typedef CreateMarkingCallback = Future<void> Function(
  SelectionMarkup selection,
);

/// Alterna uma marcação convencional. [pickColor] só é chamado quando há algo
/// novo a marcar; se devolver nulo, a marcação é cancelada.
typedef CreateConventionalMarkingCallback = Future<void> Function(
  SelectionMarkup selection, {
  Future<MarkingColor?> Function()? pickColor,
});

/// Renderiza o documento aberto na [PdfEngine] usando pdfrx/PDFium.
///
/// Escuta a engine, mas só reconstrói quando algo estrutural muda (documento,
/// carregamento ou ferramenta de seleção). Notificações de página/zoom não
/// recriam o [PdfViewer]. As marcações são repintadas quando o `Listenable`
/// injetado pelo app notifica.
class PdfRenderView extends StatefulWidget {
  final PdfEngine engine;
  final VoidCallback onSelectPdf;

  /// Chamado com o texto e a geometria da seleção quando o usuário escolhe
  /// "Anotar" no menu de contexto. Nulo desativa o item.
  final Future<void> Function(SelectionMarkup selection)? onAnnotateSelection;

  /// Chamado quando o usuário escolhe a marcação livre no menu de contexto.
  final CreateMarkingCallback? onFreeMarking;

  /// Chamado quando o usuário escolhe "Marcar". Quando a escolha de cor está
  /// ativada, recebe a cor selecionada antes de concluir a marcação.
  final CreateConventionalMarkingCallback? onConventionalMarking;

  /// Ativa a escolha manual de cor antes de concluir uma marcação.
  final ValueListenable<bool>? chooseColorBeforeMarking;

  /// Notifica quando as marcações persistidas mudam para repintar o PDF.
  final Listenable? markingsListenable;

  /// Devolve as marcações do documento para o callback de pintura.
  final MarkingOverlayBuilder? markingsOverlayBuilder;

  /// Quantidade de rolagem por evento da roda do mouse.
  final ValueListenable<double>? mouseScrollAmount;

  /// Quando verdadeiro, o menu de contexto acompanha a posição do PDF ao
  /// rolar/arrastar; quando falso, permanece fixo na tela.
  final ValueListenable<bool>? contextMenuFollowsPdf;

  /// Aparência do fundo das camadas flutuantes (usada pelo menu de seleção).
  final ValueListenable<ViewerOverlayAppearance>? overlayAppearance;

  /// Comportamento de seleção de texto (padrão ou avançado).
  final ValueListenable<PdfSelectionBehavior>? selectionBehavior;

  final PdfSelectionController selectionController;

  const PdfRenderView({
    super.key,
    required this.engine,
    required this.onSelectPdf,
    required this.selectionController,
    this.onAnnotateSelection,
    this.onFreeMarking,
    this.onConventionalMarking,
    this.chooseColorBeforeMarking,
    this.markingsListenable,
    this.markingsOverlayBuilder,
    this.mouseScrollAmount,
    this.contextMenuFollowsPdf,
    this.overlayAppearance,
    this.selectionBehavior,
  });

  @override
  State<PdfRenderView> createState() => _PdfRenderViewState();
}

class _PdfRenderViewState extends State<PdfRenderView> {
  late String _signature;
  PdfSelectionController get _selection => widget.selectionController;
  PdfSelectionBehavior get _selectionBehavior =>
      widget.selectionBehavior?.value ?? const PdfSelectionBehavior.standard();
  late PdfViewerKeyHandler _keyHandler;
  late PdfRenderViewListeners _listeners;

  PdfEngine get _engine => widget.engine;

  String _computeSignature() {
    return [
      _engine.isLoading,
      _engine.hasDocument,
      _engine.tool,
      _engine.documentRevision,
      _engine.pdfFile?.path ?? '-',
    ].join('|');
  }

  void _initInteraction() {
    _keyHandler = PdfViewerKeyHandler(engine: _engine, selection: _selection);
  }

  @override
  void initState() {
    super.initState();

    _signature = _computeSignature();
    _initInteraction();

    _listeners = PdfRenderViewListeners(
      engine: _engine,
      onEngineChanged: _onEngineChanged,
      onMarkingsChanged: _onMarkingsChanged,
      onScrollSettingsChanged: _onScrollSettingsChanged,
      onContextMenuSettingsChanged: _onContextMenuSettingsChanged,
      onSelectionSettingsChanged: _onSelectionSettingsChanged,
      markingsListenable: widget.markingsListenable,
      mouseScrollAmount: widget.mouseScrollAmount,
      contextMenuFollowsPdf: widget.contextMenuFollowsPdf,
      selectionBehavior: widget.selectionBehavior,
    );

    _listeners.attach();
  }

  @override
  void didUpdateWidget(covariant PdfRenderView oldWidget) {
    super.didUpdateWidget(oldWidget);

    _listeners.update(
      engine: widget.engine,
      markingsListenable: widget.markingsListenable,
      mouseScrollAmount: widget.mouseScrollAmount,
      contextMenuFollowsPdf: widget.contextMenuFollowsPdf,
      selectionBehavior: widget.selectionBehavior,
    );

    final engineChanged = oldWidget.engine != widget.engine;
    final selectionChanged =
        oldWidget.selectionController != widget.selectionController;

    if (engineChanged) {
      _signature = _computeSignature();
    }

    if (engineChanged || selectionChanged) {
      _initInteraction();
    }
  }

  @override
  void dispose() {
    _listeners.dispose();
    super.dispose();
  }

  void _onMarkingsChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _onScrollSettingsChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _onContextMenuSettingsChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _onSelectionSettingsChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _onEngineChanged() {
    final nextSignature = _computeSignature();
    if (nextSignature == _signature || !mounted) return;
    _signature = nextSignature;
    setState(() {});
  }

  void _showMessage(String message) {
    if (!mounted) return;
    showFloatingMessage(context, message);
  }

  Widget _buildSelectionContextOverlay(
    BuildContext overlayContext,
    Size viewSize,
  ) {
    return ListenableBuilder(
      listenable: _selection,
      builder: (context, _) {
        final viewerController = _engine.pdfViewerController;
        final behavior = _selectionBehavior;
        final handleShape = behavior.handleShape;

        Widget? handles;
        if (behavior.advanced &&
            handleShape != null &&
            _engine.isSelection &&
            viewerController.isReady &&
            _selection.hasActiveSelection &&
            !_selection.usesNativeTouchSelectionHandles &&
            (!_selection.isSelecting || _selection.isHandlePanning)) {
          final selectionAnchors = _selection.selectionAnchors(
            viewerController,
          );
          if (selectionAnchors != null) {
            final rectA = viewerController.doc2local.rectToLocal(
              overlayContext,
              selectionAnchors.anchorA.rect,
            );
            final rectB = viewerController.doc2local.rectToLocal(
              overlayContext,
              selectionAnchors.anchorB.rect,
            );
            if (rectA != null && rectB != null) {
              handles = PdfSelectionHandleOverlay(
                key: const ValueKey('selection-handles-overlay'),
                selection: _selection,
                controller: viewerController,
                shape: handleShape,
                anchorA: selectionAnchors.anchorA,
                anchorB: selectionAnchors.anchorB,
                rectA: rectA,
                rectB: rectB,
                viewSize: viewSize,
              );
            }
          }
        }

        Widget? menu;
        if (_selection.shouldShowContextMenu && viewerController.isReady) {
          final anchors = _selection.contextMenuAnchors(
            overlayContext,
            viewerController,
            advanced: behavior.advanced,
          );
          final params = PdfViewerContextMenuBuilderParams(
            isTextSelectionEnabled: _engine.isSelection,
            anchorA: anchors.anchorA,
            anchorB: anchors.anchorB,
            textSelectionDelegate: viewerController.textSelectionDelegate,
            dismissContextMenu: _selection.dismissContextMenu,
            contextMenuFor: _selection.hasActiveSelection
                ? PdfViewerPart.selectedText
                : PdfViewerPart.background,
          );
          menu = buildPdfSelectionContextMenu(
            overlayContext,
            params,
            onCopy: () => unawaited(_selection.copySelection()),
            onSelectAll: _selection.selectAll,
            onAnnotate: widget.onAnnotateSelection == null
                ? null
                : () => unawaited(_annotateSelection()),
            onMark: widget.onConventionalMarking != null
                ? () => unawaited(_markSelection())
                : widget.onFreeMarking == null
                ? null
                : () => unawaited(_freeMarkSelection()),
            onPointerDown: _selection.notePointerOnContextMenu,
            sessionId: _selection.contextMenuSessionId,
            followPdf: widget.contextMenuFollowsPdf?.value ?? false,
            advanced: behavior.advanced,
            opacity:
                widget.overlayAppearance?.value.selectionMenuOpacity ??
                ViewerOverlayAppearance.defaultSelectionMenuOpacity,
            blur:
                widget.overlayAppearance?.value.selectionMenuBlur ??
                ViewerOverlayAppearance.defaultSelectionMenuBlur,
          );
        }

        if (handles == null) return menu ?? const SizedBox.shrink();
        return Stack(fit: StackFit.expand, children: [handles, ?menu]);
      },
    );
  }

  Future<SelectionMarkup?> _getSelectionMarkup() async {
    final markup = await _selection.selectedMarkup();

    if (!mounted) return null;

    return markup;
  }

  Future<void> _annotateSelection() async {
    final callback = widget.onAnnotateSelection;
    if (callback == null) return;
    final markup = await _getSelectionMarkup();
    if (markup == null) return;
    await callback(markup);
  }

  Future<void> _markSelection() async {
    final conventional = widget.onConventionalMarking;
    final free = widget.onFreeMarking;
    if (conventional == null && free == null) return;
    final markup = await _getSelectionMarkup();
    if (markup == null) {
      _showMessage('Selecione um texto para marcar.');
      return;
    }
    if (conventional == null) {
      await free!(markup);
      return;
    }
    final chooseColor = widget.chooseColorBeforeMarking?.value ?? false;
    await conventional(
      markup,
      pickColor: chooseColor
          ? () async => mounted ? await showMarkingColorDialog(context) : null
          : null,
    );
  }

  Future<void> _freeMarkSelection() async {
    final callback = widget.onFreeMarking;
    if (callback == null) return;
    final markup = await _getSelectionMarkup();
    if (markup == null) {
      _showMessage('Selecione um texto para marcar.');
      return;
    }
    await callback(markup);
  }

  /// Parâmetros comuns: orçamento de cache de páginas, seleção de texto e
  /// callbacks de ciclo de vida do documento.
  PdfViewerParams _params() {
    final drawing = DrawingScope.maybeOf(context);
    final path = _engine.pdfFile?.path;
    final markingPaint = buildMarkingPaintCallbacks(
      builder: widget.markingsOverlayBuilder,
      documentPath: path,
    );
    return buildPdfViewerParams(
      engine: _engine,
      selection: _selection,
      keyHandler: _keyHandler,
      viewerOverlayBuilder: (context, viewSize, handleLinkTap) => [
        _buildSelectionContextOverlay(context, viewSize),
      ],
      mouseScrollAmount: widget.mouseScrollAmount?.value,
      selectionBehavior: _selectionBehavior,
      // O desenho vem por último para cobrir o marca-texto.
      pagePaintCallbacks: [
        ...?markingPaint,
        if (drawing != null && path != null)
          buildDrawingPaintCallback(drawing, path),
      ],
    );
  }

  /// Envolve o viewer com o tema de seleção e o contador de cliques múltiplos.
  Widget _withInteraction(Widget child) {
    return Listener(
      onPointerDown: _selection.handlePointerDown,
      onPointerMove: _selection.handlePointerMove,
      onPointerUp: _selection.handlePointerUp,
      onPointerCancel: _selection.handlePointerCancel,
      child: _withSelectionTheme(child),
    );
  }

  /// Destaca o texto selecionado com o azul do app.
  Widget _withSelectionTheme(Widget child) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textSelectionTheme: theme.textSelectionTheme.copyWith(
          selectionColor: Colors.blue.withValues(alpha: 0.28),
          selectionHandleColor: Colors.blue,
        ),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_engine.isLoading) {
      return const PdfViewerLoadingState();
    }

    if (!_engine.hasDocument) {
      return PdfViewerEmptyState(
        error: _engine.loadError,
        onSelectPdf: widget.onSelectPdf,
      );
    }

    final file = _engine.pdfFile;
    if (file == null) {
      return const Center(child: Text("Erro ao renderizar o documento."));
    }
    final revision = _engine.documentRevision;

    final drawing = DrawingScope.maybeOf(context);

    return _withInteraction(
      Stack(
        fit: StackFit.expand,
        children: [
          PdfViewer.file(
            file.path,
            key: ValueKey('file-$revision-${file.path}'),
            controller: _engine.pdfViewerController,
            params: _params(),
            initialPageNumber: _engine.initialPage,
          ),
          if (drawing != null && _engine.tool == PdfTool.draw)
            DrawingInputLayer(
              controller: drawing,
              viewer: _engine.pdfViewerController,
              documentPath: file.path,
            ),
        ],
      ),
    );
  }
}
