import 'package:material_ui/material_ui.dart';

import '../game/minigames/big_race/big_race_page.dart';
import '../game/minigames/bubble_battle/bubble_battle_page.dart';
import '../game/minigames/coral/coral_painting_page.dart';
import '../game/minigames/coral/crab_catch_page.dart';
import '../game/minigames/care/dolphin_doctor_page.dart';
import '../game/minigames/care/penguin_care_page.dart';
import '../game/minigames/care/shark_teeth_page.dart';
import '../game/minigames/coral/coral_garden_page.dart';
import '../game/minigames/coral/jelly_dance_page.dart';
import '../game/minigames/coral/shell_puzzle_page.dart';
import '../game/minigames/coral/fish_feeding_page.dart';
import '../game/minigames/coral/pearl_collect_page.dart';
import '../game/minigames/coral/star_match_page.dart';
import '../game/minigames/dolphin_race/dolphin_race_page.dart';
import '../game/minigames/fish_rescue/fish_rescue_page.dart';
import '../game/minigames/ocean_kitchen/ocean_kitchen_page.dart';
import '../game/minigames/park/sub_train_page.dart';
import '../game/minigames/town/cake_page.dart';
import '../game/minigames/town/car_wash_page.dart';
import '../game/minigames/town/ice_cream_page.dart';
import '../game/minigames/treasure_hunt/treasure_hunt_page.dart';
import '../game/minigames/turtle_cleaning/turtle_cleaning_page.dart';
import '../game/minigames/whale_brushing/whale_brushing_page.dart';
import '../models/game_catalog.dart';
import '../models/ocean_region.dart';
import '../services/audio_service.dart';

class MiniGameScreen extends StatelessWidget {
  const MiniGameScreen({super.key, required this.region});

  final OceanRegion region;

  @override
  Widget build(BuildContext context) {
    // Her oyunun kendine özgü müziği vardır (tool/generate_audio.py).
    final game = GameCatalog.forKind(region.kind);
    return SectionAudio(
      track: game == null ? MusicTrack.play : null,
      file: game == null ? null : gameMusicFile(game.id),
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
      MiniGameKind.crabCatch => CrabCatchPage(region: region),
      MiniGameKind.pearlCollect => PearlCollectPage(region: region),
      MiniGameKind.starMatch => StarMatchPage(region: region),
      MiniGameKind.coralPainting => CoralPaintingPage(region: region),
      MiniGameKind.fishFeeding => FishFeedingPage(region: region),
      MiniGameKind.jellyDance => JellyDancePage(region: region),
      MiniGameKind.shellPuzzle => ShellPuzzlePage(region: region),
      MiniGameKind.coralGarden => CoralGardenPage(region: region),
      MiniGameKind.dolphinDoctor => DolphinDoctorPage(region: region),
      MiniGameKind.sharkTeeth => SharkTeethPage(region: region),
      MiniGameKind.penguinCare => PenguinCarePage(region: region),
      MiniGameKind.cake => CakePage(region: region),
      MiniGameKind.iceCream => IceCreamPage(region: region),
      MiniGameKind.carWash => CarWashPage(region: region),
      MiniGameKind.subTrain => SubTrainPage(region: region),
    };
  }
}
