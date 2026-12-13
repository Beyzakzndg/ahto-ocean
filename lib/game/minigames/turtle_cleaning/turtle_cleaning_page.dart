import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../services/game_services.dart';
import '../../../widgets/completion_card.dart';
import '../../../widgets/game_chrome.dart';
import '../../../widgets/guide_hand.dart';
import '../../../widgets/ocean_backdrop.dart';

enum _TurtleStage { weeds, soap, scrubbing, rinsing, done }

/// Sprite içindeki (0..1) konumlar: kabuk elipsi ve çamur lekeleri.
const _shellCenter = Offset(.45, .46);
const _shellRadius = Offset(.30, .205);
const _mudSpots = <(double, double, double)>[
  (.30, .40, .055),
  (.46, .33, .05),
  (.60, .42, .06),
  (.38, .55, .058),
  (.55, .57, .05),
  (.24, .52, .04),
  (.75, .55, .035),
  (.67, .72, .04),
  (.27, .69, .035),
];
const _weedSpots = <(double, double, double)>[
  (.30, .33, -.35),
  (.52, .30, .2),
  (.40, .50, -.1),
  (.62, .49, .35),
];

class TurtleCleaningPage extends StatefulWidget {
  const TurtleCleaningPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<TurtleCleaningPage> createState() => _TurtleCleaningPageState();
}

