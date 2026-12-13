import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/guide_hand.dart';
import '../common/levels.dart';
import '../common/mini_game_shell.dart';
import '../common/sprites.dart';

/// Dondurma Hazırlama: müşterinin baloncuğunda istediği dondurmayı gör,
/// aynı renkteki kaplara sırayla dokunup topları külaha koy, sonra
/// dondurmayı müşteriye uzat. Yanlış kap yalnızca kıpırdar; ceza yoktur.
class IceCreamPage extends StatefulWidget {
  const IceCreamPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<IceCreamPage> createState() => _IceCreamPageState();
}

/// Lezzetler: çilek, çikolata, vanilya, nane, yaban mersini.
const iceCreamFlavors = [
  Color(0xFFFF9EB8),
  Color(0xFF8B5A3C),
  Color(0xFFFFF1C9),
  Color(0xFF9EE6C0),
  Color(0xFFB59CF0),
];

/// Seviye başına siparişler (her sipariş alttan üste top lezzetleri).
const iceCreamOrders = [
  [
    [0],
    [3],
  ],
  [
    [1, 2],
    [4, 0],
  ],
  [
    [2, 0, 1],
    [3, 4, 2],
  ],
];

/// Müşteriler: sprite adı ve ayna çevrimi.
const _customers = ['turtle', 'crab', 'dolphin', 'ahto', 'whale', 'orca'];

