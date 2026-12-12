import 'package:material_ui/material_ui.dart';

import '../app/ocean_theme.dart';
import '../services/game_services.dart';
import '../widgets/game_chrome.dart';
import '../widgets/ocean_backdrop.dart';
import '../widgets/sea_art.dart';

class CollectionScreen extends StatelessWidget {
  const CollectionScreen({super.key});

  static const _treasures = [
    (SeaItem.goldCoins, 'Altın paralar', Color(0xFFFFC63F)),
    (SeaItem.coralJewel, 'Mercan mücevheri', Color(0xFFEF6C9B)),
    (SeaItem.pearl, 'Işıltılı inci', Color(0xFFE48CAE)),
    (SeaItem.seashell, 'Deniz kabuğu', Color(0xFFFF9E78)),
    (SeaItem.captainHat, 'Kaptan şapkası', Color(0xFF4A6FB5)),
    (SeaItem.toyDolphin, 'Oyuncak yunus', Color(0xFF5CC4EC)),
    (SeaItem.shellLamp, 'Kabuk lamba', Color(0xFFFFB85C)),
    (SeaItem.coralChair, 'Mercan koltuk', Color(0xFFF06B5E)),
  ];

  @override
  Widget build(BuildContext context) {
    final unlocks = GameServicesScope.of(context).unlocks;
    final unlockedItems = (unlocks.completedGameCount * 2).clamp(
      0,
      _treasures.length,
    );
    return Scaffold(
      body: OceanBackdrop(
        backgroundImage: OceanBackdrop.reefImage,
        softenImage: true,
        depth: 2,
        child: Column(
          children: [
            GameTopBar(
              title: 'Hazine Koleksiyonu',
              subtitle:
                  '${unlocks.completedGameCount * 3} küçük hazine buldun • oyun bitirdikçe çoğalır',
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(28),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  childAspectRatio: 1.28,
                  crossAxisSpacing: 18,
                  mainAxisSpacing: 18,
                ),
                itemCount: _treasures.length,
                itemBuilder: (context, index) {
                  final item = _treasures[index];
                  final unlocked = index < unlockedItems;
                  return Container(
                    decoration: BoxDecoration(
                      color: unlocked ? Colors.white : const Color(0xFFDCE7EE),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: unlocked ? item.$3 : Colors.white,
                        width: 4,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (unlocked)
                          SeaItemArt(item.$1, size: 78)
                        else
                          const Icon(
                            Icons.lock_rounded,
                            color: Color(0xFF5E7A8C),
                            size: 54,
                          ),
                        const SizedBox(height: 10),
                        Text(
                          unlocked ? item.$2 : 'Yeni macerada bulunacak',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: unlocked
                                ? OceanColors.ink
                                : const Color(0xFF5E7A8C),
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