class _TurtleCleaningPageState extends State<TurtleCleaningPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();
  _TurtleStage _stage = _TurtleStage.weeds;
  final _weeds = <int>{0, 1, 2, 3};
  final _dirt = List<double>.filled(_mudSpots.length, 1);
  final _foam = <_Foam>[];
  final _rng = math.Random(7);
  Offset? _tool;
  Offset? _last;
  double _rinseTravel = 0;

  double get _clean =>
      1 - _dirt.fold<double>(0, (a, b) => a + b) / _dirt.length;

  String get _hint => switch (_stage) {
    _TurtleStage.weeds => 'Yosunları kabuktan çekip çıkar',
    _TurtleStage.soap => 'Sabunu süngerin üzerine sürükle',
    _TurtleStage.scrubbing => 'Süngerle çamur lekelerini ov',
    _TurtleStage.rinsing => 'Köpükleri suyla durula',
    _TurtleStage.done => 'Kaplumbağa pırıl pırıl oldu!',
  };

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  /// Ekrandaki kaplumbağa kutusu (kare sprite alanı).
  Rect _spriteBox(Size size) {
    final s = math.min(size.width * .6, size.height * 1.1);
    return Rect.fromCenter(
      center: Offset(size.width * .5, size.height * .55),
      width: s,
      height: s,
    );
  }

  Offset _at(Rect box, double x, double y) =>
      Offset(box.left + box.width * x, box.top + box.height * y);

  void _removeWeed(int id) {
    AudioService.instance.play(Sfx.pickup);
    setState(() {
      _weeds.remove(id);
      if (_weeds.isEmpty) {
        _stage = _TurtleStage.soap;
        AudioService.instance.play(Sfx.giggle);
      }
    });
  }

  void _scrub(DragUpdateDetails details, Size size) {
    final current = details.localPosition;
    final previous = _last;
    _last = current;
    _tool = current;
    if (previous == null) return setState(() {});
    final travel = (current - previous).distance;
    if (travel < 1.5) return setState(() {});
    final box = _spriteBox(size);
    final reach = box.width * .17;
    final shell = Rect.fromCenter(
      center: _at(box, _shellCenter.dx, _shellCenter.dy),
      width: box.width * _shellRadius.dx * 2,
      height: box.height * _shellRadius.dy * 2,
    ).inflate(box.width * .12);
    if (!shell.contains(current)) return setState(() {});
    AudioService.instance.play(Sfx.foam, volume: .7, gapMs: 380);
    for (var i = 0; i < _mudSpots.length; i++) {
      final (x, y, _) = _mudSpots[i];
      final d = (_at(box, x, y) - current).distance;
      // Yakındaki leke hızlı, diğerleri de yavaşça temizlenir.
      final local = d < reach ? travel / (box.width * .9) : 0.0;
      _dirt[i] = (_dirt[i] - local - travel / (box.width * 10)).clamp(0, 1);
    }
    if (_foam.length < 90 && travel > 4) {
      _foam.add(
        _Foam(
          current + Offset(_rng.nextDouble() * 24 - 12, _rng.nextDouble() * 18),
          10 + _rng.nextDouble() * 13,
        ),
      );
    }
    if (_dirt.every((d) => d < .06)) {
      for (var i = 0; i < _dirt.length; i++) {
        _dirt[i] = 0;
      }
      _stage = _TurtleStage.rinsing;
      _tool = null;
      AudioService.instance.play(Sfx.sparkle);
      AudioService.instance.play(Sfx.chirp);
    }
    setState(() {});
  }

  void _rinse(DragUpdateDetails details) {
    AudioService.instance.play(Sfx.splash, volume: .6, gapMs: 520);
    final current = details.localPosition;
    final previous = _last;
    _last = current;
    _tool = current;
    // Su, parmağın biraz altına akar.
    final stream = current + const Offset(0, 70);
    _foam.removeWhere((f) => (f.at - stream).distance < 75);
    if (previous != null) {
      _rinseTravel += (current - previous).distance;
      if (_foam.isNotEmpty && _rinseTravel > 30) {
        _foam.removeAt(0);
        _rinseTravel = 0;
      }
    }
    setState(() {});
    if (_foam.isEmpty) _finish();
  }

  Future<void> _finish() async {
    if (_stage == _TurtleStage.done) return;
    setState(() => _stage = _TurtleStage.done);
    await GameServicesScope.of(context).completeRegion(widget.region);
  }

  /// Aşamaya göre hareketli el: ne yapılacağını okumadan gösterir.
  Widget _guide(Size size, Rect box) {
    final idle = _tool == null;
    switch (_stage) {
      case _TurtleStage.weeds:
        final id = _weeds.first;
        final from = _at(box, _weedSpots[id].$1, _weedSpots[id].$2);
        return GuideHand.drag(
          key: ValueKey('weed$id'),
          from: from,
          to: from + Offset(box.width * .3, -box.height * .25),
        );
      case _TurtleStage.soap:
        return GuideHand.drag(
          from: Offset(38 + 65, size.height - 18 - 50),
          to: Offset(size.width - 38 - 65, size.height - 18 - 50),
        );
      case _TurtleStage.scrubbing:
        var worst = 0;
        for (var i = 1; i < _dirt.length; i++) {
          if (_dirt[i] > _dirt[worst]) worst = i;
        }
        final (x, y, _) = _mudSpots[worst];
        return GuideHand.rub(at: _at(box, x, y), visible: idle);
      case _TurtleStage.rinsing:
        return GuideHand.rub(
          at: _foam.isEmpty ? box.center : _foam.first.at,
          visible: idle,
        );
      case _TurtleStage.done:
        return const SizedBox.shrink();
    }
  }

  String _spriteFor(double t) {
    if (_stage == _TurtleStage.done) {
      return 'assets/characters/turtle_blink.png';
    }
    if (_stage == _TurtleStage.weeds || _stage == _TurtleStage.soap) {
      return 'assets/characters/turtle_sad.png';
    }
    final blink = (t * 6 % 4.1) > 3.95;
    return blink
        ? 'assets/characters/turtle_blink.png'
        : 'assets/characters/turtle.png';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanBackdrop(
        depth: 3.8,
        child: Stack(
          children: [
            Column(
              children: [
                GameTopBar(title: widget.region.title, subtitle: _hint),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = constraints.biggest;
                      final box = _spriteBox(size);
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (details) {
                                _last = details.localPosition;
                                _tool = details.localPosition;
                              },
                              onPanUpdate: _stage == _TurtleStage.scrubbing
                                  ? (details) => _scrub(details, size)
                                  : _stage == _TurtleStage.rinsing
                                  ? _rinse
                                  : null,
                              onPanEnd: (_) {
                                _last = null;
                                _tool = null;
                                setState(() {});
                              },
                              child: AnimatedBuilder(
                                animation: _clock,
                                builder: (context, _) {
                                  final t = _clock.value;
                                  final bob =
                                      math.sin(t * math.pi * 2 * 2) *
                                      box.height *
                                      .012;
                                  final dirtTint = Color.lerp(
                                    const Color(0xFF9C8C6A),
                                    Colors.white,
                                    _stage.index >= _TurtleStage.rinsing.index
                                        ? 1
                                        : _clean * .85,
                                  )!;
                                  return Stack(
                                    children: [
                                      Positioned.fill(
                                        child: CustomPaint(
                                          painter: _PoolPainter(box: box, t: t),
                                        ),
                                      ),
                                      Positioned.fromRect(
                                        rect: box.shift(Offset(0, bob)),
                                        child: ColorFiltered(
                                          colorFilter: ColorFilter.mode(
                                            dirtTint,
                                            BlendMode.modulate,
                                          ),
                                          child: Image.asset(
                                            _spriteFor(t),
                                            key: const Key('turtle_sprite'),
                                            fit: BoxFit.contain,
                                            gaplessPlayback: true,
                                            errorBuilder: (_, _, _) =>
                                                const SizedBox.shrink(),
                                          ),
                                        ),
                                      ),
                                      Positioned.fill(
                                        child: CustomPaint(
                                          painter: _GrimePainter(
                                            box: box.shift(Offset(0, bob)),
                                            dirt: _dirt,
                                            foam: _foam,
                                            tool: _tool,
                                            stage: _stage,
                                            t: t,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                          if (_stage == _TurtleStage.weeds)
                            for (final id in _weeds)
                              Positioned(
                                left:
                                    _at(box, _weedSpots[id].$1, 0).dx -
                                    box.width * .07,
                                top:
                                    _at(box, 0, _weedSpots[id].$2).dy -
                                    box.width * .14,
                                child: Draggable<int>(
                                  key: Key('weed_$id'),
                                  data: id,
                                  onDragStarted: () => AudioService.instance
                                      .play(Sfx.pickup, volume: .5),
                                  onDragEnd: (_) => _removeWeed(id),
                                  feedback: _Weed(
                                    size: box.width * .14,
                                    tilt: _weedSpots[id].$3,
                                  ),
                                  childWhenDragging: SizedBox(
                                    width: box.width * .14,
                                  ),
                                  child: _Weed(
                                    size: box.width * .14,
                                    tilt: _weedSpots[id].$3,
                                  ),
                                ),
                              ),
                          if (_stage == _TurtleStage.soap)
                            Positioned(
                              left: 38,
                              right: 38,
                              bottom: 18,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Draggable<String>(
                                    key: Key('soap'),
                                    data: 'soap',
                                    feedback: _ToolArt(kind: _Tool.soap),
                                    childWhenDragging: SizedBox(width: 130),
                                    child: _ToolArt(kind: _Tool.soap),
                                  ),
                                  DragTarget<String>(
                                    onWillAcceptWithDetails: (value) =>
                                        value.data == 'soap',
                                    onAcceptWithDetails: (_) {
                                      AudioService.instance.play(Sfx.foam);
                                      setState(() {
                                        _stage = _TurtleStage.scrubbing;
                                      });
                                    },
                                    builder: (context, values, _) =>
                                        AnimatedScale(
                                          scale: values.isEmpty ? 1 : 1.15,
                                          duration: const Duration(
                                            milliseconds: 160,
                                          ),
                                          child: const _ToolArt(
                                            key: Key('sponge'),
                                            kind: _Tool.sponge,
                                          ),
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          Positioned.fill(child: _guide(size, box)),
                          Positioned(
                            top: 9,
                            left: 0,
                            right: 0,
                            child: Center(child: HintPill(text: _hint)),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
            if (_stage == _TurtleStage.done)
              Positioned.fill(
                child: CompletionCard(
                  message: 'Tertemiz!',
                  detail:
                      'Kaplumbağanın parlak yeşil rengi yeniden ortaya çıktı.',
                  onContinue: () => Navigator.pop(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Foam {
  _Foam(this.at, this.r);
  final Offset at;
  final double r;
}

/// Kumlu zemin, gölge ve yükselen kabarcıklar.
class _PoolPainter extends CustomPainter {
  _PoolPainter({required this.box, required this.t});

  final Rect box;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final sandTop = size.height * .8;
    final sand = Path()
      ..moveTo(0, sandTop)
      ..quadraticBezierTo(
        size.width * .3,
        sandTop - 26,
        size.width * .6,
        sandTop - 6,
      )
      ..quadraticBezierTo(size.width * .85, sandTop + 10, size.width, sandTop)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      sand,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFFF6DDA0), Color(0xFFD9AE6B)],
        ).createShader(Rect.fromLTWH(0, sandTop - 30, size.width, 200)),
    );
    final speck = Paint()..color = const Color(0x55A8783C);
    final rng = math.Random(3);
    for (var i = 0; i < 40; i++) {
      canvas.drawCircle(
        Offset(
          rng.nextDouble() * size.width,
          sandTop + 10 + rng.nextDouble() * (size.height - sandTop),
        ),
        1.5 + rng.nextDouble() * 2.5,
        speck,
      );
    }
    // Gölge
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          box.center.dx - box.width * .04,
          box.top + box.height * .84,
        ),
        width: box.width * .72,
        height: box.height * .08,
      ),
      Paint()
        ..color = const Color(0x40143A5A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    // Yükselen kabarcıklar
    final bubble = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white.withValues(alpha: .5);
    for (var i = 0; i < 9; i++) {
      final phase = (t * 1.5 + i / 9) % 1;
      final x = size.width * (.08 + i * .105) + math.sin(phase * 9 + i) * 8;
      final y = size.height * (1 - phase * 1.1);
      canvas.drawCircle(Offset(x, y), 4 + i % 3 * 3, bubble);
    }
  }

  @override
  bool shouldRepaint(covariant _PoolPainter old) => true;
}

/// Çamur lekeleri, köpük, sünger / su ve bitişte parıltılar.
class _GrimePainter extends CustomPainter {
  _GrimePainter({
    required this.box,
    required this.dirt,
    required this.foam,
    required this.tool,
    required this.stage,
    required this.t,
  });

  final Rect box;
  final List<double> dirt;
  final List<_Foam> foam;
  final Offset? tool;
  final _TurtleStage stage;
  final double t;

  Offset _at(double x, double y) =>
      Offset(box.left + box.width * x, box.top + box.height * y);

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < _mudSpots.length; i++) {
      if (dirt[i] <= .01) continue;
      final (x, y, r) = _mudSpots[i];
      _mud(
        canvas,
        _at(x, y),
        box.width * r * (.55 + dirt[i] * .45),
        dirt[i],
        i,
      );
    }
    for (final f in foam) {
      _bubble(canvas, f.at, f.r);
    }
    var tool = this.tool;
    if (tool == null && stage == _TurtleStage.scrubbing) {
      // Parmak kalkınca sünger en kirli lekeye doğru salınarak yol gösterir.
      var worst = 0;
      for (var i = 1; i < dirt.length; i++) {
        if (dirt[i] > dirt[worst]) worst = i;
      }
      final (x, y, _) = _mudSpots[worst];
      final target = _at(x, y);
      final k = (math.sin(t * math.pi * 2 * 2) + 1) / 2;
      tool = Offset.lerp(
        target + Offset(box.width * .22, box.height * .2),
        target,
        k * .7,
      );
    }
    if (tool != null && stage == _TurtleStage.scrubbing) {
      _sponge(canvas, tool, box.width * .13);
    }
    if (stage == _TurtleStage.rinsing) {
      _shower(
        canvas,
        tool ??
            (foam.isEmpty
                ? _at(.45, .2)
                : foam.first.at + Offset(math.sin(t * math.pi * 4) * 30, -70)),
      );
    }
    if (stage == _TurtleStage.done) {
      final star = Paint()..color = const Color(0xFFFFF4B0);
      for (var i = 0; i < 7; i++) {
        final a = i / 7 * math.pi * 2 + t * 2;
        final p =
            _at(.45, .46) +
            Offset(
              math.cos(a) * box.width * .38,
              math.sin(a) * box.height * .26,
            );
        final s = 8 + 6 * math.sin(t * math.pi * 8 + i).abs();
        _sparkle(canvas, p, s, star);
      }
    }
  }

  void _mud(Canvas canvas, Offset c, double r, double alpha, int seed) {
    final rng = math.Random(seed * 13 + 5);
    final path = Path();
    const n = 10;
    final radii = [
      for (var i = 0; i < n; i++) r * (.75 + rng.nextDouble() * .4),
    ];
    for (var i = 0; i <= n; i++) {
      final a0 = (i % n) / n * math.pi * 2;
      final p = c + Offset(math.cos(a0), math.sin(a0) * .8) * radii[i % n];
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        final am = (i - .5) / n * math.pi * 2;
        final ctrl =
            c + Offset(math.cos(am), math.sin(am) * .8) * (radii[i % n] * 1.12);
        path.quadraticBezierTo(ctrl.dx, ctrl.dy, p.dx, p.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.3, -.4),
          colors: [
            const Color(0xFF8E6B42).withValues(alpha: alpha),
            const Color(0xFF5A3F22).withValues(alpha: alpha),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final speck = Paint()
      ..color = const Color(0xFF3F2A14).withValues(alpha: alpha * .7);
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
        c + Offset(rng.nextDouble() - .5, rng.nextDouble() - .5) * r,
        r * (.07 + rng.nextDouble() * .06),
        speck,
      );
    }
    canvas.drawCircle(
      c + Offset(-r * .35, -r * .35),
      r * .16,
      Paint()..color = Colors.white.withValues(alpha: alpha * .25),
    );
  }

  void _bubble(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.4),
          colors: const [
            Color(0xFFFFFFFF),
            Color(0xFFEAF7FF),
            Color(0xFFBFE3F7),
          ],
          stops: const [.0, .6, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
      c + Offset(-r * .38, -r * .38),
      r * .22,
      Paint()..color = Colors.white,
    );
  }

  void _sponge(Canvas canvas, Offset c, double w) {
    final rect = Rect.fromCenter(center: c, width: w * 1.3, height: w * .9);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(w * .25));
    canvas.drawRRect(
      rr.shift(const Offset(3, 6)),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE98A), Color(0xFFF5B83A)],
        ).createShader(rect),
    );
    final hole = Paint()..color = const Color(0xFFD9962A);
    final rng = math.Random(4);
    for (var i = 0; i < 9; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center:
              rect.topLeft +
              Offset(
                rect.width * (.15 + rng.nextDouble() * .7),
                rect.height * (.2 + rng.nextDouble() * .6),
              ),
          width: w * .1,
          height: w * .07,
        ),
        hole,
      );
    }
    for (var i = 0; i < 4; i++) {
      _bubble(
        canvas,
        rect.topCenter + Offset(-w * .4 + i * w * .26, 0),
        w * .13,
      );
    }
  }

  void _shower(Canvas canvas, Offset c) {
    // Su kabı
    final can = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: 74, height: 46),
      const Radius.circular(16),
    );
    canvas.drawRRect(
      can,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7FE0FF), Color(0xFF2E9BD6)],
        ).createShader(can.outerRect),
    );
    canvas.drawRRect(
      can.deflate(6).shift(const Offset(0, -6)),
      Paint()..color = Colors.white.withValues(alpha: .3),
    );
    // Su damlaları
    final drop = Paint()..color = const Color(0xCC9FE6FF);
    for (var i = 0; i < 12; i++) {
      final phase = (t * 18 + i / 12) % 1;
      final x = c.dx - 28 + (i % 6) * 11 + math.sin(i * 2.0) * 3;
      final y = c.dy + 26 + phase * 80;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: 6, height: 12),
        drop,
      );
    }
  }

  void _sparkle(Canvas canvas, Offset c, double s, Paint p) {
    final path = Path()
      ..moveTo(c.dx, c.dy - s)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + s, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + s)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - s, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - s);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _GrimePainter old) => true;
}

