import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/ahto_ocean_app.dart';
import 'services/progress_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final progress = await ProgressService.load();
  runApp(AhtoOceanApp(progress: progress));
}
