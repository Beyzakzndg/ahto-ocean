import 'package:material_ui/material_ui.dart';

import '../screens/main_menu_screen.dart';
import '../services/progress_service.dart';
import 'ocean_theme.dart';

class AhtoOceanApp extends StatelessWidget {
  const AhtoOceanApp({super.key, required this.progress});

  final ProgressService progress;

  @override
  Widget build(BuildContext context) {
    return ProgressScope(
      notifier: progress,
      child: MaterialApp(
        title: 'Ahto – Büyük Okyanus Macerası',
        debugShowCheckedModeBanner: false,
        theme: OceanTheme.data,
        home: const MainMenuScreen(),
      ),
    );
  }
}
