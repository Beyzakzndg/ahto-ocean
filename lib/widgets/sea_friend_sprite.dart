import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/sea_friend.dart';
import 'ahto_character.dart';
import 'dressed_ahto.dart';

/// Karakterin hareket biçimi.
enum FriendMood { idle, swim, happy }

/// Balina, orka ve yunus için katmanlı (gövde + kuyruk) hareketli sprite.
/// Kuyruk kendi bağlantı noktası çevresinde sallanır, gözler kırpılır,
/// gövde süzülür. Ahto için kıyafetli [DressedAhto] kullanılır.
class SeaFriendSprite extends StatefulWidget {
  const SeaFriendSprite({
    super.key,
    required this.friend,
    this.size = 220,
    this.mood = FriendMood.idle,
    this.flip = false,
    this.seed = 0,
  });

  final SeaFriend friend;
  final double size;
  final FriendMood mood;

  /// true ise karakter sola bakar.
  final bool flip;

  /// Aynı ekrandaki karakterlerin hareketleri aynı anda olmasın diye.
  final int seed;

  @override
  State<SeaFriendSprite> createState() => _SeaFriendSpriteState();
}

class _SeaFriendSpriteState extends State<SeaFriendSprite>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final friend = widget.friend;
    final base = friend.assetBase;
    if (base == null) {
      return SizedBox.square(
        dimension: widget.size,
        child: Center(
          child: DressedAhto(
            size: widget.size * .9,
            flip: widget.flip,
            mood: switch (widget.mood) {
              FriendMood.idle => AhtoMood.idle,
              FriendMood.swim => AhtoMood.swim,
              FriendMood.happy => AhtoMood.celebrate,
            },
          ),
        ),
      );
    }
    final size = widget.size;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _clock,
        builder: (context, _) {
          final t = _clock.value * 12 + widget.seed * 1.37;
          final (tailSpeed, tailAmp, bobAmp, bobSpeed) = switch (widget.mood) {
            FriendMood.idle => (2.2, .16, .025, 1.3),
            FriendMood.swim => (7.0, .32, .035, 3.5),
            FriendMood.happy => (5.0, .28, .07, 4.2),
          };
          final tail = math.sin(t * tailSpeed) * tailAmp;
          final bob = math.sin(t * bobSpeed) * bobAmp * size;
          final tilt = switch (widget.mood) {
            FriendMood.happy => math.sin(t * 4.2) * .12,
            FriendMood.swim => math.sin(t * 3.5 + 1) * .05,
            FriendMood.idle => math.sin(t * 1.3 + .5) * .03,
          };
          // Her ~4 saniyede bir 0.16 sn göz kırpma.
          final blinkPhase = (t / 4.1) % 1;
          final blinking =
              blinkPhase > .96 || widget.mood == FriendMood.happy && t % 3 < .6;
          final pivot = Alignment(
            friend.tailPivot.dx * 2 - 1,
            friend.tailPivot.dy * 2 - 1,
          );
          Widget body = Stack(
            children: [
              Positioned.fill(
                child: Transform.rotate(
                  angle: tail,
                  alignment: pivot,
                  child: Image.asset(
                    '${base}_tail.png',
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
              Positioned.fill(
                child: Image.asset(
                  blinking ? '${base}_blink.png' : '$base.png',
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ],
          );
          body = Transform.rotate(angle: tilt, child: body);
          if (widget.flip) {
            body = Transform(
              alignment: Alignment.center,
              transform: Matrix4.diagonal3Values(-1, 1, 1),
              child: body,
            );
          }
          return SizedBox.square(
            dimension: size,
            child: Transform.translate(offset: Offset(0, bob), child: body),
          );
        },
      ),
    );
  }
}
