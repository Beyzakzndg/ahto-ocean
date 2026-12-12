import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/ahto_ocean_app.dart';
import 'services/audio_service.dart';
import 'services/game_services.dart';
import 'services/progress_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final progress = await ProgressService.load();
  final services = await GameServices.load();
  AudioService.instance.attach(DeviceAudioBackend(), progress);
  runApp(AhtoOceanApp(progress: progress, services: services));
}
