import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/guide_hand.dart';
import '../common/levels.dart';
import '../common/mini_game_shell.dart';

/// Pasta Süsleme: renkli katları üst üste koy, parmağınla kremayı yay,
/// sonra çilek, kiraz, mum ve şeker yıldızlarla süsle. Üç seviyede pasta
/// bir, iki ve üç katlı olur.
class CakePage extends StatefulWidget {
  const CakePage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<CakePage> createState() => _CakePageState();
}

enum _Step { layers, frost, decorate }

enum Deco { strawberry, cherry, candle, star }

const _layerColors = [
  Color(0xFFFFB3C7), // çilekli
  Color(0xFF9C6644), // çikolatalı
  Color(0xFFFFE08A), // vanilyalı
  Color(0xFFB9E6A5), // fıstıklı
];

const _frostColors = [Color(0xFFFFFFFF), Color(0xFFFFD6E6), Color(0xFFD9F1FF)];

class _Placed {
  _Placed(this.kind, this.x, this.at);

  final Deco kind;

  /// Üst katın genişliğine göre -0.45..0.45.
  final double x;
  final Duration at;
}

class _CakePageState extends State<CakePage>
    with TickerProviderStateMixin, GameClock<CakePage>, LevelFlow<CakePage> {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  int get levelCount => 3;

  _Step _step = _Step.layers;
  final List<Color> _layers = [];
  final List<Duration> _layerAt = [];
  final _frosted = List<bool>.filled(10, false);
  Offset? _bag;
  Deco _deco = Deco.strawberry;
  final List<_Placed> _placed = [];

  int get _layersNeeded => level + 1;
  int get _decosNeeded => 3 + level;
  Color get _frost => _frostColors[level % _frostColors.length];

  @override
  void setUpLevel(int level) {
    _step = _Step.layers;
    _layers.clear();
    _layerAt.clear();
    _frosted.fillRange(0, _frosted.length, false);
    _placed.clear();
    _bag = null;
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _addLayer(Color c) {
    if (_step != _Step.layers || _layers.length >= _layersNeeded) return;
    AudioService.instance.play(Sfx.drop);
    setState(() {
      _layers.add(c);
      _layerAt.add(gameNow);
    });
    if (_layers.length >= _layersNeeded) {
      Future.delayed(const Duration(milliseconds: 600), () {
        if (!mounted) return;
        AudioService.instance.play(Sfx.chirp);
        setState(() => _step = _Step.frost);
      });
    }
  }

  void _spread(Offset p, _CakeLayout l) {
    if (_step != _Step.frost) return;
    setState(() => _bag = p);
    final top = l.topRect(_layers.length);
    final zone = top.inflate(l.layerH * .6);
    if (!zone.contains(p)) return;
    final bin = ((p.dx - top.left) / top.width * _frosted.length).floor();
    if (bin < 0 || bin >= _frosted.length || _frosted[bin]) return;
    AudioService.instance.play(Sfx.foam, volume: .5, gapMs: 120);
    setState(() => _frosted[bin] = true);
    if (!_frosted.contains(false)) {
      AudioService.instance.play(Sfx.sparkle);
      setState(() {
        _step = _Step.decorate;
        _bag = null;
      });
    }
  }

  void _place(Offset p, _CakeLayout l) {
    if (_step != _Step.decorate || _placed.length >= _decosNeeded) return;
    final top = l.topRect(_layers.length);
    final x = ((p.dx - top.center.dx) / top.width).clamp(-.42, .42).toDouble();
    AudioService.instance.play(_deco == Deco.candle ? Sfx.sparkle : Sfx.pop);
    setState(() => _placed.add(_Placed(_deco, x, gameNow)));
    if (_placed.length >= _decosNeeded) {
      Future.delayed(const Duration(milliseconds: 900), () {
        if (!mounted) return;
        AudioService.instance.play(Sfx.giggle);
        levelFinished();
      });
    }
  }

  double get _levelProgress => switch (_step) {
    _Step.layers => _layers.length / _layersNeeded / 3,
    _Step.frost =>
      1 / 3 + _frosted.where((f) => f).length / _frosted.length / 3,
    _Step.decorate => 2 / 3 + _placed.length / _decosNeeded / 3,
  };

  @override
  Widget build(BuildContext context) {
    return MiniGameShell(
      region: widget.region,
      done: allDone,
      progress: allDone ? 1 : (level + _levelProgress) / levelCount,
      doneMessage: 'Nefis pastalar!',
      doneDetail: 'Üç pastayı da kendin hazırladın.',
      background: CustomPaint(painter: _BakeryBackdrop(_clock)),
      child: LayoutBuilder(
        builder: (context, c) {
          final l = _CakeLayout(Size(c.maxWidth, c.maxHeight), _layersNeeded);
          final top = l.topRect(math.max(1, _layers.length));
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (d) => _spread(d.localPosition, l),
            onPanUpdate: (d) => _spread(d.localPosition, l),
            onPanEnd: (_) => setState(() => _bag = null),
            onTapUp: (d) => _place(d.localPosition, l),
            child: AnimatedBuilder(
              animation: _clock,
              builder: (context, _) {
                final t = _clock.value * math.pi * 2 * 6;
                return Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _CakePainter(
                          layout: l,
                          layers: _layers,
                          layerAt: _layerAt,
                          frosted: _step == _Step.layers ? null : _frosted,
                          frost: _frost,
                          placed: _placed,
                          bag: _bag,
                          t: t,
                          now: gameNow,
                        ),
                      ),
                    ),
                    Positioned(
                      key: const Key('cake_top'),
                      left: top.left,
                      top: top.top - l.layerH * .3,
                      width: top.width,
                      height: l.layerH * .9,
                      child: const IgnorePointer(child: SizedBox.expand()),
                    ),
                    if (_step == _Step.layers) ..._layerButtons(l),
                    if (_step == _Step.decorate) ..._decoButtons(l),
                    if (_step == _Step.layers && _layers.isEmpty)
                      Positioned.fill(child: GuideHand.tap(at: l.button(0))),
                    if (_step == _Step.frost && !_frosted.contains(true))
                      Positioned.fill(
                        child: GuideHand.drag(
                          from: top.centerLeft,
                          to: top.centerRight,
                        ),
                      ),
                    if (_step == _Step.decorate && _placed.isEmpty)
                      Positioned.fill(child: GuideHand.tap(at: top.center)),
                    levelBadge(),
                    levelOverlay(),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  List<Widget> _layerButtons(_CakeLayout l) {
    final s = l.buttonSize;
    return [
      for (var i = 0; i < _layerColors.length; i++)
        Positioned(
          left: l.button(i).dx - s / 2,
          top: l.button(i).dy - s / 2,
          width: s,
          height: s,
          child: GestureDetector(
            key: Key('layer_$i'),
            onTap: () => _addLayer(_layerColors[i]),
            child: CustomPaint(
              painter: _LayerButtonPainter(color: _layerColors[i]),
            ),
          ),
        ),
    ];
  }

  List<Widget> _decoButtons(_CakeLayout l) {
    final s = l.buttonSize;
    return [
      for (final d in Deco.values)
        Positioned(
          left: l.button(d.index).dx - s / 2,
          top: l.button(d.index).dy - s / 2,
          width: s,
          height: s,
          child: GestureDetector(
            key: Key('deco_${d.name}'),
            onTap: () {
              AudioService.instance.play(Sfx.tap);
              setState(() => _deco = d);
            },
            child: AnimatedScale(
              scale: _deco == d ? 1.15 : .9,
              duration: const Duration(milliseconds: 200),
              child: CustomPaint(
                painter: _DecoButtonPainter(kind: d, selected: _deco == d),
              ),
            ),
          ),
        ),
    ];
  }
}

class _CakeLayout {
  _CakeLayout(this.screen, this.maxLayers)
    : layerH = math.min(screen.height * .15, 90.0),
      cakeW = math.min(screen.width * .36, screen.height * .75);

  final Size screen;
  final int maxLayers;
  final double layerH;
  final double cakeW;

  Offset get plate => Offset(screen.width * .42, screen.height * .86);

  /// [i]. katın (0 = en alt) dikdörtgeni.
  Rect layerRect(int i) {
    final w = cakeW * (1 - i * .16);
    return Rect.fromCenter(
      center: Offset(plate.dx, plate.dy - layerH * (i + .55)),
      width: w,
      height: layerH,
    );
  }

  /// En üst katın üst yüzeyi.
  Rect topRect(int layers) {
    final r = layerRect(math.max(0, layers - 1));
    return Rect.fromLTWH(r.left, r.top - layerH * .12, r.width, layerH * .3);
  }

  double get buttonSize => math.min(screen.height * .17, 96.0);

  Offset button(int i) =>
      Offset(screen.width * .84, screen.height * (.2 + i * .2));
}

class _BakeryBackdrop extends CustomPainter {
  _BakeryBackdrop(this.clock) : super(repaint: clock);

  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final t = clock.value * math.pi * 2;
    // Sıcak duvar.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE7D1), Color(0xFFFFD3B4)],
        ).createShader(Offset.zero & size),
    );
    // Pastel çizgili duvar kağıdı.
    final stripe = Paint()..color = const Color(0x22FF8FA8);
    for (var x = 0.0; x < w; x += 46) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 20, h * .62), stripe);
    }
    // Deniz manzaralı yuvarlak pencere.
    final win = Offset(w * .16, h * .28);
    final r = h * .17;
    canvas.drawCircle(win, r + 10, Paint()..color = const Color(0xFFB57A4E));
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: win, radius: r)));
    canvas.drawRect(
      Rect.fromCircle(center: win, radius: r),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7FD3FF), Color(0xFF2C8BD0)],
        ).createShader(Rect.fromCircle(center: win, radius: r)),
    );
    // Pencereden geçen balık.
    final fx = win.dx - r + ((t / (math.pi * 2)) % 1) * r * 2.4;
    final fish = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(fx, win.dy),
          width: r * .45,
          height: r * .25,
        ),
      )
      ..moveTo(fx - r * .2, win.dy)
      ..lineTo(fx - r * .36, win.dy - r * .12)
      ..lineTo(fx - r * .36, win.dy + r * .12)
      ..close();
    canvas.drawPath(fish, Paint()..color = const Color(0xFFFFB347));
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
        Offset(
          win.dx + r * (.5 - i * .3),
          win.dy + r * .6 - ((t * 20 + i * 30) % (r * 1.6)),
        ),
        4,
        Paint()..color = Colors.white.withValues(alpha: .6),
      );
    }
    canvas.restore();
    canvas.drawLine(
      Offset(win.dx - r, win.dy),
      Offset(win.dx + r, win.dy),
      Paint()
        ..color = const Color(0xFFB57A4E)
        ..strokeWidth = 6,
    );
    // Raf ve kavanozlar.
    final shelfY = h * .5;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * .3, shelfY, w * .34, 14),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFB57A4E),
    );
    const jars = [
      Color(0xFFFF8FA8),
      Color(0xFF9BE07A),
      Color(0xFF7FC8FF),
      Color(0xFFFFD25E),
    ];
    for (var i = 0; i < jars.length; i++) {
      final jr = Rect.fromLTWH(
        w * (.32 + i * .08),
        shelfY - h * .12,
        w * .055,
        h * .12,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(jr, const Radius.circular(10)),
        Paint()..color = Colors.white.withValues(alpha: .7),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          jr.deflate(5).translate(0, 6),
          const Radius.circular(8),
        ),
        Paint()..color = jars[i],
      );
      canvas.drawRect(
        Rect.fromLTWH(jr.left - 2, jr.top - 6, jr.width + 4, 10),
        Paint()..color = const Color(0xFFE07A5F),
      );
    }
    // Tezgah.
    final counter = Rect.fromLTWH(0, h * .62, w, h * .38);
    canvas.drawRect(
      counter,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF7F1EA), Color(0xFFE2D4C4)],
        ).createShader(counter),
    );
    final tile = Paint()
      ..color = const Color(0x22A08060)
      ..strokeWidth = 2;
    for (var x = 0.0; x < w; x += 60) {
      canvas.drawLine(Offset(x, h * .62), Offset(x - 40, h), tile);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, h * .62, w, 8),
      Paint()..color = const Color(0xFFFF9FB6),
    );
  }

  @override
  bool shouldRepaint(covariant _BakeryBackdrop old) => false;
}

