import 'package:material_ui/material_ui.dart';

import '../game/minigames/big_race/big_race_page.dart';
import '../game/minigames/bubble_battle/bubble_battle_page.dart';
import '../game/minigames/dolphin_race/dolphin_race_page.dart';
import '../game/minigames/fish_rescue/fish_rescue_page.dart';
import '../game/minigames/ocean_kitchen/ocean_kitchen_page.dart';
import '../game/minigames/treasure_hunt/treasure_hunt_page.dart';
import '../game/minigames/turtle_cleaning/turtle_cleaning_page.dart';
import '../game/minigames/whale_brushing/whale_brushing_page.dart';
import '../models/game_catalog.dart';
import '../models/ocean_region.dart';
import '../models/voice_lines.dart';
import '../services/audio_service.dart';

class MiniGameScreen extends StatelessWidget {
  const MiniGameScreen({super.key, required this.region});

  final OceanRegion region;

  @override
  Widget build(BuildContext context) {
    final world = GameCatalog.forKind(region.kind)?.world;
    final track =
        region.kind == MiniGameKind.dolphinRace ||
            region.kind == MiniGameKind.bigRace
        ? MusicTrack.race
        : world == null
        ? MusicTrack.play
        : AudioService.trackForWorld(world);
    return SectionAudio(
      track: track,
      voice: VoiceLines.intro(region.kind),
      child: _page(),
    );
  }

  Widget _page() {
    return switch (region.kind) {
      MiniGameKind.bubbleBattle => BubbleBattlePage(region: region),
      MiniGameKind.whaleBrushing => WhaleBrushingPage(region: region),
      MiniGameKind.turtleCleaning => TurtleCleaningPage(region: region),
      MiniGameKind.treasureHunt => TreasureHuntPage(region: region),
      MiniGameKind.fishRescue => FishRescuePage(region: region),
      MiniGameKind.oceanKitchen => OceanKitchenPage(region: region),
      MiniGameKind.dolphinRace => DolphinRacePage(region: region),
      MiniGameKind.bigRace => BigRacePage(region: region),
    };
  }
}
