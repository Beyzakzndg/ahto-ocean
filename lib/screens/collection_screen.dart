import 'package:material_ui/material_ui.dart';

import '../app/ocean_theme.dart';
import '../services/progress_service.dart';
import '../widgets/game_chrome.dart';
import '../widgets/ocean_backdrop.dart';

class CollectionScreen extends StatelessWidget {
  const CollectionScreen({super.key});

  static const _treasures = [
    (Icons.monetization_on_rounded, 'Altın paralar', Color(0xFFFFC63F)),
    (Icons.diamond_rounded, 'Mercan mücevheri', Color(0xFFEF6C9B)),
    (Icons.circle, 'Işıltılı inci', Color(0xFFF2EAF9)),
    (Icons.waves_rounded, 'Deniz kabuğu', Color(0xFFFF9E78)),
    (Icons.checkroom_rounded, 'Kaptan şapkası', Color(0xFF77B9EF)),
    (Icons.toys_rounded, 'Oyuncak yunus', Color(0xFF67CFB0)),
    (Icons.light_rounded, 'Renkli lamba', Color(0xFFFFD75E)),
    (Icons.chair_rounded, 'Yumuşak koltuk', Color(0xFFAC8DE2)),
  ];

  @override
  Widget build(BuildContext context) {
    final progress = ProgressScope.of(context);
    final unlockedItems = (progress.completedRegions.length * 2).clamp(
      0,
      _treasures.length,
    );
    return Scaffold(
      body: OceanBackdrop(
        backgroundImage: OceanBackdrop.reefImage,
        depth: 2,
        child: Column(
          children: [
            GameTopBar(
              title: 'Hazine Koleksiyonu',
              subtitle: '${progress.treasureCount} küçük hazine buldun',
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
                      color: Colors.white.withValues(
                        alpha: unlocked ? .95 : .55,
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: unlocked ? item.$3 : Colors.white54,
                        width: 4,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          unlocked ? item.$1 : Icons.lock_rounded,
                          color: unlocked ? item.$3 : Colors.blueGrey,
                          size: 54,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          unlocked ? item.$2 : 'Yeni macerada bulunacak',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: OceanColors.ink,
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
