import 'package:material_ui/material_ui.dart';

import '../game/minigames/ahto_home/ahto_home_page.dart';
import '../game/minigames/bubble_battle/bubble_battle_page.dart';
import '../game/minigames/dolphin_race/dolphin_race_page.dart';
import '../game/minigames/fish_rescue/fish_rescue_page.dart';
import '../game/minigames/ocean_kitchen/ocean_kitchen_page.dart';
import '../game/minigames/treasure_hunt/treasure_hunt_page.dart';
import '../game/minigames/turtle_cleaning/turtle_cleaning_page.dart';
import '../game/minigames/whale_brushing/whale_brushing_page.dart';
import '../models/ocean_region.dart';

class MiniGameScreen extends StatelessWidget {
  const MiniGameScreen({
    super.key,
    required this.region,
    this.homeShortcut = false,
  });

  final OceanRegion region;
  final bool homeShortcut;

  @override
  Widget build(BuildContext context) {
    return switch (region.kind) {
      MiniGameKind.bubbleBattle => BubbleBattlePage(region: region),
      MiniGameKind.whaleBrushing => WhaleBrushingPage(region: region),
      MiniGameKind.turtleCleaning => TurtleCleaningPage(region: region),
      MiniGameKind.treasureHunt => TreasureHuntPage(region: region),
      MiniGameKind.fishRescue => FishRescuePage(region: region),
      MiniGameKind.oceanKitchen => OceanKitchenPage(region: region),
      MiniGameKind.dolphinRace => DolphinRacePage(region: region),
      MiniGameKind.ahtoHome => AhtoHomePage(
        region: region,
        openedFromMenu: homeShortcut,
      ),
    };
  }
}
