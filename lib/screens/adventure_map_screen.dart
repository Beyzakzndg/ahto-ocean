import 'package:material_ui/material_ui.dart';

import '../app/ocean_theme.dart';
import '../models/ocean_region.dart';
import '../services/progress_service.dart';
import '../widgets/game_chrome.dart';
import '../widgets/ocean_backdrop.dart';
import 'minigame_screen.dart';

class AdventureMapScreen extends StatelessWidget {
  const AdventureMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = ProgressScope.of(context);
    return Scaffold(
      body: OceanBackdrop(
        depth: 1.5,
        backgroundImage: OceanBackdrop.reefImage,
        child: Column(
          children: [
            const GameTopBar(
              title: 'Macera Haritası',
              subtitle:
                  'Açılan her bölümü istediğin kadar tekrar oynayabilirsin',
            ),
            const SizedBox(height: 18),
            Expanded(
              child: ListView.separated(
                key: const Key('region_list'),
                padding: const EdgeInsets.fromLTRB(28, 6, 28, 34),
                scrollDirection: Axis.horizontal,
                itemCount: oceanRegions.length,
                separatorBuilder: (_, index) =>
                    _MapPath(active: progress.isUnlocked(index + 2)),
                itemBuilder: (context, index) {
                  final region = oceanRegions[index];
                  return Align(
                    alignment: index.isEven
                        ? Alignment.topCenter
                        : Alignment.bottomCenter,
                    child: _RegionCard(
                      region: region,
                      unlocked: progress.isUnlocked(region.id),
                      completed: progress.isCompleted(region.id),
                      onTap: () {
                        if (!progress.isUnlocked(region.id)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Önce sıradaki macerayı tamamlayalım!',
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          return;
                        }
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MiniGameScreen(region: region),
                          ),
                        );
                      },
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

class _MapPath extends StatelessWidget {
  const _MapPath({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 74,
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(
            3,
            (_) => Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: active ? OceanColors.yellow : Colors.white38,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RegionCard extends StatelessWidget {
  const _RegionCard({
    required this.region,
    required this.unlocked,
    required this.completed,
    required this.onTap,
  });

  final OceanRegion region;
  final bool unlocked;
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: unlocked,
      label: '${region.id}. ${region.title}',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedOpacity(
          opacity: unlocked ? 1 : .64,
          duration: const Duration(milliseconds: 250),
          child: Container(
            key: Key('region_${region.id}'),
            width: 245,
            height: 315,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .94),
              borderRadius: BorderRadius.circular(34),
              border: Border.all(
                color: unlocked ? region.color : Colors.white70,
                width: 5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x44003B55),
                  offset: Offset(0, 9),
                  blurRadius: 16,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    color: unlocked ? region.color : Colors.blueGrey.shade200,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    unlocked ? region.icon : Icons.lock_rounded,
                    color: Colors.white,
                    size: 44,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '${region.id}. ${region.title}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: OceanColors.ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  unlocked ? region.subtitle : 'Bu bölge henüz keşfedilmedi',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(
                    color: OceanColors.ocean,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (completed) ...[
                  const SizedBox(height: 8),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: Color(0xFF42B96A),
                      ),
                      SizedBox(width: 5),
                      Text(
                        'Tamamlandı',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
