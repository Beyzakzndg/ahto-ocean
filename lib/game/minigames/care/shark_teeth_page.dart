import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/guide_hand.dart';
import '../common/mini_game_shell.dart';

/// Köpek Balığı Diş Bakımı: önce dişlerin arasına takılan balık kılçığı,
/// yosun ve deniz kabuğu parçalarını çöp kovasına sürükle; sonra bezle
/// dişleri tek tek parlat.
class SharkTeethPage extends StatefulWidget {
  const SharkTeethPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<SharkTeethPage> createState() => _SharkTeethPageState();
}

enum StuckKind { bone, weed, shell, bone2 }

class _SharkTeethPageState extends State<SharkTeethPage>
    with SingleTickerProviderStateMixin {
  static const upper = 7;
  static const lower = 6;
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();
  final _removed = List<bool>.filled(StuckKind.values.length, false);
  final _shine = List<double>.filled(upper + lower, 0);
  Offset? _cloth;
  bool _binHover = false;

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  bool get _cleaning => !_removed.contains(false);

  void _remove(StuckKind k) {
    AudioService.instance.play(Sfx.drop);
    AudioService.instance.play(Sfx.chirp, volume: .5);
    setState(() {
      _removed[k.index] = true;
      _binHover = false;
    });
  }

  void _rub(Offset p, _Mouth m) {
    setState(() {
      _cloth = p;
      for (var i = 0; i < _shine.length; i++) {
        if (_shine[i] >= 1) continue;
        if ((m.tooth(i) - p).distance < m.toothW * 1.1) {
          _shine[i] = math.min(1, _shine[i] + .12);
          AudioService.instance.play(Sfx.brush, volume: .35, gapMs: 180);
          if (_shine[i] >= 1) AudioService.instance.play(Sfx.sparkle);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final shiny = _shine.where((s) => s >= 1).length;
    final removed = _removed.where((r) => r).length;
    final done = shiny == _shine.length;
    return MiniGameShell(
      region: widget.region,
      done: done,
      progress: (removed * 2 + shiny) / (_removed.length * 2 + _shine.length),
      depth: 3.5,
      doneMessage: 'Pırıl pırıl dişler!',
      doneDetail: 'Köpek balığı kocaman gülümsüyor.',
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final h = c.maxHeight;
          final m = _Mouth(Size(w, h));
          final bin = Offset(w * .88, h * .78);
          final binSize = math.min(h * .26, 140.0);
          final itemSize = m.toothW * 1.5;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: _cleaning ? (d) => _rub(d.localPosition, m) : null,
            onPanUpdate: _cleaning ? (d) => _rub(d.localPosition, m) : null,
            onPanEnd: _cleaning ? (_) => setState(() => _cloth = null) : null,
            child: AnimatedBuilder(
              animation: _clock,
              builder: (context, _) {
                final t = _clock.value * math.pi * 2;
                final next = _shine.indexWhere((s) => s < 1);
                final firstStuck = _removed.indexOf(false);
                return Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _SharkPainter(
                          mouth: m,
                          shine: _shine,
                          t: t,
                          happy: done,
                          cloth: _cloth,
                        ),
                      ),
                    ),
                    if (!_cleaning)
                      Positioned(
                        left: bin.dx - binSize / 2,
                        top: bin.dy - binSize / 2,
                        width: binSize,
                        height: binSize,
                        child: DragTarget<StuckKind>(
                          key: const Key('trash_bin'),
                          onWillAcceptWithDetails: (_) {
                            setState(() => _binHover = true);
                            return true;
                          },
                          onLeave: (_) => setState(() => _binHover = false),
                          onAcceptWithDetails: (d) => _remove(d.data),
                          builder: (context, _, _) => CustomPaint(
                            painter: _BinPainter(open: _binHover),
                          ),
                        ),
                      ),
                    for (final k in StuckKind.values)
                      if (!_removed[k.index])
                        Positioned(
                          left: m.stuckAt(k).dx - itemSize / 2,
                          top: m.stuckAt(k).dy - itemSize / 2,
                          width: itemSize,
                          height: itemSize,
                          child: Draggable<StuckKind>(
                            key: Key('stuck_${k.name}'),
                            data: k,
                            onDragStarted: () => AudioService.instance.play(
                              Sfx.pickup,
                              volume: .6,
                            ),
                            feedback: SizedBox.square(
                              dimension: itemSize * 1.2,
                              child: CustomPaint(painter: _StuckPainter(k)),
                            ),
                            childWhenDragging: const SizedBox.shrink(),
                            child: Transform.rotate(
                              angle: math.sin(t * 3 + k.index) * .12,
                              child: CustomPaint(painter: _StuckPainter(k)),
                            ),
                          ),
                        ),
                    if (!_cleaning && removed == 0 && firstStuck >= 0)
                      Positioned.fill(
                        child: GuideHand.drag(
                          from: m.stuckAt(StuckKind.values[firstStuck]),
                          to: bin,
                        ),
                      ),
                    if (_cleaning && shiny == 0 && _cloth == null && next >= 0)
                      Positioned.fill(
                        child: GuideHand.rub(
                          at: m.tooth(next),
                          width: m.toothW * 2,
                        ),
                      ),
                    for (var i = 0; i < _shine.length; i++)
                      Positioned(
                        left: m.tooth(i).dx,
                        top: m.tooth(i).dy,
                        child: SizedBox(
                          key: Key('tooth_$i'),
                          width: 1,
                          height: 1,
                        ),
                      ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// Ağız yerleşimi (çizim ve dokunma aynı geometriyi kullanır).
class _Mouth {
  _Mouth(Size size) : w = size.width, h = size.height {
    side = math.min(w * .55, h * .82);
    rect = Rect.fromCenter(
      center: Offset(w * .45, h * .66),
      width: side * .66,
      height: side * .36,
    );
    toothW = rect.width / 8;
  }

  final double w;
  final double h;
  late final double side;
  late final Rect rect;
  late final double toothW;

  Offset tooth(int i) {
    if (i < _SharkTeethPageState.upper) {
      final f = (i + .5) / _SharkTeethPageState.upper;
      return Offset(
        rect.left + rect.width * (.06 + f * .88),
        rect.top + toothW * .55 + _curve(f) * rect.height * .12,
      );
    }
    final j = i - _SharkTeethPageState.upper;
    final f = (j + .5) / _SharkTeethPageState.lower;
    return Offset(
      rect.left + rect.width * (.1 + f * .8),
      rect.bottom - toothW * .55 - _curve(f) * rect.height * .12,
    );
  }

  double _curve(double f) => math.sin(f * math.pi);

  Offset stuckAt(StuckKind k) => switch (k) {
    StuckKind.bone => (tooth(1) + tooth(2)) / 2 + Offset(0, toothW * .5),
    StuckKind.weed => (tooth(4) + tooth(5)) / 2 + Offset(0, toothW * .5),
    StuckKind.shell => (tooth(8) + tooth(9)) / 2 - Offset(0, toothW * .5),
    StuckKind.bone2 => (tooth(10) + tooth(11)) / 2 - Offset(0, toothW * .5),
  };
}

class _SharkPainter extends CustomPainter {
  _SharkPainter({
    required this.mouth,
    required this.shine,
    required this.t,
    required this.happy,
    required this.cloth,
  });

  final _Mouth mouth;
  final List<double> shine;
  final double t;
  final bool happy;
  final Offset? cloth;

  @override
  void paint(Canvas canvas, Size size) {
    final m = mouth;
    final s = m.side;
    final head = Rect.fromCenter(
      center: Offset(m.rect.center.dx, m.rect.center.dy - s * .16),
      width: s * 1.05,
      height: s * .95,
    );
    // Yüzgeçler
    final fin = Paint()..color = const Color(0xFF6F8FA8);
    for (final d in [-1.0, 1.0]) {
      final base = Offset(
        head.center.dx + d * head.width * .44,
        head.center.dy + s * .2,
      );
      canvas.drawPath(
        Path()
          ..moveTo(base.dx, base.dy - s * .08)
          ..quadraticBezierTo(
            base.dx + d * s * .25,
            base.dy + s * .05 + math.sin(t * 2) * 6,
            base.dx + d * s * .22,
            base.dy + s * .2,
          )
          ..quadraticBezierTo(
            base.dx + d * s * .05,
            base.dy + s * .1,
            base.dx,
            base.dy + s * .08,
          )
          ..close(),
        fin,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(head.center.dx - s * .12, head.top + s * .08)
        ..quadraticBezierTo(
          head.center.dx + s * .02,
          head.top - s * .22,
          head.center.dx + s * .14,
          head.top - s * .16,
        )
        ..quadraticBezierTo(
          head.center.dx + s * .08,
          head.top + s * .0,
          head.center.dx + s * .12,
          head.top + s * .1,
        )
        ..close(),
      fin,
    );
    // Kafa
    canvas.drawOval(
      head,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.35, -.5),
          radius: 1,
          colors: [Color(0xFFCFE3F0), Color(0xFF8FAFC6), Color(0xFF5E7E96)],
          stops: [0, .5, 1],
        ).createShader(head),
    );
    // Açık karın
    final belly = Rect.fromCenter(
      center: Offset(head.center.dx, m.rect.center.dy + s * .02),
      width: m.rect.width * 1.25,
      height: m.rect.height * 1.5,
    );
    canvas.drawOval(belly, Paint()..color = const Color(0xFFF2F7FA));
    // Gözler
    for (final d in [-1.0, 1.0]) {
      final e = Offset(head.center.dx + d * s * .2, head.top + s * .3);
      if (happy) {
        canvas.drawArc(
          Rect.fromCenter(center: e, width: s * .12, height: s * .1),
          math.pi,
          math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF233041),
        );
      } else {
        canvas.drawCircle(e, s * .075, Paint()..color = Colors.white);
        canvas.drawCircle(
          e + Offset(d * -s * .01, s * .01),
          s * .05,
          Paint()..color = const Color(0xFF233041),
        );
        canvas.drawCircle(
          e + Offset(-s * .015, -s * .012),
          s * .017,
          Paint()..color = Colors.white,
        );
      }
      canvas.drawOval(
        Rect.fromCenter(
          center: e + Offset(d * s * .05, s * .11),
          width: s * .1,
          height: s * .05,
        ),
        Paint()..color = const Color(0x55FF7B9C),
      );
    }
    // Ağız
    final mouthPath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(m.rect, Radius.circular(m.rect.height * .45)),
      );
    canvas.drawPath(
      mouthPath,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF8A2238), Color(0xFF4A0F1E)],
        ).createShader(m.rect),
    );
    // Dil
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(m.rect.center.dx, m.rect.bottom - m.rect.height * .25),
        width: m.rect.width * .45,
        height: m.rect.height * .35,
      ),
      Paint()..color = const Color(0xFFFF7B93),
    );
    // Dişler
    for (var i = 0; i < shine.length; i++) {
      final p = m.tooth(i);
      final up = i < _SharkTeethPageState.upper;
      final tw = m.toothW * .9;
      final th = m.toothW * .9;
      final base = up ? p.dy - th * .5 : p.dy + th * .5;
      final tip = up ? p.dy + th * .5 : p.dy - th * .5;
      final path = Path()
        ..moveTo(p.dx - tw / 2, base)
        ..quadraticBezierTo(p.dx - tw * .2, (base + tip) / 2, p.dx, tip)
        ..quadraticBezierTo(
          p.dx + tw * .2,
          (base + tip) / 2,
          p.dx + tw / 2,
          base,
        )
        ..close();
      final dirty = Color.lerp(
        const Color(0xFFD9C27A),
        Colors.white,
        shine[i],
      )!;
      canvas.drawPath(path, Paint()..color = dirty);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0x55000000),
      );
      if (shine[i] >= 1) {
        final a = .5 + .5 * math.sin(t * 4 + i);
        _star(canvas, Offset(p.dx + tw * .15, (base + tip) / 2), tw * .22 * a);
      }
    }
    // Bez
    final c = cloth;
    if (c != null) {
      final r = Rect.fromCenter(
        center: c,
        width: m.toothW * 1.8,
        height: m.toothW * 1.3,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(m.toothW * .3)),
        Paint()..color = const Color(0xFF7FD8FF),
      );
      final stripe = Paint()
        ..color = Colors.white.withValues(alpha: .7)
        ..strokeWidth = 4;
      for (var k = 1; k < 4; k++) {
        canvas.drawLine(
          Offset(r.left + r.width * k / 4, r.top + 4),
          Offset(r.left + r.width * k / 4, r.bottom - 4),
          stripe,
        );
      }
    }
  }

  void _star(Canvas canvas, Offset c, double r) {
    final p = Paint()..color = Colors.white;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - r * 2)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + r * 2, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r * 2)
        ..quadraticBezierTo(c.dx, c.dy, c.dx - r * 2, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r * 2),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class _StuckPainter extends CustomPainter {
  const _StuckPainter(this.kind);

  final StuckKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    switch (kind) {
      case StuckKind.bone:
      case StuckKind.bone2:
        final p = Paint()
          ..color = const Color(0xFFF5F0E1)
          ..strokeWidth = s * .08
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(c - Offset(s * .38, 0), c + Offset(s * .3, 0), p);
        for (var k = 0; k < 3; k++) {
          final x = c.dx - s * .2 + k * s * .17;
          canvas.drawLine(
            Offset(x, c.dy),
            Offset(x - s * .08, c.dy - s * .2),
            p,
          );
          canvas.drawLine(
            Offset(x, c.dy),
            Offset(x - s * .08, c.dy + s * .2),
            p,
          );
        }
        canvas.drawPath(
          Path()
            ..moveTo(c.dx + s * .28, c.dy)
            ..lineTo(c.dx + s * .45, c.dy - s * .14)
            ..lineTo(c.dx + s * .45, c.dy + s * .14)
            ..close(),
          Paint()..color = const Color(0xFFF5F0E1),
        );
      case StuckKind.weed:
        final p = Paint()
          ..color = const Color(0xFF4CAF50)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * .12
          ..strokeCap = StrokeCap.round;
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - s * .3, c.dy - s * .3)
            ..quadraticBezierTo(
              c.dx + s * .3,
              c.dy - s * .1,
              c.dx - s * .1,
              c.dy + s * .1,
            )
            ..quadraticBezierTo(
              c.dx - s * .3,
              c.dy + s * .3,
              c.dx + s * .3,
              c.dy + s * .35,
            ),
          p,
        );
      case StuckKind.shell:
        final r = Rect.fromCenter(center: c, width: s * .6, height: s * .5);
        canvas.drawPath(
          Path()
            ..moveTo(r.left, r.bottom)
            ..quadraticBezierTo(r.left, r.top, r.center.dx, r.top)
            ..quadraticBezierTo(r.right, r.top, r.right, r.bottom)
            ..close(),
          Paint()..color = const Color(0xFFFFB3C7),
        );
        final l = Paint()
          ..color = Colors.white.withValues(alpha: .7)
          ..strokeWidth = 2.5;
        for (var k = -2; k <= 2; k++) {
          canvas.drawLine(
            Offset(c.dx, r.bottom),
            Offset(c.dx + k * s * .1, r.top + s * .08),
            l,
          );
        }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _BinPainter extends CustomPainter {
  const _BinPainter({required this.open});

  final bool open;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final body = Path()
      ..moveTo(s * .2, s * .32)
      ..lineTo(s * .8, s * .32)
      ..lineTo(s * .72, s * .95)
      ..lineTo(s * .28, s * .95)
      ..close();
    if (open) {
      canvas.drawCircle(
        Offset(s * .5, s * .6),
        s * .5,
        Paint()
          ..color = const Color(0x88FFF4B0)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      );
    }
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF7ED957), Color(0xFF3E9E3A)],
        ).createShader(Offset.zero & size),
    );
    final lid = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * .14, s * .2, s * .72, s * .12),
      Radius.circular(s * .05),
    );
    canvas.save();
    if (open) {
      canvas.translate(s * .14, s * .26);
      canvas.rotate(-.6);
      canvas.translate(-s * .14, -s * .26);
    }
    canvas.drawRRect(lid, Paint()..color = const Color(0xFF2F7D2C));
    canvas.restore();
    final rib = Paint()
      ..color = Colors.white.withValues(alpha: .35)
      ..strokeWidth = 4;
    for (final x in [.38, .5, .62]) {
      canvas.drawLine(Offset(s * x, s * .42), Offset(s * x, s * .86), rib);
    }
  }

  @override
  bool shouldRepaint(covariant _BinPainter old) => old.open != open;
}
