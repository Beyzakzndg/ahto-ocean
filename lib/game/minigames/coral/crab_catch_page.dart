import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/guide_hand.dart';
import '../common/mini_game_shell.dart';
import '../common/sprites.dart';

/// Yengeç Yakalama: kumdaki deliklerden yengeçler başını çıkarır; dokununca
/// kovaya zıplar. Süre baskısı yoktur: yengeç dokunulana kadar bekler.
class CrabCatchPage extends StatefulWidget {
  const CrabCatchPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<CrabCatchPage> createState() => _CrabCatchPageState();
}

class _CrabCatchPageState extends State<CrabCatchPage>
    with SingleTickerProviderStateMixin {
  static const goal = 8;
  static const _holes = [
    Offset(.18, .48),
    Offset(.42, .40),
    Offset(.66, .48),
    Offset(.28, .75),
    Offset(.54, .72),
    Offset(.80, .76),
  ];
  static const _hues = [0.0, 200.0, 250.0, 300.0, 170.0];

  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  )..repeat();
  final _rng = math.Random();
  int _caught = 0;
  int _hole = 1;
  int _hue = 0;
  double _rise = 0; // 0 = delikte, 1 = tamamen dışarıda
  double _lastT = 0;
  final _jumps = <_Jump>[];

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

  void _tick() {
    final t = _clock.value * 10;
    var dt = t - _lastT;
    if (dt < 0) dt += 10;
    _lastT = t;
    if (_caught < goal) _rise = math.min(1, _rise + dt * 2.2);
    for (final j in _jumps) {
      j.t += dt * 1.6;
    }
    _jumps.removeWhere((j) => j.t >= 1);
    setState(() {});
  }

  void _catch() {
    if (_rise < .35 || _caught >= goal) return;
    AudioService.instance.play(Sfx.boing);
    AudioService.instance.play(Sfx.giggle, volume: .7);
    _jumps.add(_Jump(_holes[_hole], _hues[_hue]));
    _caught++;
    if (_caught < goal) {
      var next = _hole;
      while (next == _hole) {
        next = _rng.nextInt(_holes.length);
      }
      _hole = next;
      _hue = (_hue + 1) % _hues.length;
      _rise = 0;
    } else {
      AudioService.instance.play(Sfx.coin);
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = _caught >= goal && _jumps.isEmpty;
    return MiniGameShell(
      region: widget.region,
      done: done,
      progress: _caught / goal,
      depth: 1.6,
      doneMessage: 'Yengeçler kovada!',
      doneDetail: 'Hepsini nazikçe yakaladın.',
      child: LayoutBuilder(
        builder: (context, c) {
          final size = c.biggest;
          final crab = math.min(size.width * .17, size.height * .3);
          final bucket = Offset(size.width * .9, size.height * .3);
          Offset holeAt(Offset h) =>
              Offset(h.dx * size.width, h.dy * size.height);
          final hole = holeAt(_holes[_hole]);
          final t = _clock.value * 10;
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _BeachPainter(
                    holes: [for (final h in _holes) holeAt(h)],
                    holeW: crab * 1.1,
                  ),
                ),
              ),
              // Kova ve içindeki yengeç sayısı
              Positioned(
                left: bucket.dx - 70,
                top: bucket.dy - 60,
                child: _Bucket(count: _caught, total: goal),
              ),
              if (_caught < goal)
                Positioned(
                  left: hole.dx - crab / 2,
                  top:
                      hole.dy -
                      crab * (.15 + .55 * Curves.easeOutBack.transform(_rise)),
                  width: crab,
                  height: crab,
                  child: ClipRect(
                    clipper: _AboveHole(
                      crab * (.15 + .55 * _rise) + crab * .12,
                    ),
                    child: GestureDetector(
                      key: const Key('crab'),
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (_) => _catch(),
                      child: Transform.rotate(
                        angle: math.sin(t * 5) * .08,
                        child: CrabSprite(
                          hue: _hues[_hue],
                          blink: (t % 3.2) > 3.05,
                        ),
                      ),
                    ),
                  ),
                ),
              for (final j in _jumps)
                _jumpWidget(j, holeAt(j.from), bucket, crab),
              if (_caught < 2)
                Positioned.fill(
                  child: GuideHand.tap(
                    key: ValueKey(_hole),
                    at: hole + Offset(0, -crab * .35),
                    visible: _rise > .6,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _jumpWidget(_Jump j, Offset from, Offset to, double size) {
    final k = Curves.easeInOut.transform(j.t);
    final p =
        Offset.lerp(from, to, k)! + Offset(0, -math.sin(k * math.pi) * 180);
    final s = size * (1 - k * .5);
    return Positioned(
      left: p.dx - s / 2,
      top: p.dy - s / 2,
      width: s,
      height: s,
      child: IgnorePointer(
        child: Transform.rotate(
          angle: k * math.pi * 2,
          child: CrabSprite(hue: j.hue, blink: true),
        ),
      ),
    );
  }
}

class _Jump {
  _Jump(this.from, this.hue);
  final Offset from;
  final double hue;
  double t = 0;
}

/// Yengeci deliğin ağzının üstünde kırpar (delikten çıkıyormuş gibi).
class _AboveHole extends CustomClipper<Rect> {
  _AboveHole(this.visible);
  final double visible;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(-40, -60, size.width + 80, visible + 60);

  @override
  bool shouldReclip(covariant _AboveHole old) => old.visible != visible;
}

class _BeachPainter extends CustomPainter {
  _BeachPainter({required this.holes, required this.holeW});

  final List<Offset> holes;
  final double holeW;

  @override
  void paint(Canvas canvas, Size size) {
    final top = size.height * .28;
    final sand = Path()
      ..moveTo(0, top + 20)
      ..quadraticBezierTo(size.width * .3, top - 20, size.width * .6, top + 6)
      ..quadraticBezierTo(size.width * .85, top + 24, size.width, top)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      sand,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF8E2A8), Color(0xFFDDAE68)],
        ).createShader(Rect.fromLTWH(0, top, size.width, size.height - top)),
    );
    final rng = math.Random(5);
    final speck = Paint()..color = const Color(0x40A0703A);
    for (var i = 0; i < 70; i++) {
      canvas.drawCircle(
        Offset(
          rng.nextDouble() * size.width,
          top + 20 + rng.nextDouble() * (size.height - top),
        ),
        1.5 + rng.nextDouble() * 2.5,
        speck,
      );
    }
    for (final h in holes) {
      final r = Rect.fromCenter(center: h, width: holeW, height: holeW * .32);
      canvas.drawOval(r.inflate(8), Paint()..color = const Color(0xFFC89452));
      canvas.drawOval(
        r,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFF3B2413), Color(0xFF7A5230)],
          ).createShader(r),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BeachPainter old) => false;
}

