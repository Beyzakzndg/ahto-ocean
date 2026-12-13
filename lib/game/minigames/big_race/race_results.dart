part of 'big_race_page.dart';

/// Yarış sonu: madalya, yıldızlar, toplananlar, hediye ve üç büyük düğme
/// (tekrar oyna, sonraki seviye, ana menü). Yazı okumadan anlaşılır:
/// her düğmede büyük bir simge var.
class _RaceResults extends StatelessWidget {
  const _RaceResults({
    required this.level,
    required this.result,
    required this.collected,
    required this.onReplay,
    required this.onNext,
    required this.onHome,
  });

  final RaceLevel level;
  final RaceResult result;
  final Map<RacePickup, int> collected;
  final VoidCallback onReplay;
  final VoidCallback? onNext;
  final VoidCallback onHome;

  static const _medalColors = [
    Color(0xFFE59A5C), // bronz
    Color(0xFFCFD8E3), // gümüş
    Color(0xFFFFC93C), // altın
  ];

  @override
  Widget build(BuildContext context) {
    final medal = _medalColors[(result.stars - 1).clamp(0, 2)];
    final gift = result.gift;
    return ColoredBox(
      color: const Color(0x88062A44),
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: .6, end: 1),
          duration: const Duration(milliseconds: 600),
          curve: Curves.elasticOut,
          builder: (context, s, child) =>
              Transform.scale(scale: s, child: child),
          child: LayoutBuilder(
            builder: (context, c) {
              final compact = c.maxHeight < 560;
              return Container(
                key: const Key('race_results'),
                width: math.min(c.maxWidth * .9, 760),
                padding: EdgeInsets.all(compact ? 14 : 22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(color: level.world.accent, width: 6),
                  boxShadow: const [
                    BoxShadow(color: Color(0x55000000), blurRadius: 30),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _Medal(color: medal, place: 1),
                        const SizedBox(width: 14),
                        for (var k = 0; k < 3; k++)
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: Duration(milliseconds: 500 + k * 350),
                            curve: Curves.elasticOut,
                            builder: (context, v, _) => Transform.scale(
                              scale: k < result.stars ? v : 1,
                              child: Icon(
                                Icons.star_rounded,
                                key: k < result.stars
                                    ? Key('result_star_$k')
                                    : null,
                                size: compact ? 58 : 76,
                                color: k < result.stars
                                    ? const Color(0xFFFFC93C)
                                    : const Color(0xFFDDE3EA),
                              ),
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: compact ? 6 : 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        _Chip(
                          icon: const CoinIcon(size: 32),
                          text: '+${result.coins + result.giftCoins}',
                          color: const Color(0xFFFFF1C2),
                        ),
                        _Chip(
                          icon: const _MiniPickup(RacePickup.rainbowStar),
                          text: '${collected[RacePickup.rainbowStar] ?? 0}',
                          color: const Color(0xFFFFE6F6),
                        ),
                        _Chip(
                          icon: const _MiniPickup(RacePickup.pearl),
                          text: '${collected[RacePickup.pearl] ?? 0}',
                          color: const Color(0xFFF1EAFF),
                        ),
                      ],
                    ),
                    if (gift != null) ...[
                      SizedBox(height: compact ? 8 : 14),
                      _GiftReveal(gift: gift, giftCoins: result.giftCoins),
                    ],
                    SizedBox(height: compact ? 10 : 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _RoundButton(
                          key: const Key('race_replay'),
                          icon: Icons.replay_rounded,
                          label: 'Tekrar',
                          color: const Color(0xFF38C6E8),
                          onTap: onReplay,
                        ),
                        if (onNext != null)
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              _RoundButton(
                                key: const Key('race_next'),
                                icon: Icons.arrow_forward_rounded,
                                label: 'Sonraki',
                                color: const Color(0xFF4FCB6E),
                                big: true,
                                onTap: onNext!,
                              ),
                              const Positioned.fill(child: GuideTapOverlay()),
                            ],
                          ),
                        _RoundButton(
                          key: const Key('race_home'),
                          icon: Icons.home_rounded,
                          label: 'Menü',
                          color: OceanColors.coral,
                          onTap: onHome,
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GiftReveal extends StatelessWidget {
  const _GiftReveal({required this.gift, required this.giftCoins});

  final RaceGift gift;
  final int giftCoins;

  @override
  Widget build(BuildContext context) {
    final itemId = gift.itemId;
    final showItem = itemId != null && gift.kind == RaceGiftKind.item;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeOutBack,
      builder: (context, v, _) => Container(
        key: const Key('race_gift'),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFE6F6), Color(0xFFFFF4C2)],
          ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xFFFF8FD8), width: 4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.rotate(
              angle: math.sin(v * math.pi * 4) * .2 * (1 - v),
              child: const Icon(
                Icons.card_giftcard_rounded,
                color: Color(0xFFFF6F91),
                size: 48,
              ),
            ),
            const SizedBox(width: 10),
            Opacity(
              opacity: v.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: .5 + v * .5,
                child: showItem
                    ? ShopItemArt(itemId, size: 76, animate: true)
                    : const _CoinPile(),
              ),
            ),
            if (giftCoins > 0) ...[
              const SizedBox(width: 8),
              Text(
                '+$giftCoins',
                style: const TextStyle(
                  color: Color(0xFFB0700F),
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Altın yığını (hediye altınları için).
class _CoinPile extends StatelessWidget {
  const _CoinPile();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 80,
      height: 64,
      child: Stack(
        children: [
          Positioned(left: 0, bottom: 0, child: CoinIcon(size: 40)),
          Positioned(left: 30, bottom: 0, child: CoinIcon(size: 40)),
          Positioned(left: 15, bottom: 20, child: CoinIcon(size: 40)),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text, required this.color});

  final Widget icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 36, height: 36, child: Center(child: icon)),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: OceanColors.ink,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.big = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final s = big ? 96.0 : 78.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: s,
              height: s,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                border: Border.all(color: Colors.white, width: 5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x44000000),
                    blurRadius: 10,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: s * .58),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: Color.lerp(color, Colors.black, .35),
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Üst çubukta toplananlar: gökkuşağı yıldızı, inci ve altın.
class _PickupCounter extends StatelessWidget {
  const _PickupCounter({required this.collected});

  final Map<RacePickup, int> collected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final kind in const [
            RacePickup.rainbowStar,
            RacePickup.pearl,
            RacePickup.coin,
          ]) ...[
            _MiniPickup(kind),
            const SizedBox(width: 2),
            Text(
              '${collected[kind] ?? 0}',
              key: kind == RacePickup.rainbowStar
                  ? const Key('race_stars')
                  : null,
              style: const TextStyle(
                color: OceanColors.ink,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _MiniPickup extends StatelessWidget {
  const _MiniPickup(this.kind);

  final RacePickup kind;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 30,
      child: CustomPaint(painter: _MiniPickupPainter(kind)),
    );
  }
}

class _MiniPickupPainter extends CustomPainter {
  _MiniPickupPainter(this.kind);

  final RacePickup kind;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * .42;
    switch (kind) {
      case RacePickup.rainbowStar:
        final path = starPath(c, r * 1.1, r * .5, 5);
        canvas.drawPath(
          path,
          Paint()
            ..shader = const SweepGradient(
              colors: [
                Color(0xFFFF6F91),
                Color(0xFFFFC93C),
                Color(0xFF4FCB6E),
                Color(0xFF38C6E8),
                Color(0xFF9B8CFF),
                Color(0xFFFF6F91),
              ],
            ).createShader(Rect.fromCircle(center: c, radius: r)),
        );
      case RacePickup.pearl:
        canvas.drawCircle(
          c,
          r * .85,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-.35, -.45),
              colors: [Colors.white, Color(0xFFE6DAFF), Color(0xFFB9A3E0)],
            ).createShader(Rect.fromCircle(center: c, radius: r)),
        );
      case RacePickup.coin:
        canvas.drawCircle(
          c,
          r * .85,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-.3, -.4),
              colors: [Color(0xFFFFF4B0), Color(0xFFFFC93C), Color(0xFFD98A14)],
            ).createShader(Rect.fromCircle(center: c, radius: r)),
        );
      case RacePickup.boost:
        canvas.drawCircle(c, r, Paint()..color = const Color(0xFF7FF3FF));
    }
  }

  @override
  bool shouldRepaint(covariant _MiniPickupPainter old) => old.kind != kind;
}

/// Seçim ekranında seviye rozeti: dünya simgesi ve en iyi yıldızlar.
class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.level});

  final RaceLevel level;

  @override
  Widget build(BuildContext context) {
    final stars = GameServicesScope.of(context).race.starsOf(level.number);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(level.world.icon, color: level.world.accent, size: 30),
          const SizedBox(width: 6),
          for (var k = 0; k < 3; k++)
            Icon(
              Icons.star_rounded,
              size: 26,
              color: k < stars
                  ? const Color(0xFFFFC93C)
                  : const Color(0xFFDDE3EA),
            ),
        ],
      ),
    );
  }
}
