import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/guide_hand.dart';
import '../../../widgets/sea_art.dart';
import '../common/mini_game_shell.dart';

/// Balık Besleme: suya dokun, yem tanecikleri yavaşça batar; en yakın
/// balık yüzüp yer. Her balık üç lokmada doyar ve neşeyle büyür.
/// Açlık cezası yoktur; balıklar yalnızca sevinir.
class FishFeedingPage extends StatefulWidget {
  const FishFeedingPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<FishFeedingPage> createState() => _FishFeedingPageState();
}

class _Fish {
  _Fish(this.pos, this.color, this.phase);
  Offset pos; // 0..1
  final Color color;
  final double phase;
  int bites = 0;
  bool facingLeft = true;
  double munch = 0;
}

class _Flake {
  _Flake(this.pos, this.color);
  Offset pos;
  final Color color;
}

class _FishFeedingPageState extends State<FishFeedingPage>
    with SingleTickerProviderStateMixin {
  static const full = 3;
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 30),
  )..repeat();
  final _fish = <_Fish>[
    _Fish(const Offset(.25, .55), const Color(0xFFFF8A65), 0),
    _Fish(const Offset(.5, .7), const Color(0xFFFFD54F), 1.7),
    _Fish(const Offset(.72, .45), const Color(0xFF9575CD), 3.1),
    _Fish(const Offset(.4, .35), const Color(0xFF4FC3F7), 4.4),
  ];
  final _flakes = <_Flake>[];
  final _rng = math.Random();
  double _lastT = 0;
  Size _size = Size.zero;
  bool _fedOnce = false;

  @override
  void initState() {
    super.initState();
    _clock.addListener(_tick);
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _drop(Offset local) {
    if (_size == Size.zero) return;
    AudioService.instance.play(Sfx.drop, volume: .5, gapMs: 120);
    final p = Offset(local.dx / _size.width, local.dy / _size.height);
    const colors = [Color(0xFFFFB74D), Color(0xFFE57373), Color(0xFFAED581)];
    for (var i = 0; i < 3; i++) {
      _flakes.add(
        _Flake(
          p +
              Offset(
                (_rng.nextDouble() - .5) * .05,
                (_rng.nextDouble() - .5) * .03,
              ),
          colors[i],
        ),
      );
    }
    _fedOnce = true;
  }

  void _tick() {
    final t = _clock.value * 30;
    var dt = t - _lastT;
    if (dt < 0) dt += 30;
    _lastT = t;
    dt = math.min(dt, .05);
    for (final f in _flakes) {
      f.pos = Offset(
        f.pos.dx + math.sin(t * 3 + f.pos.dy * 20) * dt * .01,
        math.min(.9, f.pos.dy + dt * .06),
      );
    }
    final aspect = _size.height == 0 ? 1.0 : _size.width / _size.height;
    for (final fish in _fish) {
      fish.munch = math.max(0, fish.munch - dt * 3);
      Offset target;
      _Flake? food;
      if (fish.bites < full && _flakes.isNotEmpty) {
        food = _flakes.reduce(
          (a, b) =>
              (a.pos - fish.pos).distance < (b.pos - fish.pos).distance ? a : b,
        );
        target = food.pos;
      } else {
        // Gezinme (doymuşlar daha neşeli daireler çizer)
        final r = fish.bites >= full ? .12 : .08;
        target = Offset(
          .5 + math.cos(t * .35 + fish.phase) * (.3 + r),
          .5 + math.sin(t * .5 + fish.phase * 2) * r * 2,
        );
      }
      final d = target - fish.pos;
      final speed = food != null ? .28 : .12;
      final step = math.min(d.distance, dt * speed);
      if (d.distance > .001) {
        fish.pos += d / d.distance * step;
        if (d.dx.abs() > .004) fish.facingLeft = d.dx < 0;
      }
      if (food != null) {
        final dx = (food.pos.dx - fish.pos.dx) * aspect;
        final dy = food.pos.dy - fish.pos.dy;
        if (math.sqrt(dx * dx + dy * dy) < .05) {
          _flakes.remove(food);
          fish.bites++;
          fish.munch = 1;
          AudioService.instance.play(Sfx.munch, volume: .7, gapMs: 90);
          if (fish.bites == full) {
            AudioService.instance.play(Sfx.giggle);
            AudioService.instance.play(Sfx.sparkle, volume: .6);
          }
        }
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final fed = _fish.where((f) => f.bites >= full).length;
    return MiniGameShell(
      region: widget.region,
      done: fed == _fish.length,
      progress:
          _fish.fold<int>(0, (a, f) => a + math.min(full, f.bites)) /
          (full * _fish.length),
      depth: 2,
      doneMessage: 'Balıklar mutlu!',
      doneDetail: 'Hepsinin karnı doydu.',
      child: LayoutBuilder(
        builder: (context, c) {
          _size = c.biggest;
          final w = _size.width;
          final h = _size.height;
          final t = _clock.value * 30;
          final fishSize = math.min(w * .14, h * .24);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _drop(d.localPosition),
            child: Stack(
              children: [
                Positioned(
                  left: w * .04,
                  bottom: 0,
                  child: const SeaItemArt(SeaItem.coralBush, size: 150),
                ),
                Positioned(
                  right: w * .05,
                  bottom: 0,
                  child: const SeaItemArt(SeaItem.seaweed, size: 140),
                ),
                // Yem kabı
                Positioned(
                  right: 20,
                  top: 10,
                  child: Transform.rotate(
                    angle: math.sin(t * 2) * .08 - .3,
                    child: const _FoodShaker(),
                  ),
                ),
                for (final f in _flakes)
                  Positioned(
                    left: f.pos.dx * w - 6,
                    top: f.pos.dy * h - 6,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: f.color,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
                for (final fish in _fish) _fishWidget(fish, fishSize, w, h, t),
                if (!_fedOnce)
                  Positioned.fill(
                    child: GuideHand.tap(at: Offset(w * .5, h * .25)),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _fishWidget(_Fish fish, double base, double w, double h, double t) {
    final grow = 1 + math.min(full, fish.bites) * .1;
    final s = base * grow * (1 + fish.munch * .12);
    final happy = fish.bites >= full;
    return Positioned(
      left: fish.pos.dx * w - s / 2,
      top: fish.pos.dy * h - s / 2,
      width: s,
      height: s,
      child: IgnorePointer(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            SeaCreatureView(
              kind: CreatureKind.fish,
              color: fish.color,
              size: s,
              happy: happy || fish.munch > 0,
              facingLeft: fish.facingLeft,
              bob: false,
            ),
            // Karın göstergesi: üç minik kalp
            Positioned(
              left: 0,
              right: 0,
              top: -14,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < full; i++)
                    Icon(
                      Icons.favorite_rounded,
                      size: 16,
                      color: i < fish.bites
                          ? const Color(0xFFFF6B8B)
                          : Colors.white.withValues(alpha: .55),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FoodShaker extends StatelessWidget {
  const _FoodShaker();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 70,
    height: 100,
    child: CustomPaint(painter: _ShakerPainter()),
  );
}

class _ShakerPainter extends CustomPainter {
  const _ShakerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(8, 24, size.width - 16, size.height - 28),
      const Radius.circular(16),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFD180), Color(0xFFFF8A65)],
        ).createShader(body.outerRect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, 8, size.width - 8, 20),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF4FC3F7),
    );
    final hole = Paint()..color = const Color(0xFF0277BD);
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(Offset(18 + i * 17.0, 18), 3, hole);
    }
    canvas.drawRect(
      Rect.fromLTWH(16, 36, 8, size.height * .45),
      Paint()..color = Colors.white.withValues(alpha: .45),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
