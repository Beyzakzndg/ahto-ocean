import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/ocean_theme.dart';
import '../models/voice_lines.dart';
import '../services/audio_service.dart';
import '../models/game_catalog.dart';
import '../services/game_services.dart';
import '../services/unlock_service.dart';
import '../widgets/ahto_character.dart';
import '../widgets/coin_widgets.dart';
import '../widgets/friendly_dialog.dart';
import '../widgets/game_chrome.dart';
import '../widgets/ocean_backdrop.dart';
import '../models/sea_friend.dart';
import '../widgets/sea_art.dart';
import '../widgets/sea_friend_sprite.dart';
import 'collection_screen.dart';
import 'minigame_screen.dart';

/// Beş oyun dünyası.
class WorldsScreen extends StatelessWidget {
  const WorldsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = GameServicesScope.of(context);
    return SectionAudio(
      track: MusicTrack.play,
      voice: VoiceLines.worlds,
      child: Scaffold(
        body: OceanBackdrop(
          depth: 1.5,
          backgroundImage: OceanBackdrop.reefImage,
          softenImage: true,
          child: Column(
            children: [
              GameTopBar(
                title: 'Oyun Dünyası',
                subtitle: 'Bir dünya seç; oyunları bitirerek altın kazan',
                trailing: Row(
                  children: [
                    _SmallButton(
                      label: 'Hazinelerim',
                      art: SeaItem.goldCoins,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CollectionScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const CoinCounter(compact: true),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(28, 26, 28, 26),
                  scrollDirection: Axis.horizontal,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(right: 22),
                      child: BigRaceCard(),
                    ),
                    for (final world in GameWorld.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 22),
                        child: _WorldCard(
                          world: world,
                          unlocked: services.unlocks.unlockedInWorld(world),
                          playable: GameCatalog.inWorld(
                            world,
                          ).where((g) => g.playable).length,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dört karakterin yarıştığı özel oyunun kartı (her zaman açık).
class BigRaceCard extends StatelessWidget {
  const BigRaceCard({super.key});

  static Future<void> open(BuildContext context) {
    AudioService.instance.play(Sfx.swoosh);
    GameServicesScope.of(context).beginGame();
    return Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MiniGameScreen(region: GameCatalog.bigRace.region!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: GameCatalog.bigRace.title,
      child: GestureDetector(
        key: const Key('big_race_card'),
        onTap: () => open(context),
        child: Container(
          width: 330,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF8BE3F7), Color(0xFF2F8FD8)],
            ),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: const Color(0xFFFFC93C), width: 6),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55003B55),
                offset: Offset(0, 9),
                blurRadius: 16,
              ),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final s = math.min(c.maxWidth * .54, c.maxHeight * .52);
                    return Stack(
                      children: [
                        for (final (i, f) in SeaFriend.values.indexed)
                          Positioned(
                            left: (c.maxWidth - s) * (i.isEven ? 0 : 1),
                            top: (c.maxHeight - s) * (i < 2 ? .05 : .95),
                            child: SeaFriendSprite(
                              friend: f,
                              size: s,
                              seed: i,
                              mood: FriendMood.swim,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFC93C),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const FittedBox(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.flag_rounded,
                        color: OceanColors.ink,
                        size: 28,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Büyük Okyanus Yarışı',
                        style: TextStyle(
                          color: OceanColors.ink,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorldCard extends StatelessWidget {
  const _WorldCard({
    required this.world,
    required this.unlocked,
    required this.playable,
  });

  final GameWorld world;
  final int unlocked;
  final int playable;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: world.title,
      child: GestureDetector(
        key: Key('world_${world.name}'),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => WorldGamesScreen(world: world)),
        ),
        child: Container(
          width: 236,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: world.color, width: 6),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55003B55),
                offset: Offset(0, 9),
                blurRadius: 16,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 132,
                height: 132,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Color.lerp(world.color, Colors.white, .7)!,
                      Color.lerp(world.color, Colors.white, .3)!,
                    ],
                  ),
                ),
                child: Center(child: SeaItemArt(world.emblem, size: 104)),
              ),
              const SizedBox(height: 14),
              Text(
                world.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: OceanColors.ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                world.subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: OceanColors.ocean,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Color.lerp(world.color, Colors.white, .8),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '$unlocked/10 açık • $playable hazır',
                  style: const TextStyle(
                    color: OceanColors.ink,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bir dünyadaki on oyun.
class WorldGamesScreen extends StatelessWidget {
  const WorldGamesScreen({super.key, required this.world});

  final GameWorld world;

  Future<void> _onGameTap(BuildContext context, GameInfo game) async {
    final services = GameServicesScope.of(context);
    if (!game.playable) {
      await showFriendlyDialog(
        context,
        title: 'Yakında geliyor!',
        message:
            '"${game.title}" oyununu hazırlıyoruz. Şimdilik diğer oyunlarla eğlenelim.',
        picture: _GameArt(game: game, size: 90, dimmed: true),
      );
      return;
    }
    if (services.unlocks.isUnlocked(game.id)) {
      services.beginGame();
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => MiniGameScreen(region: game.region!)),
      );
      return;
    }
    final coins = services.economy.coins;
    if (coins < game.price) {
      await showFriendlyDialog(
        context,
        title: 'Biraz daha altın!',
        message:
            'Bu oyunu açmak için ${game.price} altın gerekiyor, sende $coins var. '
            'Açık oyunları oynayarak altın kazanabilirsin.',
        picture: _GameArt(game: game, size: 90),
        mood: AhtoMood.idle,
      );
      return;
    }
    final choice = await showFriendlyDialog(
      context,
      title: game.title,
      message:
          'Bu oyunu ${game.price} altınla açalım mı? Bir kez açılınca hep açık kalır.',
      picture: _GameArt(game: game, size: 90),
      actions: const [
        FriendlyAction('Sonra', Icons.close_rounded, Color(0xFF7D8E99)),
        FriendlyAction(
          'Evet, aç!',
          Icons.lock_open_rounded,
          OceanColors.coral,
          primary: true,
        ),
      ],
    );
    if (choice != 1 || !context.mounted) return;
    final result = await services.unlocks.unlock(game);
    if (!context.mounted) return;
    switch (result) {
      case UnlockResult.unlocked || UnlockResult.alreadyUnlocked:
        final play = await showFriendlyDialog(
          context,
          title: 'Yaşasın, açıldı!',
          sound: Sfx.unlock,
          message: '"${game.title}" artık senin. Hemen oynayalım mı?',
          mood: AhtoMood.celebrate,
          picture: _GameArt(game: game, size: 90),
          actions: const [
            FriendlyAction('Sonra', Icons.close_rounded, Color(0xFF7D8E99)),
            FriendlyAction(
              'Oyna',
              Icons.play_arrow_rounded,
              OceanColors.coral,
              primary: true,
            ),
          ],
        );
        if (play == 1 && context.mounted) {
          services.beginGame();
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MiniGameScreen(region: game.region!),
            ),
          );
        }
      case UnlockResult.notEnoughCoins:
        await showFriendlyDialog(
          context,
          title: 'Biraz daha altın!',
          message: 'Oyun oynayarak altın toplayalım, sonra açarız.',
        );
      case UnlockResult.notAvailable:
        break;
      case UnlockResult.saveFailed:
        await showFriendlyDialog(
          context,
          title: 'Bir daha deneyelim',
          message: 'Kaydederken küçük bir sorun oldu. Altının yerinde duruyor.',
          mood: AhtoMood.idle,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = GameServicesScope.of(context);
    final games = GameCatalog.inWorld(world);
    return SectionAudio(
      track: AudioService.trackForWorld(world),
      voice: VoiceLines.worldGames,
      child: Scaffold(
        body: OceanBackdrop(
          depth: 2,
          backgroundImage: OceanBackdrop.reefImage,
          softenImage: true,
          child: Column(
            children: [
              GameTopBar(
                title: world.title,
                subtitle: world.subtitle,
                trailing: const CoinCounter(compact: true),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
                  child: Column(
                    children: [
                      for (final row in [games.sublist(0, 5), games.sublist(5)])
                        Expanded(
                          child: Row(
                            children: [
                              for (final g in row)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: _GameCard(
                                      game: g,
                                      unlocked: services.unlocks.isUnlocked(
                                        g.id,
                                      ),
                                      completions: services.unlocks.completions(
                                        g.id,
                                      ),
                                      affordable: services.economy.canAfford(
                                        g.price,
                                      ),
                                      onTap: () => _onGameTap(context, g),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.game,
    required this.unlocked,
    required this.completions,
    required this.affordable,
    required this.onTap,
  });

  final GameInfo game;
  final bool unlocked;
  final int completions;
  final bool affordable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = game.world.color;
    final soon = !game.playable;
    final Widget footer;
    if (soon) {
      footer = const _Pill(
        text: 'Yakında',
        color: Color(0xFFE9EEF2),
        ink: Color(0xFF7D8E99),
      );
    } else if (unlocked) {
      footer = _Pill(
        text: completions > 0 ? 'Oyna • ${completions}x' : 'Oyna',
        color: const Color(0xFFDDF5E3),
        ink: const Color(0xFF2E8A4D),
        icon: Icons.play_arrow_rounded,
      );
    } else {
      footer = PriceTag(price: game.price, affordable: affordable);
    }
    return Semantics(
      button: true,
      label: game.title,
      child: GestureDetector(
        key: Key('game_${game.id}'),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
          decoration: BoxDecoration(
            color: soon ? const Color(0xFFF1F5F8) : Colors.white,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: unlocked ? color : Colors.white,
              width: unlocked ? 5 : 3,
            ),
            boxShadow: const [
              BoxShadow(color: Color(0x44003B55), blurRadius: 10),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    FittedBox(
                      child: _GameArt(game: game, size: 96, dimmed: soon),
                    ),
                    if (!unlocked && !soon)
                      const Positioned(
                        right: 0,
                        bottom: 0,
                        child: _LockBadge(),
                      ),
                    if (completions > 0)
                      const Positioned(
                        right: 0,
                        top: 0,
                        child: Icon(
                          Icons.verified_rounded,
                          color: Color(0xFF42B96A),
                          size: 30,
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                game.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                  color: soon ? const Color(0xFF7D8E99) : OceanColors.ink,
                  fontSize: 16,
                  height: 1.1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              footer,
            ],
          ),
        ),
      ),
    );
  }
}

class _GameArt extends StatelessWidget {
  const _GameArt({required this.game, required this.size, this.dimmed = false});

  final GameInfo game;
  final double size;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final art = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.lerp(game.world.color, Colors.white, .72),
      ),
      child: Center(
        child: SeaItemArt(game.art ?? game.world.emblem, size: size * .78),
      ),
    );
    if (!dimmed) return art;
    return Opacity(
      opacity: .55,
      child: ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          .33, .33, .33, 0, 20, //
          .33, .33, .33, 0, 20, //
          .33, .33, .33, 0, 30, //
          0, 0, 0, 1, 0,
        ]),
        child: art,
      ),
    );
  }
}

class _LockBadge extends StatelessWidget {
  const _LockBadge();

  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      color: const Color(0xFF5E7A8C),
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 3),
    ),
    child: const Icon(Icons.lock_rounded, color: Colors.white, size: 19),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.text,
    required this.color,
    required this.ink,
    this.icon,
  });

  final String text;
  final Color color;
  final Color ink;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) Icon(icon, color: ink, size: 22),
        Text(
          text,
          style: TextStyle(
            color: ink,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({
    required this.label,
    required this.art,
    required this.onTap,
  });

  final String label;
  final SeaItem art;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 16, 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .94),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFB98CF0), width: 3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SeaItemArt(art, size: 40),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: OceanColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    ),
  );
}
