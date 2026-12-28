import 'selection_handle_shape.dart';

/// Comportamento de seleção de texto aplicado pelo visualizador.
///
/// No mobile a seleção avançada é sempre obrigatória. No desktop ela é opcional
/// e, quando desligada, mantém o comportamento padrão do pdfrx (menu amplo e
/// alças nativas). Quando ligada, os dois compartilham o mesmo comportamento:
/// menu compacto de ícones posicionado ao redor da seleção e alças
/// personalizáveis.
class PdfSelectionBehavior {
  const PdfSelectionBehavior._(this.advanced, this.handleShape);

  /// Comportamento padrão do pdfrx no desktop.
  const PdfSelectionBehavior.standard() : this._(false, null);

  /// Comportamento compartilhado com o mobile.
  const PdfSelectionBehavior.advanced({
    required PdfSelectionHandleShape handleShape,
  }) : this._(true, handleShape);

  /// Resolve o comportamento efetivo a partir das preferências persistidas.
  ///
  /// [forceAdvanced] mantém a seleção avançada sempre ativa no mobile,
  /// independentemente da preferência salva.
  factory PdfSelectionBehavior.resolve({
    required bool advancedSelection,
    required bool forceAdvanced,
    required PdfSelectionHandleShape handleShape,
  }) {
    if (!forceAdvanced && !advancedSelection) {
      return const PdfSelectionBehavior.standard();
    }
    return PdfSelectionBehavior.advanced(handleShape: handleShape);
  }

  /// `true` quando a seleção avançada está ativa.
  final bool advanced;

  /// Formato das alças de seleção; nulo no comportamento padrão do pdfrx.
  final PdfSelectionHandleShape? handleShape;

  /// `true` quando o menu de contexto usa a caixa compacta compartilhada com o
  /// mobile.
  bool get usesCompactContextMenu => advanced;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is PdfSelectionBehavior &&
            other.advanced == advanced &&
            other.handleShape == handleShape;
  }

  @override
  int get hashCode => Object.hash(advanced, handleShape);
}
