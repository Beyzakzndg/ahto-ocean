import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../../services/audio_service.dart';
import '../../../widgets/sea_art.dart';

/// Kaçıncı seviyede olunduğunu yazısız gösteren noktalar: geçilen seviyeler
/// altın yıldız, şimdiki seviye büyük ve parlayan, sıradakiler soluk.
class LevelDots extends StatelessWidget {
  const LevelDots({super.key, required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('level_dots'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .88),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                width: i == current ? 30 : 22,
                height: i == current ? 30 : 22,
                child: CustomPaint(
                  painter: _DotPainter(
                    state: i < current
                        ? _DotState.done
                        : i == current
                        ? _DotState.now
                        : _DotState.next,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

enum _DotState { done, now, next }

class _DotPainter extends CustomPainter {
  _DotPainter({required this.state});

  final _DotState state;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    if (state == _DotState.done) {
      canvas.drawPath(
        starPath(c, r, r * .48, 5),
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFFFFF3A8), Color(0xFFFFC21A), Color(0xFFE08A00)],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
      return;
    }
    final now = state == _DotState.now;
    canvas.drawCircle(
      c,
      r * .9,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.35),
          colors: now
              ? const [Color(0xFFFFFFFF), Color(0xFF7FD6FF), Color(0xFF2A8FD8)]
              : const [Color(0xFFFFFFFF), Color(0xFFD8E4EC), Color(0xFFAFC2CF)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    if (now) {
      canvas.drawCircle(
        c,
        r * .9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DotPainter old) => old.state != state;
}

/// Bir seviye bittiğinde ekranı kısa süre kaplayan kutlama: dönen büyük
/// yıldız ve konfeti. Kendiliğinden kapanır ve [onDone] çağrılır; çocuğun
/// bir şey okuması veya düğmeye basması gerekmez (dokununca da geçer).
class LevelCleared extends StatefulWidget {
  const LevelCleared({super.key, required this.onDone, this.stars = 1});

  final VoidCallback onDone;

  /// Bu seviyede kazanılan yıldız (1-3); yalnızca görsel.
  final int stars;

  @override
  State<LevelCleared> createState() => _LevelClearedState();
}

class _LevelClearedState extends State<LevelCleared>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    AudioService.instance.play(Sfx.tada);
    _c.forward().whenComplete(_finish);
  }

  void _finish() {
    if (_finished || !mounted) return;
    _finished = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('level_cleared'),
      behavior: HitTestBehavior.opaque,
      onTap: _finish,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _ClearedPainter(t: _c.value, stars: widget.stars),
        ),
      ),
    );
  }
}

class _ClearedPainter extends CustomPainter {
  _ClearedPainter({required this.t, required this.stars});

  final double t;
  final int stars;

  @override
  void paint(Canvas canvas, Size size) {
    final fade = t < .12 ? t / .12 : (t > .85 ? (1 - t) / .15 : 1.0);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0B3B5C).withValues(alpha: .35 * fade),
    );
    final c = size.center(Offset.zero);
    final base = math.min(size.width, size.height) * .17;
    // Konfeti.
    final rnd = math.Random(7);
    const colors = [
      Color(0xFFFF6B8B),
      Color(0xFFFFC93C),
      Color(0xFF4FC3F7),
      Color(0xFF7ED957),
      Color(0xFFB39DDB),
    ];
    for (var i = 0; i < 40; i++) {
      final a = rnd.nextDouble() * math.pi * 2;
      final speed = .6 + rnd.nextDouble();
      final d = Curves.easeOut.transform(t) * base * 3.2 * speed;
      final p = c + Offset(math.cos(a) * d, math.sin(a) * d + t * t * base);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(a + t * 8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 12, height: 7),
          const Radius.circular(2),
        ),
        Paint()..color = colors[i % colors.length].withValues(alpha: fade),
      );
      canvas.restore();
    }
    // Yıldızlar: ortadaki büyük, yanlardakiler kazanılana göre.
    final pop = Curves.elasticOut.transform(math.min(1.0, t * 1.8));
    for (var i = 0; i < 3; i++) {
      final lit = i == 1 || (i == 0 && stars >= 2) || (i == 2 && stars >= 3);
      final dx = (i - 1) * base * 1.25;
      final dy = i == 1 ? -base * .25 : 0.0;
      final r = (i == 1 ? base : base * .7) * pop;
      if (r <= 0) continue;
      final center = c + Offset(dx, dy);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(math.sin(t * math.pi * 2) * .12);
      final path = starPath(Offset.zero, r, r * .5, 5);
      canvas.drawShadow(path, Colors.black, 6, false);
      canvas.drawPath(
        path,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.3, -.4),
            colors: lit
                ? const [
                    Color(0xFFFFFBD0),
                    Color(0xFFFFC93C),
                    Color(0xFFE08A00),
                  ]
                : const [
                    Color(0xFFFFFFFF),
                    Color(0xFFCFDCE4),
                    Color(0xFF9FB3C2),
                  ],
          ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.white.withValues(alpha: .9 * fade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ClearedPainter old) => old.t != t;
}

/// Çok seviyeli oyunların ortak durumu: seviye sayacı ve seviye arası
/// kutlamanın gösterilip gösterilmediği.
mixin LevelFlow<T extends StatefulWidget> on State<T> {
  int get levelCount;
  int level = 0;
  bool between = false;
  bool allDone = false;

  /// Yeni seviyenin hazırlığı (nesneleri yeniden kur).
  void setUpLevel(int level);

  /// Oyun bir seviyeyi bitirdiğinde çağırır.
  void levelFinished() {
    if (between || allDone) return;
    if (level + 1 >= levelCount) {
      setState(() => allDone = true);
    } else {
      setState(() => between = true);
    }
  }

  void nextLevel() {
    if (!between) return;
    setState(() {
      between = false;
      level++;
      setUpLevel(level);
    });
  }

  /// Kutlama katmanı; [between] değilse boş.
  Widget levelOverlay() => between
      ? Positioned.fill(child: LevelCleared(onDone: nextLevel))
      : const Positioned(left: 0, top: 0, child: SizedBox.shrink());

  /// Üst ortadaki seviye noktaları.
  Widget levelBadge() => Positioned(
    top: 8,
    left: 0,
    right: 0,
    child: Center(
      child: LevelDots(
        count: levelCount,
        current: allDone ? levelCount : level,
      ),
    ),
  );
}

/// Çok eski bir an: "henüz olmadı" anlamında kullanılır.
const longAgo = Duration(days: -1);

/// Karelerle ilerleyen oyun saati. `DateTime.now()` yerine kullanılır:
/// animasyonlarla aynı zamanda ilerler, testlerde sahte zamanla çalışır.
/// `with TickerProviderStateMixin, GameClock<...>` sırasıyla eklenmelidir.
mixin GameClock<T extends StatefulWidget> on State<T>, TickerProvider {
  Duration gameNow = Duration.zero;
  Ticker? _gameTicker;

  @override
  void initState() {
    super.initState();
    _gameTicker = createTicker((elapsed) => gameNow = elapsed)..start();
  }

  @override
  void dispose() {
    _gameTicker?.dispose();
    super.dispose();
  }

  /// [at] anından bu yana geçen milisaniye.
  int msSince(Duration at) => (gameNow - at).inMilliseconds;
}
