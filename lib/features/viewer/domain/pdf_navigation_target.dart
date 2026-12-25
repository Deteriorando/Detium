import 'package:pdfrx/pdfrx.dart' show PdfRect;

/// Navega o leitor até [page]; quando [area] é informada, foca o trecho.
///
/// Sem [area], a navegação cai em `PdfEngine.goToPage`. Com [area] nas
/// coordenadas do PDF, usa `PdfEngine.goToArea`, que mantém o zoom atual.
typedef PdfNavigationCallback = void Function(int page, [PdfRect? area]);
