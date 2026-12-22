import 'package:material_ui/material_ui.dart';

import '../../../../core/platform/app_platform.dart';

/// Cartão quadrado reutilizado pelos documentos da Home.
///
/// O mesmo componente é usado em Minha biblioteca, Favoritos e PDFs
/// encontrados, mudando apenas os dados e as ações do canto superior.
class PdfSquareCard extends StatelessWidget {
  const PdfSquareCard({
    super.key,
    required this.name,
    required this.cornerRadius,
    required this.action,
    this.subtitle,
    this.onTap,
  });

  final String name;
  final String? subtitle;
  final double cornerRadius;
  final Widget action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(cornerRadius);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.picture_as_pdf_outlined,
                      size: 38,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null && !isMobilePlatform) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Positioned(top: 4, right: 4, child: action),
          ],
        ),
      ),
    );
  }
}