class _IceCreamPageState extends State<IceCreamPage>
    with
        TickerProviderStateMixin,
        GameClock<IceCreamPage>,
        LevelFlow<IceCreamPage> {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  int get levelCount => iceCreamOrders.length;

  int _customer = 0;
  final List<int> _scoops = [];
  final List<Duration> _scoopAt = [];
  int? _wiggle;
  Duration _wiggleAt = longAgo;
  bool _served = false;
  Duration _servedAt = longAgo;
  bool _hover = false;

  List<int> get _order => iceCreamOrders[level][_customer];
  bool get _ready => _scoops.length >= _order.length;
  String get _who => _customers[(level * 2 + _customer) % _customers.length];

  @override
  void setUpLevel(int level) {
    _customer = 0;
    _scoops.clear();
    _scoopAt.clear();
    _served = false;
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _tapTub(int flavor) {
    if (_ready || _served || between) return;
    if (_order[_scoops.length] != flavor) {
      AudioService.instance.play(Sfx.boing, volume: .5);
      setState(() {
        _wiggle = flavor;
        _wiggleAt = gameNow;
      });
      return;
    }
    AudioService.instance.play(Sfx.pop);
    setState(() {
      _scoops.add(flavor);
      _scoopAt.add(gameNow);
    });
    if (_ready) {
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) AudioService.instance.play(Sfx.sparkle);
      });
    }
  }

  void _serve() {
    if (!_ready || _served) return;
    AudioService.instance.play(Sfx.munch);
    AudioService.instance.play(Sfx.coin, volume: .6);
    setState(() {
      _served = true;
      _servedAt = gameNow;
      _hover = false;
    });
    Future.delayed(const Duration(milliseconds: 1300), () {
      if (!mounted) return;
      AudioService.instance.play(Sfx.giggle);
      if (_customer + 1 >= iceCreamOrders[level].length) {
        levelFinished();
      } else {
        setState(() {
          _customer++;
          _scoops.clear();
          _scoopAt.clear();
          _served = false;
        });
      }
    });
  }

  double get _levelProgress {
    final per = iceCreamOrders[level].length;
    final part = _served ? 1.0 : _scoops.length / (_order.length + 1);
    return (_customer + part) / per;
  }

  @override
  Widget build(BuildContext context) {
    return MiniGameShell(
      region: widget.region,
      done: allDone,
      progress: allDone ? 1 : (level + _levelProgress) / levelCount,
      doneMessage: 'Dondurmalar çok lezzetli!',
      doneDetail: 'Bütün müşteriler mutlu oldu.',
      background: CustomPaint(painter: _ParlorBackdrop(_clock)),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final h = c.maxHeight;
          final cone = Offset(w * .42, h * .62);
          final coneS = math.min(h * .4, w * .2);
          final cust = Offset(w * .78, h * .6);
          final custS = math.min(h * .52, w * .28);
          final tubS = math.min(w * .12, h * .2);
          Offset tub(int i) => Offset(w * (.08 + i * .085), h * .86);
          return AnimatedBuilder(
            animation: _clock,
            builder: (context, _) {
              final t = _clock.value * math.pi * 2 * 6;
              final now = gameNow;
              final served = (now - _servedAt).inMilliseconds;
              final happy = _served && served < 1300;
              final next = _ready ? -1 : _order[_scoops.length];
              final arrive = _served
                  ? (served / 1300).clamp(0, 1).toDouble()
                  : 0.0;
              return Stack(
                children: [
                  // Müşteri.
                  Positioned(
                    left: cust.dx - custS / 2 + arrive * arrive * w * .4,
                    top:
                        cust.dy -
                        custS / 2 -
                        (happy
                            ? math.sin(served / 130).abs() * 18
                            : math.sin(t) * 4),
                    width: custS,
                    height: custS,
                    child: _who == 'crab'
                        ? const CrabSprite()
                        : CharacterSprite(_who, flip: _who != 'ahto'),
                  ),
                  // Sipariş baloncuğu.
                  if (!_served)
                    Positioned(
                      key: const Key('order_bubble'),
                      left: cust.dx - custS * .42,
                      top: math.max(4.0, cust.dy - custS * 1.12),
                      width: custS * .62,
                      height: custS * .62,
                      child: CustomPaint(
                        painter: _OrderPainter(
                          order: _order,
                          done: _scoops.length,
                          t: t,
                        ),
                      ),
                    ),
                  Positioned(
                    key: const Key('customer'),
                    left: cust.dx - custS / 2,
                    top: cust.dy - custS / 2,
                    width: custS,
                    height: custS,
                    child: DragTarget<int>(
                      onWillAcceptWithDetails: (_) {
                        setState(() => _hover = true);
                        return true;
                      },
                      onLeave: (_) => setState(() => _hover = false),
                      onAcceptWithDetails: (_) => _serve(),
                      builder: (context, _, _) => _hover
                          ? Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: .25),
                              ),
                            )
                          : const SizedBox.expand(),
                    ),
                  ),
                  // Külah tutucu ve dondurma.
                  Positioned(
                    left: cone.dx - coneS * .5,
                    top: cone.dy - coneS * 1.2,
                    width: coneS,
                    height: coneS * 1.9,
                    child: _served
                        ? const SizedBox.shrink()
                        : Draggable<int>(
                            key: const Key('ice_cream'),
                            data: 0,
                            maxSimultaneousDrags: _ready ? 1 : 0,
                            feedback: SizedBox(
                              width: coneS,
                              height: coneS * 1.9,
                              child: CustomPaint(
                                painter: _IceCreamPainter(
                                  scoops: _scoops,
                                  scoopAt: const [],
                                  cherry: true,
                                  t: t,
                                  now: gameNow,
                                ),
                              ),
                            ),
                            childWhenDragging: const SizedBox.shrink(),
                            child: CustomPaint(
                              painter: _IceCreamPainter(
                                scoops: _scoops,
                                scoopAt: _scoopAt,
                                cherry: _ready,
                                t: t,
                                now: gameNow,
                              ),
                            ),
                          ),
                  ),
                  // Lezzet kapları.
                  for (var i = 0; i < iceCreamFlavors.length; i++)
                    Positioned(
                      left: tub(i).dx - tubS / 2,
                      top:
                          tub(i).dy -
                          tubS / 2 -
                          (next == i ? math.sin(t * 2).abs() * 6 : 0),
                      width: tubS,
                      height: tubS * .8,
                      child: GestureDetector(
                        key: Key('tub_$i'),
                        onTap: () => _tapTub(i),
                        child: Transform.rotate(
                          angle: _wiggle == i
                              ? math.sin(
                                      (now - _wiggleAt).inMilliseconds / 40,
                                    ) *
                                    .2 *
                                    math.max(
                                      0.0,
                                      1 -
                                          (now - _wiggleAt).inMilliseconds /
                                              500,
                                    )
                              : 0,
                          child: CustomPaint(
                            painter: _TubPainter(color: iceCreamFlavors[i]),
                          ),
                        ),
                      ),
                    ),
                  if (!_ready &&
                      level == 0 &&
                      _customer == 0 &&
                      _scoops.isEmpty)
                    Positioned.fill(child: GuideHand.tap(at: tub(next))),
                  if (_ready && !_served && level == 0)
                    Positioned.fill(
                      child: GuideHand.drag(
                        from: cone - Offset(0, coneS * .4),
                        to: cust,
                      ),
                    ),
                  levelBadge(),
                  levelOverlay(),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _ParlorBackdrop extends CustomPainter {
  _ParlorBackdrop(this.clock) : super(repaint: clock);

  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final t = clock.value * math.pi * 2;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF6FD0F2), Color(0xFFB8ECFA), Color(0xFFFFF1D6)],
        ).createShader(Offset.zero & size),
    );
    // Işık hüzmeleri.
    for (var i = 0; i < 4; i++) {
      final x = w * (.15 + i * .25) + math.sin(t + i) * 20;
      final beam = Path()
        ..moveTo(x - 20, 0)
        ..lineTo(x + 20, 0)
        ..lineTo(x + 90, h * .7)
        ..lineTo(x - 10, h * .7)
        ..close();
      canvas.drawPath(
        beam,
        Paint()..color = Colors.white.withValues(alpha: .12),
      );
    }
    // Çizgili tente.
    final awningH = h * .14;
    const stripes = 12;
    for (var i = 0; i < stripes; i++) {
      final x0 = w * i / stripes;
      final rect = Rect.fromLTWH(x0, 0, w / stripes + 1, awningH);
      canvas.drawRect(
        rect,
        Paint()..color = i.isEven ? const Color(0xFFFF8FA8) : Colors.white,
      );
      canvas.drawArc(
        Rect.fromLTWH(x0, awningH - w / stripes / 2, w / stripes, w / stripes),
        0,
        math.pi,
        true,
        Paint()..color = i.isEven ? const Color(0xFFFF8FA8) : Colors.white,
      );
    }
    // Dükkan tabelası: dev dondurma külahı.
    final sign = Offset(w * .12, h * .38);
    final cone = Path()
      ..moveTo(sign.dx - h * .06, sign.dy)
      ..lineTo(sign.dx + h * .06, sign.dy)
      ..lineTo(sign.dx, sign.dy + h * .18)
      ..close();
    canvas.drawPath(cone, Paint()..color = const Color(0xFFE0A35B));
    canvas.drawCircle(
      sign + Offset(0, -h * .03),
      h * .07,
      Paint()..color = const Color(0xFFFF9EB8),
    );
    canvas.drawCircle(
      sign + Offset(-h * .03, -h * .1),
      h * .05,
      Paint()..color = const Color(0xFF9EE6C0),
    );
    canvas.drawCircle(
      sign + Offset(h * .035, -h * .1),
      h * .05,
      Paint()..color = const Color(0xFFFFF1C9),
    );
    // Kum zemin ve tezgah.
    final counter = Rect.fromLTWH(0, h * .74, w * .62, h * .26);
    canvas.drawRect(
      Rect.fromLTWH(0, h * .78, w, h * .22),
      Paint()..color = const Color(0xFFF3D9A4),
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(counter, topRight: const Radius.circular(24)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFE5F3FA)],
        ).createShader(counter),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * .74, w * .62, 10),
      Paint()..color = const Color(0xFF7FD3F2),
    );
    // Yükselen baloncuklar.
    final bubble = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white.withValues(alpha: .7);
    for (var i = 0; i < 10; i++) {
      final x = w * (.05 + i * .1) + math.sin(t * 2 + i) * 10;
      final y = h - ((t * 40 + i * 70) % (h * 1.1));
      canvas.drawCircle(Offset(x, y), 5 + (i % 3) * 3.0, bubble);
    }
  }

  @override
  bool shouldRepaint(covariant _ParlorBackdrop old) => false;
}

