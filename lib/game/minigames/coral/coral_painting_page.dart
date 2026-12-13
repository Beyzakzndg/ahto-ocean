import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/guide_hand.dart';
import '../common/mini_game_shell.dart';

/// Mercan Boyama: boya kovasından renk seç, resimdeki bölgeye dokun; bölge
/// dokunulan yerden yayılarak boyanır. Bütün bölgeler boyanınca biter.
class CoralPaintingPage extends StatefulWidget {
  const CoralPaintingPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<CoralPaintingPage> createState() => _CoralPaintingPageState();
}

class _Fill {
  _Fill(this.color, this.origin);
  final Color color;
  final Offset origin;
  double t = 0;
}

class _CoralPaintingPageState extends State<CoralPaintingPage>
    with SingleTickerProviderStateMixin {
  static const palette = [
    Color(0xFFFF6B6B),
    Color(0xFFFF9F43),
    Color(0xFFFFD93D),
    Color(0xFF6BCB77),
    Color(0xFF4D96FF),
    Color(0xFF9B5DE5),
    Color(0xFFFF8FB1),
    Color(0xFF8D6E63),
  ];
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();
  final Map<int, _Fill> _fills = {};
  int _color = 0;
  bool _pickedOnce = false;

  @override
  void initState() {
    super.initState();
    _clock.addListener(() {
      var changed = false;
      for (final f in _fills.values) {
        if (f.t < 1) {
          f.t = math.min(1, f.t + .045);
          changed = true;
        }
      }
      if (changed) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _paint(Offset local, Rect pic) {
    final shapes = _Picture.shapes(pic);
    for (var i = shapes.length - 1; i >= 0; i--) {
      if (shapes[i].contains(local)) {
        AudioService.instance.play(Sfx.splash, volume: .5, gapMs: 120);
        if (!_fills.containsKey(i)) {
          AudioService.instance.play(Sfx.sparkle, volume: .5);
        }
        setState(() => _fills[i] = _Fill(palette[_color], local));
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _Picture.count;
    final colored = _fills.length;
    return MiniGameShell(
      region: widget.region,
      done: colored == total && _fills.values.every((f) => f.t >= 1),
      progress: colored / total,
      depth: 1.4,
      doneMessage: 'Rengârenk!',
      doneDetail: 'Mercan resmin harika oldu.',
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final h = c.maxHeight;
          final paletteH = math.min(110.0, h * .2);
          final picH = h - paletteH - 20;
          final picW = math.min(w - 40, picH * 1.6);
          final pic = Rect.fromLTWH((w - picW) / 2, 6, picW, picH);
          final nextEmpty = [
            for (var i = 0; i < total; i++)
              if (!_fills.containsKey(i)) i,
          ];
          final potW = math.min(90.0, (w - 40) / palette.length);
          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _paint(d.localPosition, pic),
                  child: CustomPaint(
                    painter: _Picture(pic: pic, fills: _fills),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 6,
                height: paletteH,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < palette.length; i++)
                      GestureDetector(
                        key: Key('paint_$i'),
                        onTap: () {
                          AudioService.instance.play(Sfx.pop, volume: .7);
                          setState(() {
                            _color = i;
                            _pickedOnce = true;
                          });
                        },
                        child: AnimatedScale(
                          scale: i == _color ? 1.18 : .92,
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutBack,
                          child: SizedBox(
                            width: potW,
                            height: paletteH,
                            child: CustomPaint(
                              painter: _PotPainter(palette[i], i == _color),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Bölge noktaları (testler ve erişilebilirlik için görünmez işaretler)
              for (var i = 0; i < total; i++)
                Positioned(
                  left: _Picture.anchor(pic, i).dx,
                  top: _Picture.anchor(pic, i).dy,
                  child: IgnorePointer(
                    child: SizedBox(key: Key('region_$i'), width: 1, height: 1),
                  ),
                ),
              if (!_pickedOnce)
                Positioned.fill(
                  child: GuideHand.tap(
                    at: Offset(
                      w / 2 - potW * palette.length / 2 + potW * 4.5,
                      h - 6 - paletteH * .45,
                    ),
                  ),
                )
              else if (nextEmpty.isNotEmpty && colored < 2)
                Positioned.fill(
                  child: GuideHand.tap(
                    key: ValueKey(nextEmpty.first),
                    at: _Picture.anchor(pic, nextEmpty.first),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Picture extends CustomPainter {
  _Picture({required this.pic, required this.fills});

  final Rect pic;
  final Map<int, _Fill> fills;

  static const count = 12;

  static Offset _p(Rect r, double x, double y) =>
      Offset(r.left + r.width * x, r.top + r.height * y);

  /// Boyama bölgeleri (arkadan öne).
  static List<Path> shapes(Rect r) {
    Path oval(double x, double y, double w, double h) => Path()
      ..addOval(
        Rect.fromCenter(
          center: _p(r, x, y),
          width: r.width * w,
          height: r.height * h,
        ),
      );
    final water = Path()
      ..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(28)));
    final sand = Path()
      ..moveTo(r.left, r.top + r.height * .78)
      ..quadraticBezierTo(
        r.left + r.width * .3,
        r.top + r.height * .68,
        r.left + r.width * .55,
        r.top + r.height * .77,
      )
      ..quadraticBezierTo(
        r.left + r.width * .8,
        r.top + r.height * .85,
        r.right,
        r.top + r.height * .74,
      )
      ..lineTo(r.right, r.bottom - 20)
      ..quadraticBezierTo(r.right, r.bottom, r.right - 20, r.bottom)
      ..lineTo(r.left + 20, r.bottom)
      ..quadraticBezierTo(r.left, r.bottom, r.left, r.bottom - 20)
      ..close();
    final rock = oval(.12, .74, .22, .26);
    Path coral(double bx, double by, double s) {
      var p = Path();
      void branch(double x0, double y0, double x1, double y1, double wid) {
        final a = _p(r, x0, y0);
        final b = _p(r, x1, y1);
        final d = b - a;
        final len = d.distance;
        final m = Matrix4.identity()
          ..translateByDouble(a.dx, a.dy, 0, 1)
          ..rotateZ(math.atan2(d.dy, d.dx));
        final seg = Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(0, -wid / 2, len, wid),
              Radius.circular(wid / 2),
            ),
          );
        p = Path.combine(ui.PathOperation.union, p, seg.transform(m.storage));
      }

      final wd = r.width * .035 * s;
      branch(bx, by, bx, by - .38 * s, wd * 1.2);
      branch(bx, by - .18 * s, bx - .09 * s, by - .4 * s, wd);
      branch(bx, by - .24 * s, bx + .1 * s, by - .46 * s, wd);
      branch(bx - .09 * s, by - .4 * s, bx - .13 * s, by - .52 * s, wd * .8);
      branch(bx + .1 * s, by - .46 * s, bx + .07 * s, by - .58 * s, wd * .8);
      return p;
    }

    final fishBody = oval(.58, .3, .22, .2);
    final tail = Path()
      ..moveTo(_p(r, .68, .3).dx, _p(r, .68, .3).dy)
      ..lineTo(_p(r, .78, .18).dx, _p(r, .78, .18).dy)
      ..quadraticBezierTo(
        _p(r, .75, .3).dx,
        _p(r, .75, .3).dy,
        _p(r, .78, .42).dx,
        _p(r, .78, .42).dy,
      )
      ..close();
    final shell = Path();
    final sc = _p(r, .82, .86);
    final sr = r.height * .1;
    shell.moveTo(sc.dx, sc.dy + sr * .3);
    for (var i = 0; i <= 8; i++) {
      final a = math.pi + i / 8 * math.pi;
      final rr = sr * (i.isEven ? 1 : .9);
      shell.lineTo(sc.dx + math.cos(a) * rr, sc.dy + math.sin(a) * rr);
    }
    shell.close();
    final star = Path();
    final stc = _p(r, .45, .88);
    final str = r.height * .08;
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? str : str * .45;
      final q = stc + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? star.moveTo(q.dx, q.dy) : star.lineTo(q.dx, q.dy);
    }
    star.close();
    final weed = Path();
    final wx = r.left + r.width * .92;
    weed.moveTo(wx - 10, r.top + r.height * .8);
    for (var i = 0; i <= 6; i++) {
      final y = r.top + r.height * (.8 - i * .1);
      weed.lineTo(wx + (i.isEven ? -18 : 6), y);
    }
    for (var i = 6; i >= 0; i--) {
      final y = r.top + r.height * (.8 - i * .1);
      weed.lineTo(wx + (i.isEven ? 0 : 24), y);
    }
    weed.close();
    return [
      water,
      sand,
      rock,
      coral(.3, .78, 1),
      coral(.66, .8, .7),
      weed,
      fishBody,
      tail,
      oval(.2, .2, .06, .1),
      oval(.27, .1, .04, .065),
      shell,
      star,
    ];
  }

  /// Elin gösterdiği nokta (her bölgenin içinde).
  static Offset anchor(Rect r, int i) => switch (i) {
    0 => _p(r, .45, .45),
    1 => _p(r, .6, .93),
    2 => _p(r, .12, .74),
    3 => _p(r, .3, .6),
    4 => _p(r, .66, .66),
    5 => Offset(r.left + r.width * .92 - 8, r.top + r.height * .6),
    6 => _p(r, .55, .3),
    7 => _p(r, .74, .3),
    8 => _p(r, .2, .2),
    9 => _p(r, .27, .1),
    10 => _p(r, .82, .82),
    _ => _p(r, .45, .88),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final list = shapes(pic);
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF2E3A59);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        pic.shift(const Offset(0, 8)),
        const Radius.circular(28),
      ),
      Paint()..color = const Color(0x33002B40),
    );
    for (var i = 0; i < list.length; i++) {
      final path = list[i];
      final b = path.getBounds();
      canvas.drawPath(path, Paint()..color = Colors.white);
      final f = fills[i];
      if (f != null) {
        canvas.save();
        canvas.clipPath(path);
        final reach = (b.topLeft - b.bottomRight).distance;
        final light = Color.lerp(f.color, Colors.white, .35)!;
        final dark = Color.lerp(f.color, Colors.black, .15)!;
        canvas.drawCircle(
          f.origin,
          reach * Curves.easeOut.transform(f.t),
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [light, f.color, dark],
            ).createShader(b),
        );
        canvas.restore();
      }
      canvas.drawPath(path, outline);
    }
    // Süs: balık gözü ve gülümseme, kabuk çizgileri
    final eye = _p(pic, .52, .27);
    canvas.drawCircle(eye, pic.height * .03, Paint()..color = Colors.white);
    canvas.drawCircle(eye, pic.height * .03, outline);
    canvas.drawCircle(
      eye + const Offset(2, 2),
      pic.height * .014,
      Paint()..color = const Color(0xFF2E3A59),
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: _p(pic, .51, .34),
        width: pic.width * .04,
        height: pic.height * .04,
      ),
      .2,
      math.pi - .4,
      false,
      outline,
    );
  }

  @override
  bool shouldRepaint(covariant _Picture old) => true;
}

class _PotPainter extends CustomPainter {
  _PotPainter(this.color, this.selected);
  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * .14, h * .38, w * .72, h * .52),
      Radius.circular(w * .18),
    );
    canvas.drawRRect(
      body.shift(const Offset(0, 5)),
      Paint()..color = const Color(0x33002B40),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFF4F8FB), Color(0xFFB9CBD8)],
        ).createShader(body.outerRect),
    );
    // boya taşması
    final blob = Path()
      ..addOval(Rect.fromLTWH(w * .1, h * .24, w * .8, h * .3));
    canvas.drawPath(
      blob,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.3, -.5),
          colors: [Color.lerp(color, Colors.white, .45)!, color],
        ).createShader(blob.getBounds()),
    );
    canvas.drawOval(
      Rect.fromLTWH(w * .4, h * .5, w * .16, h * .2),
      Paint()..color = color,
    );
    if (selected) {
      canvas.drawRRect(
        body.inflate(4),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xFFFFD34C),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PotPainter old) =>
      old.selected != selected || old.color != color;
}
