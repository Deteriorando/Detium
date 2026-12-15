import 'package:material_ui/material_ui.dart';
import 'package:detium/features/viewer/presentation/viewer_page.dart';

class DetiumApp extends StatelessWidget {
  const DetiumApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Detium',
      home: const PdfViewerPage(),
    );
  }
}