class _CakePainter extends CustomPainter {
  _CakePainter({
    required this.layout,
    required this.layers,
    required this.layerAt,
    required this.frosted,
    required this.frost,
    required this.placed,
    required this.bag,
    required this.t,
    required this.now,
  });

  final _CakeLayout layout;
  final List<Color> layers;
  final List<Duration> layerAt;
  final List<bool>? frosted;
  final Color frost;
  final List<_Placed> placed;
  final Offset? bag;
  final double t;
  final Duration now;

  @override
  void paint(Canvas canvas, Size size) {
    final l = layout;
    // Tabak.
    final plate = Rect.fromCenter(
      center: l.plate,
      width: l.cakeW * 1.35,
      height: l.layerH * .55,
    );
    canvas.drawOval(
      plate.translate(0, 6),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawOval(
      plate,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFDCE6EE)],
        ).createShader(plate),
    );
    canvas.drawOval(
      plate.deflate(plate.height * .18),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF9FD3F2),
    );

    // Katlar (yukarıdan düşerek gelir).
    for (var i = 0; i < layers.length; i++) {
      final age = (now - layerAt[i]).inMilliseconds / 500;
      final fall = age >= 1
          ? 0.0
          : (1 - Curves.bounceOut.transform(age.clamp(0, 1).toDouble()));
      final r = l.layerRect(i).translate(0, -fall * l.screen.height * .5);
      _layer(canvas, r, layers[i]);
    }
    if (layers.isEmpty) {
      // Boş tabakta hayalet kat: nereye konacağını gösterir.
      final r = l.layerRect(0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(l.layerH * .25)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.white.withValues(alpha: .5 + math.sin(t) * .3),
      );
    }

    // Krema.
    if (frosted != null && layers.isNotEmpty) {
      final top = l.topRect(layers.length);
      final bins = frosted!.length;
      for (var b = 0; b < bins; b++) {
        if (!frosted![b]) continue;
        final x0 = top.left + top.width * b / bins;
        final cell = Rect.fromLTWH(
          x0 - 2,
          top.top,
          top.width / bins + 4,
          top.height * 1.4,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(cell, Radius.circular(top.height * .5)),
          Paint()..color = frost,
        );
        // Damla.
        if (b.isEven) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(
                x0 + top.width / bins / 2,
                top.bottom + top.height * .5,
              ),
              width: top.width / bins * .6,
              height: top.height * 1.2,
            ),
            Paint()..color = frost,
          );
        }
      }
      // Krema parıltısı.
      canvas.drawLine(
        Offset(top.left + top.width * .15, top.top + top.height * .3),
        Offset(top.left + top.width * .4, top.top + top.height * .3),
        Paint()
          ..color = Colors.white.withValues(alpha: .7)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }

    // Süsler.
    if (layers.isNotEmpty) {
      final top = l.topRect(layers.length);
      for (final p in placed) {
        final age = (now - p.at).inMilliseconds / 350;
        final pop = Curves.elasticOut.transform(age.clamp(0, 1).toDouble());
        final at = Offset(
          top.center.dx + p.x * top.width,
          top.top + top.height * .2,
        );
        _decoration(canvas, p.kind, at, l.layerH * .42 * pop, t);
      }
    }

    // Krema torbası.
    if (bag != null) {
      canvas.save();
      canvas.translate(bag!.dx, bag!.dy);
      canvas.rotate(-.6);
      final s = l.layerH * .9;
      final cone = Path()
        ..moveTo(0, 0)
        ..lineTo(-s * .35, -s * 1.1)
        ..quadraticBezierTo(0, -s * 1.3, s * .35, -s * 1.1)
        ..close();
      canvas.drawPath(cone, Paint()..color = const Color(0xFFE8F4FF));
      canvas.drawPath(
        cone,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF7FB7E0),
      );
      canvas.drawCircle(Offset.zero, s * .08, Paint()..color = frost);
      canvas.restore();
    }
  }

  void _layer(Canvas canvas, Rect r, Color c) {
    final rr = RRect.fromRectAndRadius(r, Radius.circular(r.height * .25));
    canvas.drawRRect(
      rr.shift(const Offset(0, 5)),
      Paint()..color = const Color(0x22000000),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(c, Colors.black, .12)!,
            Color.lerp(c, Colors.white, .25)!,
            c,
            Color.lerp(c, Colors.black, .18)!,
          ],
          stops: const [0, .3, .7, 1],
        ).createShader(r),
    );
    // Krema şeridi (katların arası).
    canvas.drawRect(
      Rect.fromLTWH(r.left + 4, r.center.dy - 3, r.width - 8, 6),
      Paint()..color = Colors.white.withValues(alpha: .85),
    );
    // Üst yüzey elipsi.
    canvas.drawOval(
      Rect.fromLTWH(r.left, r.top - r.height * .12, r.width, r.height * .3),
      Paint()..color = Color.lerp(c, Colors.white, .35)!,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

void _decoration(Canvas canvas, Deco kind, Offset at, double s, double t) {
  if (s <= 0) return;
  switch (kind) {
    case Deco.strawberry:
      final berry = Path()
        ..moveTo(at.dx, at.dy + s * .55)
        ..quadraticBezierTo(
          at.dx - s * .6,
          at.dy - s * .1,
          at.dx - s * .3,
          at.dy - s * .4,
        )
        ..quadraticBezierTo(
          at.dx,
          at.dy - s * .55,
          at.dx + s * .3,
          at.dy - s * .4,
        )
        ..quadraticBezierTo(
          at.dx + s * .6,
          at.dy - s * .1,
          at.dx,
          at.dy + s * .55,
        );
      canvas.drawPath(
        berry,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.3, -.4),
            colors: const [
              Color(0xFFFF8A8A),
              Color(0xFFE5243B),
              Color(0xFFA8102A),
            ],
          ).createShader(Rect.fromCircle(center: at, radius: s * .6)),
      );
      final seed = Paint()..color = const Color(0xFFFFE27A);
      for (var i = 0; i < 6; i++) {
        canvas.drawCircle(
          at + Offset((i % 3 - 1) * s * .18, (i ~/ 3) * s * .22 - s * .05),
          s * .035,
          seed,
        );
      }
      final leaf = Paint()..color = const Color(0xFF4CAF50);
      for (var i = 0; i < 3; i++) {
        canvas.drawOval(
          Rect.fromCenter(
            center: at + Offset((i - 1) * s * .15, -s * .45),
            width: s * .22,
            height: s * .12,
          ),
          leaf,
        );
      }
    case Deco.cherry:
      canvas.drawLine(
        at + Offset(0, -s * .1),
        at + Offset(s * .2, -s * .7),
        Paint()
          ..color = const Color(0xFF5D8A3A)
          ..strokeWidth = s * .06
          ..strokeCap = StrokeCap.round,
      );
      final ball = Rect.fromCircle(
        center: at + Offset(0, s * .1),
        radius: s * .32,
      );
      canvas.drawOval(
        ball,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.4, -.4),
            colors: [Color(0xFFFF7A8C), Color(0xFFC2002F), Color(0xFF7A0019)],
          ).createShader(ball),
      );
      canvas.drawCircle(
        at + Offset(-s * .1, -s * .02),
        s * .07,
        Paint()..color = Colors.white70,
      );
    case Deco.candle:
      final stick = Rect.fromCenter(
        center: at + Offset(0, -s * .2),
        width: s * .22,
        height: s * .8,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(stick, Radius.circular(s * .05)),
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFF7FC8FF), Color(0xFFD9F1FF), Color(0xFF7FC8FF)],
          ).createShader(stick),
      );
      final stripe = Paint()
        ..color = const Color(0xFFFF8FA8)
        ..strokeWidth = s * .05;
      for (var i = 0; i < 3; i++) {
        final y = stick.top + stick.height * (i + 1) / 4;
        canvas.drawLine(
          Offset(stick.left, y + s * .05),
          Offset(stick.right, y - s * .05),
          stripe,
        );
      }
      final flicker = 1 + math.sin(t * 9 + at.dx) * .12;
      final flame = Rect.fromCenter(
        center: Offset(at.dx, stick.top - s * .17),
        width: s * .2 * flicker,
        height: s * .34 * flicker,
      );
      canvas.drawOval(
        flame.inflate(s * .08),
        Paint()..color = const Color(0x55FFD54F),
      );
      canvas.drawOval(
        flame,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(0, .4),
            colors: [Color(0xFFFFFFFF), Color(0xFFFFD54F), Color(0xFFFF8F00)],
          ).createShader(flame),
      );
    case Deco.star:
      final path = _star(at, s * .4, s * .18);
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(math.sin(t * 2 + at.dx) * .2);
      canvas.translate(-at.dx, -at.dy);
      canvas.drawPath(
        path,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFFFFF7C2), Color(0xFFFFC93C), Color(0xFFF29E1F)],
          ).createShader(Rect.fromCircle(center: at, radius: s * .4)),
      );
      canvas.restore();
  }
}

