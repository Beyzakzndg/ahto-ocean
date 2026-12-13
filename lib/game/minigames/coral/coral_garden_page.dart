import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/guide_hand.dart';
import '../common/mini_game_shell.dart';

/// Mercan Bahçesi: kumdaki parlayan yuvalara dokunarak tohum dik, sonra
/// sulama kabuğunu filizlerin üstünde gezdir; mercanlar adım adım büyür
/// ve renk renk açar.
class CoralGardenPage extends StatefulWidget {
  const CoralGardenPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<CoralGardenPage> createState() => _CoralGardenPageState();
}

class _CoralGardenPageState extends State<CoralGardenPage>
    with SingleTickerProviderStateMixin {
  static const spots = 5;
  static const colors = [
    Color(0xFFFF6B8B),
    Color(0xFFFFB347),
    Color(0xFF9B8CFF),
    Color(0xFF4FD1C5),
    Color(0xFFFF8FD8),
  ];
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();
  final _planted = List<bool>.filled(spots, false);
  final _growth = List<double>.filled(spots, 0); // 0..1
  Offset? _can; // sulama kabının konumu (parmak)
  Size _size = Size.zero;
  final _drops = <Offset>[];

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  Offset _spot(int i) =>
      Offset(_size.width * (.14 + i * .18), _size.height * .8);

  void _tapDown(Offset p) {
    for (var i = 0; i < spots; i++) {
      if (!_planted[i] && (p - _spot(i)).distance < _size.height * .13) {
        AudioService.instance.play(Sfx.drop);
        AudioService.instance.play(Sfx.chirp, volume: .5);
        setState(() => _planted[i] = true);
        return;
      }
    }
  }

  void _water(Offset p) {
    setState(() {
      _can = p;
      _drops.add(p + Offset(_size.width * .05, _size.height * .06));
      if (_drops.length > 14) _drops.removeAt(0);
      for (var i = 0; i < spots; i++) {
        if (!_planted[i] || _growth[i] >= 1) continue;
        // Kap filizin üstünde (yukarıda) olmalı.
        final d = (p.dx - _spot(i).dx).abs();
        if (d < _size.width * .09 && p.dy < _spot(i).dy) {
          final before = _growth[i];
          _growth[i] = math.min(1, _growth[i] + .025);
          AudioService.instance.play(Sfx.splash, volume: .3, gapMs: 260);
          for (final stage in const [.34, .67, 1.0]) {
            if (before < stage && _growth[i] >= stage) {
              AudioService.instance.play(stage == 1.0 ? Sfx.sparkle : Sfx.pop);
              if (stage == 1.0) {
                AudioService.instance.play(Sfx.giggle, volume: .6);
              }
            }
          }
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final grown = _growth.where((g) => g >= 1).length;
    final allPlanted = !_planted.contains(false);
    return MiniGameShell(
      region: widget.region,
      done: grown == spots,
      progress: (_planted.where((p) => p).length * .3 + grown * .7) / spots,
      depth: 3.5,
      doneMessage: 'Bahçe çiçek açtı!',
      doneDetail: 'Mercanların rengarenk büyüdü.',
      child: LayoutBuilder(
        builder: (context, c) {
          _size = c.biggest;
          final next = _growth.indexWhere((g) => g < 1);
          final unplanted = _planted.indexOf(false);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _tapDown(d.localPosition),
            onPanStart: (d) {
              _tapDown(d.localPosition);
              _water(d.localPosition);
            },
            onPanUpdate: (d) => _water(d.localPosition),
            onPanEnd: (_) => setState(() {
              _can = null;
              _drops.clear();
            }),
            child: AnimatedBuilder(
              animation: _clock,
              builder: (context, _) => Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _GardenPainter(
                        planted: _planted,
                        growth: _growth,
                        spot: _spot,
                        t: _clock.value * math.pi * 2,
                        can: _can,
                        drops: _drops,
                      ),
                    ),
                  ),
                  for (var i = 0; i < spots; i++)
                    Positioned(
                      left: _spot(i).dx,
                      top: _spot(i).dy,
                      child: SizedBox(key: Key('spot_$i'), width: 1, height: 1),
                    ),
                  if (unplanted >= 0 && _planted.every((p) => !p))
                    Positioned.fill(child: GuideHand.tap(at: _spot(0))),
                  if (allPlanted && next >= 0 && _can == null && grown == 0)
                    Positioned.fill(
                      child: GuideHand.rub(
                        at: _spot(next) - Offset(0, c.maxHeight * .3),
                        width: c.maxWidth * .08,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GardenPainter extends CustomPainter {
  _GardenPainter({
    required this.planted,
    required this.growth,
    required this.spot,
    required this.t,
    required this.can,
    required this.drops,
  });

  final List<bool> planted;
  final List<double> growth;
  final Offset Function(int) spot;
  final double t;
  final Offset? can;
  final List<Offset> drops;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Kum
    final sand = Path()
      ..moveTo(0, h * .74)
      ..quadraticBezierTo(w * .5, h * .68, w, h * .74)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      sand,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF7DFA6), Color(0xFFE2B970)],
        ).createShader(Rect.fromLTWH(0, h * .68, w, h * .32)),
    );
    for (var i = 0; i < planted.length; i++) {
      final p = spot(i);
      final col = _CoralGardenPageState.colors[i];
      if (!planted[i]) {
        // Parlayan yuva
        final pulse = .5 + .5 * math.sin(t * 2 + i);
        canvas.drawOval(
          Rect.fromCenter(center: p, width: w * .1, height: h * .05),
          Paint()
            ..color = const Color(
              0xFFFFF4B0,
            ).withValues(alpha: .35 + pulse * .4)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
        canvas.drawOval(
          Rect.fromCenter(center: p, width: w * .07, height: h * .03),
          Paint()..color = const Color(0xFF9A7442),
        );
        continue;
      }
      // Tümsek
      canvas.drawOval(
        Rect.fromCenter(center: p, width: w * .09, height: h * .035),
        Paint()..color = const Color(0xFFC99B57),
      );
      _coral(canvas, p, h * .5 * (.15 + growth[i] * .85), col, growth[i], i);
    }
    // Sulama kabuğu ve damlalar
    final c = can;
    if (c != null) {
      final drop = Paint()..color = const Color(0xCC7FD8FF);
      for (var k = 0; k < drops.length; k++) {
        final d =
            drops[k] + Offset(math.sin(k * 1.7) * 6, (drops.length - k) * 9.0);
        canvas.drawOval(Rect.fromCenter(center: d, width: 9, height: 13), drop);
      }
      _drawCan(canvas, c, h * .13);
    }
  }

  void _coral(
    Canvas canvas,
    Offset base,
    double height,
    Color col,
    double g,
    int seed,
  ) {
    final sway = math.sin(t + seed) * .06;
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    void branch(
      Offset from,
      double angle,
      double len,
      double width,
      int depth,
    ) {
      final a = angle + sway;
      final to = from + Offset(math.sin(a) * len, -math.cos(a) * len);
      paint
        ..strokeWidth = width
        ..color = Color.lerp(col, Colors.white, .15 * depth)!;
      canvas.drawLine(from, to, paint);
      if (depth <
          (g < .34
              ? 0
              : g < .67
              ? 1
              : 2)) {
        branch(to, a - .55, len * .72, width * .75, depth + 1);
        branch(to, a + .5, len * .7, width * .75, depth + 1);
      } else if (g >= 1) {
        canvas.drawCircle(to, width * .9, Paint()..color = Colors.white);
        canvas.drawCircle(to, width * .6, Paint()..color = col);
      }
    }

    branch(base, 0, height * .5, height * .12, 0);
    if (g >= 1) {
      // Sevinç ışıltısı
      final s = Paint()
        ..color = Colors.white.withValues(
          alpha: .7 + .3 * math.sin(t * 3 + seed),
        );
      canvas.drawCircle(base + Offset(height * .3, -height * .8), 4, s);
      canvas.drawCircle(base + Offset(-height * .32, -height * .6), 3, s);
    }
  }

  void _drawCan(Canvas canvas, Offset at, double s) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(.5);
    final body = Rect.fromCenter(
      center: Offset.zero,
      width: s,
      height: s * .75,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(s * .25)),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.3, -.4),
          colors: [Color(0xFFFFE0F0), Color(0xFFFF8FB1), Color(0xFFD9577E)],
          stops: [0, .5, 1],
        ).createShader(body),
    );
    final spout = Path()
      ..moveTo(s * .4, -s * .05)
      ..lineTo(s * .85, -s * .3)
      ..lineTo(s * .9, -s * .18)
      ..lineTo(s * .45, s * .12)
      ..close();
    canvas.drawPath(spout, Paint()..color = const Color(0xFFD9577E));
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(-s * .45, 0),
        width: s * .5,
        height: s * .5,
      ),
      math.pi * .5,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .08
        ..color = const Color(0xFFD9577E),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