class _Bucket extends StatelessWidget {
  const _Bucket({required this.count, required this.total});

  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      height: 130,
      child: CustomPaint(painter: _BucketPainter(count / total)),
    );
  }
}

class _BucketPainter extends CustomPainter {
  _BucketPainter(this.fill);
  final double fill;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final body = Path()
      ..moveTo(w * .12, h * .25)
      ..lineTo(w * .88, h * .25)
      ..lineTo(w * .76, h * .95)
      ..quadraticBezierTo(w * .5, h * 1.02, w * .24, h * .95)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF6FD3FF), Color(0xFF2B8FD6)],
        ).createShader(Offset.zero & size),
    );
    // dolan su/yengeç seviyesi
    canvas.save();
    canvas.clipPath(body);
    canvas.drawRect(
      Rect.fromLTWH(0, h * (.95 - .7 * fill), w, h),
      Paint()..color = const Color(0x66FF8A65),
    );
    canvas.restore();
    canvas.drawOval(
      Rect.fromLTWH(w * .1, h * .18, w * .8, h * .16),
      Paint()..color = const Color(0xFF1F6EA8),
    );
    canvas.drawArc(
      Rect.fromLTWH(w * .18, 0, w * .64, h * .5),
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = const Color(0xFFFFC93C),
    );
    canvas.drawRect(
      Rect.fromLTWH(w * .2, h * .45, w * .1, h * .4),
      Paint()..color = Colors.white.withValues(alpha: .35),
    );
  }

  @override
  bool shouldRepaint(covariant _BucketPainter old) => old.fill != fill;
}