/// Kabuğa yapışmış dalgalı deniz yosunu.
class _Weed extends StatelessWidget {
  const _Weed({required this.size, required this.tilt});

  final double size;
  final double tilt;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: tilt,
      child: SizedBox(
        width: size,
        height: size * 2,
        child: CustomPaint(painter: _WeedPainter()),
      ),
    );
  }
}

class _WeedPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final base = Offset(w * .5, h * .95);
    for (var k = 0; k < 3; k++) {
      final dx = (k - 1) * w * .22;
      final top = Offset(w * .5 + dx * 1.6, h * (.08 + k % 2 * .12));
      final blade = Path()
        ..moveTo(base.dx - w * .06 + dx * .3, base.dy)
        ..cubicTo(
          base.dx - w * .35 + dx,
          h * .65,
          top.dx + w * .3,
          h * .38,
          top.dx,
          top.dy,
        )
        ..cubicTo(
          top.dx + w * .12,
          h * .4,
          base.dx - w * .05 + dx,
          h * .65,
          base.dx + w * .08 + dx * .3,
          base.dy,
        )
        ..close();
      canvas.drawPath(
        blade,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: k == 1
                ? const [Color(0xFF6FBF4A), Color(0xFF2E7A36)]
                : const [Color(0xFF4E9E3C), Color(0xFF235F2B)],
          ).createShader(Offset.zero & size),
      );
      canvas.drawPath(
        blade,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFF1C4A22),
      );
    }
    canvas.drawCircle(base, w * .12, Paint()..color = const Color(0xFF6B4E2A));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum _Tool { soap, sponge }

