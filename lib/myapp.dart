import 'package:material_ui/material_ui.dart';
import 'package:detium/pages/pdf_viewer_page.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
   		debugShowCheckedModeBanner: false,
    	initialRoute: "/",
    	routes: {
     		"/": (context) => PdfViewerPage(),
     },
    );
  }
}