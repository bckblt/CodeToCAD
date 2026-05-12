import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'features/pdf_viewer/presentation/screens.dart';
import 'features/pin_management/state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => ProjectProvider())],
      child: MaterialApp(
        title: 'Şantiye Dökümantasyonu',
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        home: const PdfViewerScreen(),
      ),
    );
  }
}