/// Sabun ve sünger çizimi (yazı yerine resim).
class _ToolArt extends StatelessWidget {
  const _ToolArt({super.key, required this.kind});

  final _Tool kind;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 130,
      height: 100,
      child: CustomPaint(painter: _ToolPainter(kind)),
    );
  }
}

class _ToolPainter extends CustomPainter {
  _ToolPainter(this.kind);

  final _Tool kind;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(10, 22, size.width - 20, size.height - 34);
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(26));
    canvas.drawRRect(
      rr.shift(const Offset(0, 7)),
      Paint()
        ..color = const Color(0x40002244)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    if (kind == _Tool.soap) {
      canvas.drawRRect(
        rr,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF2C9FF), Color(0xFFB27BE0), Color(0xFF8A52C4)],
          ).createShader(rect),
      );
      canvas.drawRRect(
        rr.deflate(12).shift(const Offset(-4, -6)),
        Paint()..color = Colors.white.withValues(alpha: .28),
      );
      // Sabun kabarcıkları
      for (final (x, y, r) in [
        (.25, .15, 11.0),
        (.42, .06, 8.0),
        (.7, .12, 13.0),
      ]) {
        final c = Offset(size.width * x, size.height * y + 12);
        canvas.drawCircle(
          c,
          r,
          Paint()..color = Colors.white.withValues(alpha: .9),
        );
        canvas.drawCircle(
          c,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = const Color(0xFFB9E4FF),
        );
      }
    } else {
      canvas.drawRRect(
        rr,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFEE96), Color(0xFFF4B634)],
          ).createShader(rect),
      );
      final green = RRect.fromRectAndCorners(
        Rect.fromLTWH(rect.left, rect.bottom - 22, rect.width, 22),
        bottomLeft: const Radius.circular(26),
        bottomRight: const Radius.circular(26),
      );
      canvas.drawRRect(green, Paint()..color = const Color(0xFF4FB35A));
      final hole = Paint()..color = const Color(0xFFD9962A);
      final rng = math.Random(2);
      for (var i = 0; i < 10; i++) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(
              rect.left + 14 + rng.nextDouble() * (rect.width - 28),
              rect.top + 10 + rng.nextDouble() * (rect.height - 40),
            ),
            width: 9,
            height: 6,
          ),
          hole,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ToolPainter old) => old.kind != kind;
}