/// Dondurma: külah ve üst üste toplar. [scoopAt] boş değilse yeni toplar
/// yukarıdan düşer.
class _IceCreamPainter extends CustomPainter {
  _IceCreamPainter({
    required this.scoops,
    required this.scoopAt,
    required this.cherry,
    required this.t,
    required this.now,
  });

  final List<int> scoops;
  final List<Duration> scoopAt;
  final bool cherry;
  final double t;
  final Duration now;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final coneTop = h * .58;
    final r = w * .3;
    // Külah.
    final cone = Path()
      ..moveTo(w * .18, coneTop)
      ..lineTo(w * .82, coneTop)
      ..lineTo(w * .5, h * .98)
      ..close();
    canvas.drawPath(
      cone,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFC9853F), Color(0xFFF2C27E), Color(0xFFC9853F)],
        ).createShader(Rect.fromLTWH(0, coneTop, w, h - coneTop)),
    );
    canvas.save();
    canvas.clipPath(cone);
    final waffle = Paint()
      ..color = const Color(0x66A0602A)
      ..strokeWidth = 2;
    for (var i = -6; i < 8; i++) {
      final x = w * .18 + i * w * .11;
      canvas.drawLine(Offset(x, coneTop), Offset(x + w * .5, h), waffle);
      canvas.drawLine(Offset(x + w * .5, coneTop), Offset(x, h), waffle);
    }
    canvas.restore();
    canvas.drawOval(
      Rect.fromLTWH(w * .16, coneTop - h * .02, w * .68, h * .05),
      Paint()..color = const Color(0xFFE0A35B),
    );

    // Toplar.
    var top = coneTop;
    for (var i = 0; i < scoops.length; i++) {
      final age = i < scoopAt.length
          ? (now - scoopAt[i]).inMilliseconds / 380
          : 1.0;
      final drop = age >= 1
          ? 0.0
          : (1 - Curves.bounceOut.transform(age.clamp(0, 1).toDouble())) *
                h *
                .5;
      final c = Offset(w * .5, top - r * .55 - drop);
      _scoop(canvas, c, r, iceCreamFlavors[scoops[i]]);
      top -= r * 1.05;
    }
    if (cherry && scoops.isNotEmpty) {
      final c = Offset(w * .5, top - r * .05 + math.sin(t * 3) * 2);
      canvas.drawLine(
        c,
        c + Offset(r * .25, -r * .5),
        Paint()
          ..color = const Color(0xFF5D8A3A)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
      final ball = Rect.fromCircle(center: c, radius: r * .26);
      canvas.drawOval(
        ball,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.4, -.4),
            colors: [Color(0xFFFF7A8C), Color(0xFFC2002F)],
          ).createShader(ball),
      );
    }
  }

  void _scoop(Canvas canvas, Offset c, double r, Color color) {
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.45),
          colors: [
            Color.lerp(color, Colors.white, .5)!,
            color,
            Color.lerp(color, Colors.black, .2)!,
          ],
          stops: const [0, .55, 1],
        ).createShader(rect),
    );
    // Dalgalı alt kenar (eriyen damlalar).
    final drip = Paint()..color = color;
    for (var i = 0; i < 5; i++) {
      final x = c.dx - r * .8 + i * r * .4;
      canvas.drawCircle(Offset(x, c.dy + r * .72), r * .22, drip);
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(r * .3, r * .95),
        width: r * .16,
        height: r * .3,
      ),
      drip,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(-r * .35, -r * .45),
        width: r * .35,
        height: r * .2,
      ),
      Paint()..color = Colors.white.withValues(alpha: .55),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _OrderPainter extends CustomPainter {
  _OrderPainter({required this.order, required this.done, required this.t});

  final List<int> order;
  final int done;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    // Düşünce baloncuğu.
    final bubble = Paint()..color = Colors.white.withValues(alpha: .95);
    canvas.drawCircle(c, s * .46, bubble);
    canvas.drawCircle(c + Offset(s * .3, s * .48), s * .07, bubble);
    canvas.drawCircle(c + Offset(s * .4, s * .6), s * .04, bubble);
    canvas.drawCircle(
      c,
      s * .46,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF9FD3F2),
    );
    // Küçük dondurma resmi.
    final r = s * .1;
    final coneTop = c.dy + s * .12;
    final cone = Path()
      ..moveTo(c.dx - r, coneTop)
      ..lineTo(c.dx + r, coneTop)
      ..lineTo(c.dx, coneTop + s * .24)
      ..close();
    canvas.drawPath(cone, Paint()..color = const Color(0xFFE0A35B));
    var y = coneTop - r * .7;
    for (var i = 0; i < order.length; i++) {
      final color = iceCreamFlavors[order[i]];
      final pulse = i == done ? 1 + math.sin(t * 4).abs() * .18 : 1.0;
      final cc = Offset(c.dx, y);
      canvas.drawCircle(cc, r * 1.05 * pulse, Paint()..color = color);
      canvas.drawCircle(
        cc + Offset(-r * .35, -r * .35),
        r * .25,
        Paint()..color = Colors.white.withValues(alpha: .6),
      );
      if (i < done) {
        // Konulan top: yeşil tik.
        final tick = Path()
          ..moveTo(cc.dx - r * .45, cc.dy)
          ..lineTo(cc.dx - r * .1, cc.dy + r * .35)
          ..lineTo(cc.dx + r * .5, cc.dy - r * .35);
        canvas.drawPath(
          tick,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * .28
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF2E9E4F),
        );
      }
      y -= r * 1.7;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _TubPainter extends CustomPainter {
  const _TubPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final body = Path()
      ..moveTo(w * .05, h * .35)
      ..lineTo(w * .95, h * .35)
      ..lineTo(w * .85, h)
      ..lineTo(w * .15, h)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFCFE3EE), Color(0xFFFFFFFF), Color(0xFFCFE3EE)],
        ).createShader(Offset.zero & size),
    );
    // Kabarık dondurma.
    final mound = Rect.fromLTWH(w * .05, h * .05, w * .9, h * .55);
    canvas.drawOval(
      mound,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.3, -.5),
          colors: [Color.lerp(color, Colors.white, .5)!, color],
        ).createShader(mound),
    );
    canvas.drawRect(
      Rect.fromLTWH(w * .1, h * .62, w * .8, h * .12),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _TubPainter old) => old.color != color;
}
