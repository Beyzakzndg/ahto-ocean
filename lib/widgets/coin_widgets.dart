import 'package:material_ui/material_ui.dart';

import '../app/ocean_theme.dart';
import '../services/game_services.dart';
import 'sea_art.dart';

/// Kabartmalı, yıldızlı oyun altını.
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: const CustomPaint(painter: _CoinPainter()),
  );
}

class _CoinPainter extends CustomPainter {
  const _CoinPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
      c + Offset(0, r * .08),
      r,
      Paint()..color = const Color(0xFFC98512),
    );
    canvas.drawCircle(
      c,
      r * .96,
      shaded(
        Rect.fromCircle(center: c, radius: r),
        const Color(0xFFFFF09A),
        const Color(0xFFF0AE24),
      ),
    );
    canvas.drawCircle(
      c,
      r * .7,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .1
        ..color = const Color(0xFFDB9419),
    );
    canvas.drawPath(
      starPath(c, r * .42, r * .19, 5),
      Paint()..color = const Color(0xFFFFF6C4),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(-r * .4, -r * .45),
        width: r * .5,
        height: r * .26,
      ),
      Paint()..color = Colors.white.withValues(alpha: .55),
    );
  }

  @override
  bool shouldRepaint(covariant _CoinPainter oldDelegate) => false;
}

/// Ekranın üstündeki altın sayacı; bakiye değişince sayı yumuşakça sayar.
class CoinCounter extends StatelessWidget {
  const CoinCounter({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final coins = GameServicesScope.of(context).economy.coins;
    return Semantics(
      label: '$coins altın',
      child: Container(
        key: const Key('coin_counter'),
        padding: EdgeInsets.fromLTRB(8, 6, compact ? 16 : 20, 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .94),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: OceanColors.yellow, width: 4),
          boxShadow: const [
            BoxShadow(color: Color(0x33003B55), blurRadius: 12),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CoinIcon(size: compact ? 32 : 40),
            const SizedBox(width: 8),
            TweenAnimationBuilder<double>(
              tween: Tween(end: coins.toDouble()),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOut,
              builder: (context, value, _) => Text(
                '${value.round()}',
                style: TextStyle(
                  color: const Color(0xFFB0700F),
                  fontSize: compact ? 22 : 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Altın fiyat etiketi.
class PriceTag extends StatelessWidget {
  const PriceTag({super.key, required this.price, this.affordable = true});

  final int price;
  final bool affordable;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 4, 12, 4),
      decoration: BoxDecoration(
        color: affordable ? const Color(0xFFFFF1C2) : const Color(0xFFE9EEF2),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CoinIcon(size: 24),
          const SizedBox(width: 5),
          Text(
            '$price',
            style: TextStyle(
              color: affordable
                  ? const Color(0xFFB0700F)
                  : const Color(0xFF7D8E99),
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