Path _star(Offset c, double outer, double inner) {
  final path = Path();
  for (var i = 0; i < 10; i++) {
    final r = i.isEven ? outer : inner;
    final a = -math.pi / 2 + i * math.pi / 5;
    final p = c + Offset(math.cos(a) * r, math.sin(a) * r);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}

class _LayerButtonPainter extends CustomPainter {
  const _LayerButtonPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    canvas.drawCircle(
      c,
      s * .48,
      Paint()..color = Colors.white.withValues(alpha: .9),
    );
    final r = Rect.fromCenter(
      center: c + Offset(0, s * .06),
      width: s * .66,
      height: s * .34,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(s * .08)),
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(color, Colors.white, .3)!,
            color,
            Color.lerp(color, Colors.black, .2)!,
          ],
        ).createShader(r),
    );
    canvas.drawOval(
      Rect.fromLTWH(r.left, r.top - s * .05, r.width, s * .12),
      Paint()..color = Color.lerp(color, Colors.white, .45)!,
    );
    canvas.drawRect(
      Rect.fromLTWH(r.left + 3, r.center.dy - 2, r.width - 6, 4),
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _LayerButtonPainter old) => old.color != color;
}

class _DecoButtonPainter extends CustomPainter {
  const _DecoButtonPainter({required this.kind, required this.selected});

  final Deco kind;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    canvas.drawCircle(
      c,
      s * .48,
      Paint()
        ..color = selected
            ? const Color(0xFFFFF3B0)
            : Colors.white.withValues(alpha: .9),
    );
    if (selected) {
      canvas.drawCircle(
        c,
        s * .46,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xFFFFB300),
      );
    }
    _decoration(canvas, kind, c + Offset(0, s * .08), s * .62, 0);
  }

  @override
  bool shouldRepaint(covariant _DecoButtonPainter old) =>
      old.kind != kind || old.selected != selected;
}
