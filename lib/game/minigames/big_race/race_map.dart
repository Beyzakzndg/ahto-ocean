part of 'big_race_page.dart';

/// 50 seviyelik yarış haritası: her dünya bir sayfa, seviyeler kıvrılan bir
/// yol üzerinde. Kilitli seviyede kilit, bitmiş seviyede yıldızlar, her 5
/// seviyede hediye kutusu görünür.
class _RaceMap extends StatefulWidget {
  const _RaceMap({
    required this.time,
    required this.onBack,
    required this.onSelect,
  });

  final double time;
  final VoidCallback onBack;
  final ValueChanged<int> onSelect;

  @override
  State<_RaceMap> createState() => _RaceMapState();
}

class _RaceMapState extends State<_RaceMap> {
  ScrollController? _scroll;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  /// Seviyenin dünya sayfası içindeki konumu (0..1).
  static Offset _nodeAt(int stage) {
    final k = stage - 1; // 0..9
    final x = .08 + k * .093;
    final y = .5 + math.sin(k * .9) * .26;
    return Offset(x, y);
  }

  @override
  Widget build(BuildContext context) {
    final services = GameServicesScope.of(context);
    final race = services.race;
    final current = race.currentLevel;
    return Column(
      children: [
        GameTopBar(
          title: 'Büyük Okyanus Yarışı',
          subtitle: 'Bir seviye seç',
          onBack: widget.onBack,
          trailing: _TotalStars(stars: race.totalStars),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              final pageW = c.maxWidth;
              final h = c.maxHeight;
              final world = (current - 1) ~/ 10;
              _scroll ??= ScrollController(initialScrollOffset: world * pageW);
              return ListView.builder(
                key: const Key('race_map'),
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                physics: const PageScrollPhysics(),
                itemCount: RaceWorld.values.length,
                itemBuilder: (context, wi) {
                  final rw = RaceWorld.values[wi];
                  final node = math.min(pageW * .085, h * .17);
                  return SizedBox(
                    width: pageW,
                    height: h,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _MapPagePainter(
                              world: rw,
                              time: widget.time,
                              path: [
                                for (var s = 1; s <= 10; s++)
                                  Offset(
                                    _nodeAt(s).dx * pageW,
                                    _nodeAt(s).dy * h,
                                  ),
                              ],
                              doneUpTo: (current - 1 - wi * 10).clamp(0, 10),
                            ),
                          ),
                        ),
                        // Dünya adı rozeti
                        Positioned(
                          left: 20,
                          top: 10,
                          child: _WorldBadge(world: rw),
                        ),
                        for (var s = 1; s <= 10; s++)
                          _node(
                            race,
                            wi * 10 + s,
                            Offset(_nodeAt(s).dx * pageW, _nodeAt(s).dy * h),
                            node,
                            current,
                          ),
                        if (current >= wi * 10 + 1 && current <= wi * 10 + 10)
                          Positioned.fill(
                            child: GuideHand.tap(
                              at: Offset(
                                _nodeAt(current - wi * 10).dx * pageW,
                                _nodeAt(current - wi * 10).dy * h,
                              ),
                              visible: !race.isCleared(1),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _node(
    RaceService race,
    int n,
    Offset at,
    double size,
    int current,
  ) {
    final unlocked = race.isUnlocked(n);
    final stars = race.starsOf(n);
    final isCurrent = n == current && unlocked;
    final gift = RaceLevels.gifts[n];
    final pulse = isCurrent ? 1 + math.sin(widget.time * 4) * .06 : 1.0;
    final world = RaceLevels.level(n).world;
    return Positioned(
      left: at.dx - size / 2,
      top: at.dy - size / 2,
      width: size,
      height: size * 1.55,
      child: GestureDetector(
        key: Key('race_level_$n'),
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onSelect(n),
        child: Column(
          children: [
            Transform.scale(
              scale: pulse,
              child: Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-.3, -.4),
                    colors: unlocked
                        ? [
                            Colors.white,
                            world.accent,
                            Color.lerp(world.accent, Colors.black, .3)!,
                          ]
                        : const [
                            Color(0xFFE3E7EE),
                            Color(0xFFB5BDC9),
                            Color(0xFF8A94A3),
                          ],
                    stops: const [0, .5, 1],
                  ),
                  border: Border.all(
                    color: isCurrent ? const Color(0xFFFFE27A) : Colors.white,
                    width: isCurrent ? 6 : 4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isCurrent
                          ? const Color(0xAAFFE27A)
                          : const Color(0x44000000),
                      blurRadius: isCurrent ? 18 : 8,
                    ),
                  ],
                ),
                child: unlocked
                    ? Text(
                        '$n',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: size * .38,
                          fontWeight: FontWeight.w900,
                          shadows: const [
                            Shadow(color: Color(0x66000000), blurRadius: 4),
                          ],
                        ),
                      )
                    : Icon(
                        Icons.lock_rounded,
                        color: Colors.white,
                        size: size * .45,
                      ),
              ),
            ),
            SizedBox(
              height: size * .5,
              child: gift != null && !race.giftClaimed(n)
                  ? Icon(
                      Icons.card_giftcard_rounded,
                      color: const Color(0xFFFF6F91),
                      size: size * .45,
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var k = 0; k < 3; k++)
                          Icon(
                            Icons.star_rounded,
                            size: size * .28,
                            color: k < stars
                                ? const Color(0xFFFFC93C)
                                : Colors.white.withValues(alpha: .45),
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

class _MapPagePainter extends CustomPainter {
  _MapPagePainter({
    required this.world,
    required this.time,
    required this.path,
    required this.doneUpTo,
  });

  final RaceWorld world;
  final double time;
  final List<Offset> path;
  final int doneUpTo;

  @override
  void paint(Canvas canvas, Size size) {
    paintRaceBackdrop(canvas, size, world, world.index * 600.0, time);
    // Seviyeleri birleştiren noktalı yol
    final dot = Paint()..color = Colors.white.withValues(alpha: .85);
    final done = Paint()..color = const Color(0xFFFFE27A);
    for (var i = 0; i < path.length - 1; i++) {
      final a = path[i], b = path[i + 1];
      final steps = ((b - a).distance / 22).floor();
      for (var k = 1; k < steps; k++) {
        final p = Offset.lerp(a, b, k / steps)!;
        canvas.drawCircle(p, 5, i < doneUpTo - 1 ? done : dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MapPagePainter old) =>
      old.time != time || old.doneUpTo != doneUpTo;
}

class _WorldBadge extends StatelessWidget {
  const _WorldBadge({required this.world});

  final RaceWorld world;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 18, 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .9),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: world.accent, width: 4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(world.icon, color: world.accent, size: 32),
          const SizedBox(width: 8),
          Text(
            world.title,
            style: const TextStyle(
              color: OceanColors.ink,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalStars extends StatelessWidget {
  const _TotalStars({required this.stars});

  final int stars;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: Color(0xFFFFC93C), size: 34),
          const SizedBox(width: 4),
          Text(
            '$stars',
            key: const Key('race_total_stars'),
            style: const TextStyle(
              color: OceanColors.ink,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
