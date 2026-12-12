import 'package:material_ui/material_ui.dart';

import '../services/game_services.dart';
import 'ahto_character.dart';

/// Envanterde giyili kıyafetleriyle Ahto.
class DressedAhto extends StatelessWidget {
  const DressedAhto({
    super.key,
    this.size = 260,
    this.mood = AhtoMood.idle,
    this.flip = false,
    this.heroTag,
  });

  final double size;
  final AhtoMood mood;
  final bool flip;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    final services = GameServicesScope.maybeOf(context);
    return AhtoCharacter(
      size: size,
      mood: mood,
      flip: flip,
      heroTag: heroTag,
      outfit: services?.inventory.equipped ?? const {},
    );
  }
}
