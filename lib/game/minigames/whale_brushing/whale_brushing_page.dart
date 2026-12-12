import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import '../../../services/audio_service.dart';

import '../../../app/ocean_theme.dart';
import '../../../models/ocean_region.dart';
import '../../../services/game_services.dart';
import '../../../widgets/completion_card.dart';
import '../../../widgets/game_chrome.dart';
import '../../../widgets/ocean_backdrop.dart';
import '../../../widgets/sea_art.dart';

enum _WhaleStage { toothpaste, brushing, rinsing, done }

/// Orkanın ağız ve diş yerleşimi; çizim ve dokunma aynı geometriyi kullanır.
class WhaleMouthLayout {
  WhaleMouthLayout(Size size)
    : mouth = Rect.fromCenter(
        center: Offset(size.width * .5, size.height * .64),
        width: math.min(size.width * .46, 560),
        height: size.height * .36,
      );

  final Rect mouth;

  static const teethPerRow = 4;
  static const toothCount = teethPerRow * 2;

  /// 0–3 üst sıra, 4–7 alt sıra.
  Rect tooth(int i) {
    final upper = i < teethPerRow;
    final col = i % teethPerRow;
    final w = mouth.width * .17;
    final h = mouth.height * .34;
    final x = mouth.left + mouth.width * (.2 + col * .2);
    final y = upper ? mouth.top + h * .55 : mouth.bottom - h * .55;
    return Rect.fromCenter(center: Offset(x, y), width: w, height: h);
  }
}

class WhaleBrushingPage extends StatefulWidget {
  const WhaleBrushingPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<WhaleBrushingPage> createState() => _WhaleBrushingPageState();
}

class _Foam {
  _Foam(this.position, this.radius);

  final Offset position;
  final double radius;
  double pop = 0; // 0 = duruyor, >0 = patlıyor
}

