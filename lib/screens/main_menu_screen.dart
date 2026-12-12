import 'package:material_ui/material_ui.dart';

import '../app/ocean_theme.dart';
import '../models/ocean_region.dart';
import '../services/progress_service.dart';
import '../widgets/ahto_character.dart';
import '../widgets/ocean_backdrop.dart';
import '../widgets/ocean_button.dart';
import 'adventure_map_screen.dart';
import 'collection_screen.dart';
import 'minigame_screen.dart';

class MainMenuScreen extends StatelessWidget {
  const MainMenuScreen({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final progress = ProgressScope.of(context);
    return Scaffold(
      body: OceanBackdrop(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 620;
              return Stack(
                children: [
                  Positioned(
                    left: 28,
                    top: 15,
                    child: _TitleMark(compact: compact),
                  ),
                  Positioned(
                    left: constraints.maxWidth * .23,
                    top: constraints.maxHeight * .19,
                    bottom: compact ? 10 : 35,
                    child: AhtoCharacter(
                      size: (constraints.maxHeight * .66).clamp(260, 520),
                      heroTag: 'ahto',
                    ),
                  ),
                  Positioned(
                    right: 34,
                    top: compact ? 24 : 52,
                    bottom: compact ? 18 : 34,
                    width: (constraints.maxWidth * .34).clamp(320, 455),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          OceanButton(
                            key: const Key('play_button'),
                            label: 'Oyna',
                            icon: Icons.play_arrow_rounded,
                            color: OceanColors.coral,
                            compact: compact,
                            onPressed: () {
                              final next = oceanRegions.firstWhere(
                                (region) =>
                                    region.id == progress.unlockedRegion,
                              );
                              _open(context, MiniGameScreen(region: next));
                            },
                          ),
                          const SizedBox(height: 13),
                          OceanButton(
                            key: const Key('map_button'),
                            label: 'Macera Haritası',
                            icon: Icons.map_rounded,
                            color: const Color(0xFF3CB9D1),
                            compact: compact,
                            onPressed: () =>
                                _open(context, const AdventureMapScreen()),
                          ),
                          const SizedBox(height: 13),
                          OceanButton(
                            label: "Ahto'nun Evi",
                            icon: Icons.home_rounded,
                            color: const Color(0xFFFFA63E),
                            compact: compact,
                            onPressed: () => _open(
                              context,
                              MiniGameScreen(
                                region: oceanRegions.last,
                                homeShortcut: true,
                              ),
                            ),
                          ),
                          const SizedBox(height: 13),
                          OceanButton(
                            label: 'Hazine Koleksiyonu',
                            icon: Icons.diamond_rounded,
                            color: const Color(0xFF9C78D6),
                            compact: compact,
                            onPressed: () =>
                                _open(context, const CollectionScreen()),
                          ),
                          const SizedBox(height: 13),
                          OceanButton(
                            label: 'Ses Ayarları',
                            icon: Icons.volume_up_rounded,
                            color: const Color(0xFF62B870),
                            compact: compact,
                            onPressed: () =>
                                _showSoundSettings(context, progress),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 25,
                    bottom: 19,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .88),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        '${progress.completedRegions.length}/8 macera tamamlandı  •  ${progress.treasureCount} hazine',
                        style: const TextStyle(
                          color: OceanColors.ink,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _showSoundSettings(
    BuildContext context,
    ProgressService progress,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: OceanColors.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        title: const Text('Ses Ayarları', textAlign: TextAlign.center),
        content: SizedBox(
          width: 390,
          child: AnimatedBuilder(
            animation: progress,
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SoundSwitch(
                  label: 'Arka plan müziği',
                  icon: Icons.music_note_rounded,
                  value: progress.musicEnabled,
                  onChanged: progress.setMusicEnabled,
                ),
                const SizedBox(height: 12),
                _SoundSwitch(
                  label: 'Oyun sesleri',
                  icon: Icons.graphic_eq_rounded,
                  value: progress.effectsEnabled,
                  onChanged: progress.setEffectsEnabled,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Türkçe seslendirme dosyaları henüz eklenmedi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: OceanColors.ocean,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.check_rounded),
            label: const Text('Tamam'),
          ),
        ],
      ),
    );
  }
}

class _TitleMark extends StatelessWidget {
  const _TitleMark({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: compact ? 255 : 330,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 17 : 24,
        vertical: compact ? 10 : 16,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .9),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x33003B55), blurRadius: 20)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AHTO',
            style: TextStyle(
              color: OceanColors.coral,
              fontSize: compact ? 36 : 52,
              height: .9,
              fontWeight: FontWeight.w900,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'BÜYÜK OKYANUS MACERASI',
            style: TextStyle(
              color: OceanColors.ocean,
              fontSize: compact ? 12 : 15,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _SoundSwitch extends StatelessWidget {
  const _SoundSwitch({
    required this.label,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        secondary: Icon(icon, color: OceanColors.coral, size: 32),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
      ),
    );
  }
}
