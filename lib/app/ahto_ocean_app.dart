import 'package:material_ui/material_ui.dart';

import '../models/voice_lines.dart';
import '../screens/main_menu_screen.dart';
import '../services/audio_service.dart';
import '../services/game_services.dart';
import '../services/progress_service.dart';
import '../widgets/compact_screen_scaler.dart';
import 'ocean_theme.dart';

class AhtoOceanApp extends StatelessWidget {
  const AhtoOceanApp({
    super.key,
    required this.progress,
    required this.services,
  });

  final ProgressService progress;
  final GameServices services;

  @override
  Widget build(BuildContext context) {
    return GameServicesScope(
      services: services,
      child: ProgressScope(
        notifier: progress,
        child: MaterialApp(
          title: 'Ahto – Büyük Okyanus Macerası',
          debugShowCheckedModeBanner: false,
          theme: OceanTheme.data,
          home: const SectionAudio(
            track: MusicTrack.menu,
            voice: VoiceLines.menu,
            child: MainMenuScreen(),
          ),
          builder: (context, child) =>
              CompactScreenScaler(child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
  }
}