class _WhaleBrushingPageState extends State<WhaleBrushingPage>
    with SingleTickerProviderStateMixin {
  final _cleanliness = List<double>.filled(WhaleMouthLayout.toothCount, 0);
  final _foam = <_Foam>[];
  final _rng = math.Random();
  late final AnimationController _ticker = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat();
  _WhaleStage _stage = _WhaleStage.toothpaste;
  Offset? _toolPosition;
  Offset? _lastPosition;

  /// Aşama değişince çocuk parmağını kaldırıp yeni bir hareket başlatmalı;
  /// böylece fırçalama ve durulama tek hamlede bitmez.
  bool _needsRelease = false;

  String get _hint => switch (_stage) {
    _WhaleStage.toothpaste => 'Diş macununu fırçanın üzerine sürükle',
    _WhaleStage.brushing =>
      _cleanliness.where((c) => c >= .8).length >= 4
          ? 'Harika! Kalan sarı dişleri de fırçala'
          : 'Fırçayı dişlerin üzerinde sağa sola hareket ettir',
    _WhaleStage.rinsing =>
      _needsRelease
          ? 'Dişler pırıl pırıl! Şimdi suyla köpükleri durula'
          : 'Su kabuğunu köpüklerin üzerinde gezdir: ${_foam.where((f) => f.pop == 0).length} köpük kaldı',
    _WhaleStage.done => 'Orka pırıl pırıl oldu!',
  };

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_stage == _WhaleStage.done) return;
    setState(() => _stage = _WhaleStage.done);
    await GameServicesScope.of(context).completeRegion(widget.region);
  }

  void _brush(DragUpdateDetails details, Size size) {
    AudioService.instance.play(Sfx.brush, gapMs: 320);
    final current = details.localPosition;
    final last = _lastPosition;
    _lastPosition = current;
    _toolPosition = current;
    if (last == null) {
      setState(() {});
      return;
    }
    final movement = (current - last).distance;
    final layout = WhaleMouthLayout(size);
    if (!layout.mouth.inflate(40).contains(current) || movement < 2) {
      setState(() {});
      return;
    }
    for (var i = 0; i < _cleanliness.length; i++) {
      if (layout.tooth(i).inflate(26).contains(current)) {
        _cleanliness[i] = (_cleanliness[i] + movement / 150).clamp(0, 1);
        if (_foam.length < 70 && movement > 4 && _rng.nextDouble() < .5) {
          final t = layout.tooth(i);
          _foam.add(
            _Foam(
              Offset(
                t.left + _rng.nextDouble() * t.width,
                t.top + _rng.nextDouble() * t.height,
              ),
              9 + _rng.nextDouble() * 9,
            ),
          );
        }
      }
    }
    if (_cleanliness.every((value) => value >= .8)) {
      _stage = _WhaleStage.rinsing;
      _needsRelease = true;
      _toolPosition = null;
    }
    setState(() {});
  }

  void _rinse(DragUpdateDetails details) {
    AudioService.instance.play(Sfx.splash, volume: .6, gapMs: 520);
    final current = details.localPosition;
    _toolPosition = current;
    // Su, kabuğun ucundan aşağıya akar; o noktaya değen köpük patlar.
    final spray = current + const Offset(0, 46);
    for (final f in _foam) {
      if (f.pop == 0 && (f.position - spray).distance < 58) f.pop = .01;
    }
    setState(() {});
    if (_foam.every((f) => f.pop > 0)) {
      Future<void>.delayed(const Duration(milliseconds: 350), _finish);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanBackdrop(
        depth: 3,
        child: Stack(
          children: [
            Column(
              children: [
                GameTopBar(title: widget.region.title, subtitle: _hint),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = constraints.biggest;
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (details) {
                                _needsRelease = false;
                                _lastPosition = details.localPosition;
                                _toolPosition = details.localPosition;
                                setState(() {});
                              },
                              onPanUpdate: (details) {
                                if (_needsRelease) return;
                                if (_stage == _WhaleStage.brushing) {
                                  _brush(details, size);
                                } else if (_stage == _WhaleStage.rinsing) {
                                  _rinse(details);
                                }
                              },
                              onPanEnd: (_) {
                                _lastPosition = null;
                                _toolPosition = null;
                                setState(() {});
                              },
                              child: AnimatedBuilder(
                                animation: _ticker,
                                builder: (context, _) {
                                  for (final f in _foam) {
                                    if (f.pop > 0 && f.pop < 1) f.pop += .08;
                                  }
                                  return CustomPaint(
                                    painter: _WhalePainter(
                                      t: _ticker.value * 8,
                                      cleanliness: _cleanliness,
                                      foam: _foam,
                                      toolPosition: _toolPosition,
                                      stage: _stage,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          if (_stage == _WhaleStage.toothpaste)
                            Positioned(
                              left: 38,
                              bottom: 28,
                              right: 38,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Draggable<String>(
                                    data: 'paste',
                                    feedback: _ToolTile(
                                      item: SeaItem.toothpaste,
                                      label: 'Diş macunu',
                                      color: Color(0xFFEF6C91),
                                    ),
                                    childWhenDragging: Opacity(
                                      opacity: .3,
                                      child: _ToolTile(
                                        item: SeaItem.toothpaste,
                                        label: 'Diş macunu',
                                        color: Color(0xFFEF6C91),
                                      ),
                                    ),
                                    child: _ToolTile(
                                      item: SeaItem.toothpaste,
                                      label: 'Diş macunu',
                                      color: Color(0xFFEF6C91),
                                    ),
                                  ),
                                  DragTarget<String>(
                                    onWillAcceptWithDetails: (details) =>
                                        details.data == 'paste',
                                    onAcceptWithDetails: (_) => setState(() {
                                      _stage = _WhaleStage.brushing;
                                    }),
                                    builder: (context, candidates, _) =>
                                        _ToolTile(
                                          item: SeaItem.toothbrush,
                                          label: candidates.isEmpty
                                              ? 'Diş fırçası'
                                              : 'Buraya bırak!',
                                          color: candidates.isEmpty
                                              ? const Color(0xFF60B8EB)
                                              : OceanColors.aqua,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 10,
                            child: Center(child: HintPill(text: _hint)),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
            if (_stage == _WhaleStage.done)
              Positioned.fill(
                child: CompletionCard(
                  message: 'Pırıl pırıl!',
                  detail: 'Orka gülümsüyor ve sana teşekkür ediyor.',
                  onContinue: () => Navigator.pop(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.item,
    required this.label,
    required this.color,
  });

  final SeaItem item;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 210,
        height: 86,
        padding: const EdgeInsets.only(left: 8, right: 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .94),
          borderRadius: BorderRadius.circular(43),
          border: Border.all(color: color, width: 5),
          boxShadow: const [
            BoxShadow(color: Color(0x33002D43), blurRadius: 10),
          ],
        ),
        child: Row(
          children: [
            SeaItemArt(item, size: 70),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  color: OceanColors.ink,
                  fontSize: 18,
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

class _WhalePainter extends CustomPainter {
  _WhalePainter({
    required this.t,
    required this.cleanliness,
    required this.foam,
    required this.toolPosition,
    required this.stage,
  });

  final double t;
  final List<double> cleanliness;
  final List<_Foam> foam;
  final Offset? toolPosition;
  final _WhaleStage stage;

  static const _black = Color(0xFF1B2733);
  static const _blackLight = Color(0xFF3A4E60);

  bool get happy => stage == _WhaleStage.done;

  @override
  void paint(Canvas canvas, Size size) {
    final layout = WhaleMouthLayout(size);
    final mouth = layout.mouth;
    final bob =
        math.sin(t * 1.6) * 6 + (happy ? -math.sin(t * 6).abs() * 12 : 0);
    canvas.save();
    canvas.translate(0, bob * .4);
    final head = Rect.fromCenter(
      center: Offset(mouth.center.dx, mouth.center.dy - mouth.height * .3),
      width: mouth.width * 1.55,
      height: mouth.height * 2.25,
    );
    _body(canvas, head, mouth);
    _eyes(canvas, head);
    _mouth(canvas, layout);
    canvas.restore();
    _foamLayer(canvas);
    _tool(canvas);
    if (happy) _spout(canvas, head.topCenter + Offset(0, bob * .4));
  }

  void _body(Canvas canvas, Rect head, Rect mouth) {
    // Sırt yüzgeci
    final fin = Path()
      ..moveTo(head.center.dx - head.width * .1, head.top + 30)
      ..quadraticBezierTo(
        head.center.dx + head.width * .02,
        head.top - head.height * .16,
        head.center.dx + head.width * .14,
        head.top - head.height * .14,
      )
      ..quadraticBezierTo(
        head.center.dx + head.width * .06,
        head.top - head.height * .05,
        head.center.dx + head.width * .12,
        head.top + 30,
      )
      ..close();
    canvas.drawPath(fin, Paint()..color = _black);
    // Yan yüzgeçler sallanır
    for (final side in [-1.0, 1.0]) {
      final wave =
          math.sin(t * 3 + side) * .18 + (happy ? math.sin(t * 9) * .2 : 0);
      canvas.save();
      final pivot = Offset(
        head.center.dx + side * head.width * .44,
        head.center.dy + head.height * .22,
      );
      canvas.translate(pivot.dx, pivot.dy);
      canvas.rotate(side * (.5 + wave));
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(side * head.width * .14, 0),
          width: head.width * .32,
          height: head.height * .17,
        ),
        Paint()..color = _black,
      );
      canvas.restore();
    }
    canvas.drawOval(head, shaded(head, _blackLight, _black));
    // Beyaz çene/karın
    final belly = Rect.fromCenter(
      center: Offset(head.center.dx, mouth.bottom + mouth.height * .02),
      width: head.width * .78,
      height: mouth.height * 1.25,
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(head));
    canvas.drawOval(
      belly,
      shaded(belly, Colors.white, const Color(0xFFD8E6EE)),
    );
    canvas.restore();
    // Orkanın meşhur göz lekeleri
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      final c = Offset(
        head.center.dx + side * head.width * .25,
        head.top + head.height * .3,
      );
      canvas.translate(c.dx, c.dy);
      canvas.rotate(side * -.35);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: head.width * .27,
          height: head.height * .13,
        ),
        Paint()..color = const Color(0xFFF4F8FA),
      );
      canvas.restore();
    }
    // Parlama
    canvas.drawOval(
      Rect.fromCenter(
        center: head.topCenter + Offset(-head.width * .16, head.height * .1),
        width: head.width * .26,
        height: head.height * .06,
      ),
      Paint()..color = Colors.white.withValues(alpha: .18),
    );
  }

  void _eyes(Canvas canvas, Rect head) {
    final blink = (t % 4.2) < .14;
    for (final side in [-1.0, 1.0]) {
      final eye = Offset(
        head.center.dx + side * head.width * .19,
        head.top + head.height * .4,
      );
      if (happy || blink) {
        canvas.drawArc(
          Rect.fromCenter(center: eye, width: 40, height: 28),
          math.pi + .3,
          math.pi - .6,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 7
            ..strokeCap = StrokeCap.round
            ..color = Colors.white,
        );
      } else {
        canvas.drawCircle(eye, 19, Paint()..color = Colors.white);
        canvas.drawCircle(
          eye + const Offset(2, 3),
          12,
          Paint()..color = OceanColors.ink,
        );
        canvas.drawCircle(
          eye + const Offset(-3, -3),
          4.5,
          Paint()..color = Colors.white,
        );
      }
      canvas.drawOval(
        Rect.fromCenter(
          center: eye + Offset(side * 10, 34),
          width: 44,
          height: 20,
        ),
        Paint()..color = const Color(0x66FF8FA8),
      );
    }
  }

  void _mouth(Canvas canvas, WhaleMouthLayout layout) {
    final mouth = layout.mouth;
    final rr = RRect.fromRectAndRadius(
      mouth,
      Radius.circular(mouth.height * .45),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF5A2238), Color(0xFF8E3E5C)],
        ).createShader(mouth),
    );
    // Dil
    canvas.save();
    canvas.clipRRect(rr);
    canvas.drawOval(
      Rect.fromCenter(
        center: mouth.bottomCenter + Offset(0, -mouth.height * .05),
        width: mouth.width * .6,
        height: mouth.height * .55,
      ),
      Paint()..color = const Color(0xFFF07A92),
    );
    canvas.restore();
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = const Color(0xFF14202A),
    );
    for (var i = 0; i < cleanliness.length; i++) {
      _tooth(
        canvas,
        layout.tooth(i),
        i,
        cleanliness[i],
        i < WhaleMouthLayout.teethPerRow,
      );
    }
  }

  void _tooth(Canvas canvas, Rect r, int i, double clean, bool upper) {
    final path = Path();
    if (upper) {
      path
        ..moveTo(r.left, r.top)
        ..lineTo(r.right, r.top)
        ..lineTo(r.right, r.center.dy)
        ..quadraticBezierTo(r.right, r.bottom, r.center.dx, r.bottom)
        ..quadraticBezierTo(r.left, r.bottom, r.left, r.center.dy)
        ..close();
    } else {
      path
        ..moveTo(r.left, r.bottom)
        ..lineTo(r.right, r.bottom)
        ..lineTo(r.right, r.center.dy)
        ..quadraticBezierTo(r.right, r.top, r.center.dx, r.top)
        ..quadraticBezierTo(r.left, r.top, r.left, r.center.dy)
        ..close();
    }
    final dirty = const Color(0xFFD2B055);
    canvas.drawPath(
      path,
      shaded(
        r,
        Color.lerp(const Color(0xFFF1E3A6), Colors.white, clean)!,
        Color.lerp(dirty, const Color(0xFFDDEFF7), clean)!,
      ),
    );
    // Kir lekeleri fırçaladıkça tek tek kaybolur.
    final rnd = math.Random(i * 13 + 5);
    final spots = 4;
    for (var k = 0; k < spots; k++) {
      final threshold = (k + 1) / (spots + 1);
      if (clean >= threshold) continue;
      final fade = (1 - clean / threshold).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(
          r.left + r.width * (.2 + rnd.nextDouble() * .6),
          r.top + r.height * (.2 + rnd.nextDouble() * .6),
        ),
        r.width * (.09 + rnd.nextDouble() * .06),
        Paint()..color = const Color(0xFF7D6230).withValues(alpha: .85 * fade),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0x33000000),
    );
    if (clean >= .8) {
      final pulse = (math.sin(t * 5 + i) + 1) / 2;
      paintSparkle(
        canvas,
        r.center + Offset(-r.width * .18, -r.height * .12),
        6 + pulse * 7,
        opacity: .5 + pulse * .5,
      );
    }
  }

  void _foamLayer(Canvas canvas) {
    for (final f in foam) {
      if (f.pop >= 1) continue;
      if (f.pop > 0) {
        // Patlayan köpük halkası
        canvas.drawCircle(
          f.position,
          f.radius * (1 + f.pop * 1.4),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3 * (1 - f.pop)
            ..color = Colors.white.withValues(alpha: 1 - f.pop),
        );
        continue;
      }
      canvas.drawCircle(
        f.position,
        f.radius,
        Paint()..color = const Color(0xEEFFFFFF),
      );
      canvas.drawCircle(
        f.position,
        f.radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0x6680D8F0),
      );
      canvas.drawCircle(
        f.position + Offset(-f.radius * .35, -f.radius * .35),
        f.radius * .22,
        Paint()..color = const Color(0xFFB8F1FF),
      );
    }
  }

  void _tool(Canvas canvas) {
    final p = toolPosition;
    if (p == null) return;
    if (stage == _WhaleStage.rinsing) {
      // Su dolu kabuk; ucundan dökülen su
      final stream = Path()
        ..moveTo(p.dx - 8, p.dy + 10)
        ..quadraticBezierTo(p.dx - 14, p.dy + 30, p.dx - 4, p.dy + 60)
        ..lineTo(p.dx + 12, p.dy + 60)
        ..quadraticBezierTo(p.dx + 8, p.dy + 30, p.dx + 10, p.dy + 10)
        ..close();
      canvas.drawPath(stream, Paint()..color = const Color(0xAA8DE6FF));
      for (var i = 0; i < 6; i++) {
        final ph = (t * 3 + i / 6) % 1;
        canvas.drawCircle(
          p + Offset(math.sin(i * 2.1) * 26, 50 + ph * 34),
          4 + (i % 3) * 1.5,
          Paint()..color = const Color(0xFFB6F5FF).withValues(alpha: 1 - ph),
        );
      }
      canvas.save();
      canvas.translate(p.dx, p.dy - 8);
      canvas.rotate(.5);
      SeaItemPainter(SeaItem.waterShell).paint(canvas, const Size(80, 80));
      canvas.restore();
    } else if (stage == _WhaleStage.brushing) {
      canvas.save();
      canvas.translate(p.dx - 60, p.dy - 34);
      SeaItemPainter(SeaItem.toothbrush).paint(canvas, const Size(120, 120));
      canvas.restore();
      canvas.drawOval(
        Rect.fromCenter(center: p + const Offset(0, -2), width: 34, height: 16),
        Paint()..color = const Color(0xFFB8FFF0),
      );
    }
  }

  void _spout(Canvas canvas, Offset top) {
    for (var i = 0; i < 9; i++) {
      final ph = (t * 1.4 + i / 9) % 1;
      final a = -math.pi / 2 + (i - 4) * .16;
      final d = 30 + ph * 140;
      canvas.drawCircle(
        top + Offset(math.cos(a) * d, math.sin(a) * d + ph * ph * 60),
        9 * (1 - ph * .5),
        Paint()..color = const Color(0xFF9BE7FF).withValues(alpha: 1 - ph),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WhalePainter oldDelegate) => true;
}
