import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/guide_hand.dart';
import '../common/mini_game_shell.dart';

/// Kabuk Bulmaca: renkli kabuk parçalarını kayadaki aynı şekilli
/// yuvalara sürükle (şekil eşleştirme). Yanlış yuvada parça nazikçe
/// tepsiye geri yüzer.
class ShellPuzzlePage extends StatefulWidget {
  const ShellPuzzlePage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<ShellPuzzlePage> createState() => _ShellPuzzlePageState();
}

enum PuzzleShape { circle, triangle, square, star, heart }

class _ShellPuzzlePageState extends State<ShellPuzzlePage>
    with SingleTickerProviderStateMixin {
  static const colors = [
    Color(0xFFFF8FB1),
    Color(0xFFFFD166),
    Color(0xFF6FD3FF),
    Color(0xFF9B8CFF),
    Color(0xFFFF7A59),
  ];
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();
  final _placed = List<bool>.filled(PuzzleShape.values.length, false);
  // Tepsideki sıra karışık; yuvalar sabit sırada.
  final _trayOrder = [3, 0, 4, 1, 2];
  int? _hover;

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _place(int i) {
    AudioService.instance.play(Sfx.pop);
    AudioService.instance.play(Sfx.giggle, volume: .6);
    setState(() {
      _placed[i] = true;
      _hover = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final count = _placed.where((p) => p).length;
    return MiniGameShell(
      region: widget.region,
      done: count == _placed.length,
      progress: count / _placed.length,
      depth: 4,
      doneMessage: 'Bulmaca tamam!',
      doneDetail: 'Bütün kabuklar yerine oturdu.',
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final h = c.maxHeight;
          final s = math.min(w / 7, h * .26);
          final board = Rect.fromCenter(
            center: Offset(w / 2, h * .33),
            width: s * 6.4,
            height: s * 1.9,
          );
          Offset slot(int i) =>
              Offset(board.left + board.width * (.1 + i * .2), board.center.dy);
          Offset tray(int k) => Offset(w * (.14 + k * .18), h * .78);
          final firstFree = _placed.indexOf(false);
          return AnimatedBuilder(
            animation: _clock,
            builder: (context, _) {
              final t = _clock.value * math.pi * 2;
              return Stack(
                children: [
                  Positioned.fromRect(
                    rect: board,
                    child: const CustomPaint(painter: _RockPainter()),
                  ),
                  for (var i = 0; i < PuzzleShape.values.length; i++)
                    Positioned(
                      left: slot(i).dx - s / 2,
                      top: slot(i).dy - s / 2,
                      width: s,
                      height: s,
                      child: DragTarget<int>(
                        key: Key('slot_$i'),
                        onWillAcceptWithDetails: (d) {
                          if (d.data == i) setState(() => _hover = i);
                          return d.data == i && !_placed[i];
                        },
                        onLeave: (_) => setState(() => _hover = null),
                        onAcceptWithDetails: (_) => _place(i),
                        builder: (context, _, _) => CustomPaint(
                          painter: _ShapePainter(
                            PuzzleShape.values[i],
                            colors[i],
                            hole: !_placed[i],
                            glow: _hover == i,
                          ),
                        ),
                      ),
                    ),
                  for (var k = 0; k < _trayOrder.length; k++)
                    if (!_placed[_trayOrder[k]])
                      Positioned(
                        left: tray(k).dx - s / 2,
                        top: tray(k).dy - s / 2 + math.sin(t + k) * 6,
                        width: s,
                        height: s,
                        child: _piece(_trayOrder[k], s),
                      ),
                  if (firstFree >= 0 && count == 0)
                    Positioned.fill(
                      child: GuideHand.drag(
                        from: tray(_trayOrder.indexOf(firstFree)),
                        to: slot(firstFree),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _piece(int i, double s) {
    final art = CustomPaint(
      size: Size.square(s),
      painter: _ShapePainter(PuzzleShape.values[i], colors[i]),
    );
    return Draggable<int>(
      key: Key('piece_$i'),
      data: i,
      onDragStarted: () => AudioService.instance.play(Sfx.pickup, volume: .6),
      onDraggableCanceled: (_, _) =>
          AudioService.instance.play(Sfx.boing, volume: .5),
      feedback: Transform.scale(scale: 1.15, child: art),
      childWhenDragging: Opacity(opacity: .25, child: art),
      child: art,
    );
  }
}

Path shapePath(PuzzleShape shape, Rect r) {
  final c = r.center;
  final rad = r.width * .42;
  switch (shape) {
    case PuzzleShape.circle:
      return Path()..addOval(Rect.fromCircle(center: c, radius: rad));
    case PuzzleShape.square:
      return Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCircle(center: c, radius: rad * .85),
          Radius.circular(rad * .25),
        ),
      );
    case PuzzleShape.triangle:
      return Path()
        ..moveTo(c.dx, c.dy - rad)
        ..lineTo(c.dx + rad * .95, c.dy + rad * .7)
        ..lineTo(c.dx - rad * .95, c.dy + rad * .7)
        ..close();
    case PuzzleShape.star:
      final p = Path();
      for (var k = 0; k < 10; k++) {
        final a = -math.pi / 2 + k * math.pi / 5;
        final rr = k.isEven ? rad : rad * .45;
        final o = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
        k == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      return p..close();
    case PuzzleShape.heart:
      return Path()
        ..moveTo(c.dx, c.dy + rad * .85)
        ..cubicTo(
          c.dx - rad * 1.3,
          c.dy - rad * .05,
          c.dx - rad * .6,
          c.dy - rad * 1.05,
          c.dx,
          c.dy - rad * .45,
        )
        ..cubicTo(
          c.dx + rad * .6,
          c.dy - rad * 1.05,
          c.dx + rad * 1.3,
          c.dy - rad * .05,
          c.dx,
          c.dy + rad * .85,
        )
        ..close();
  }
}

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.shape, this.color, {this.hole = false, this.glow = false});

  final PuzzleShape shape;
  final Color color;
  final bool hole;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final path = shapePath(shape, r);
    if (hole) {
      if (glow) {
        canvas.drawPath(
          path,
          Paint()
            ..color = Colors.white.withValues(alpha: .8)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
        );
      }
      canvas.drawPath(path, Paint()..color = const Color(0x55301A0A));
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = color.withValues(alpha: .9),
      );
      return;
    }
    canvas.drawPath(
      path.shift(const Offset(0, 6)),
      Paint()
        ..color = Colors.black.withValues(alpha: .2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.45),
          radius: .9,
          colors: [
            Color.lerp(color, Colors.white, .65)!,
            color,
            Color.lerp(color, Colors.black, .25)!,
          ],
          stops: const [0, .5, 1],
        ).createShader(r),
    );
    // Kabuk çizgileri
    canvas.save();
    canvas.clipPath(path);
    final lines = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = Colors.white.withValues(alpha: .35);
    for (var k = -3; k <= 3; k++) {
      canvas.drawLine(
        Offset(r.center.dx, r.bottom),
        Offset(r.center.dx + k * r.width * .18, r.top),
        lines,
      );
    }
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white.withValues(alpha: .8),
    );
  }

  @override
  bool shouldRepaint(covariant _ShapePainter old) =>
      old.hole != hole || old.glow != glow;
}

class _RockPainter extends CustomPainter {
  const _RockPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(r, Radius.circular(size.height * .45));
    canvas.drawRRect(
      rr.shift(const Offset(0, 10)),
      Paint()..color = Colors.black.withValues(alpha: .18),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB9A08A), Color(0xFF8A6E58)],
        ).createShader(r),
    );
    final spot = Paint()..color = Colors.white.withValues(alpha: .12);
    for (var k = 0; k < 9; k++) {
      canvas.drawCircle(
        Offset(
          size.width * (.05 + k * .11),
          size.height * (k.isEven ? .15 : .88),
        ),
        size.height * .06,
        spot,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
