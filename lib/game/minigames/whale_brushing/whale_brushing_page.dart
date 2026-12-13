import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import '../../../services/audio_service.dart';

import '../../../app/ocean_theme.dart';
import '../../../models/ocean_region.dart';
import '../../../services/game_services.dart';
import '../../../widgets/completion_card.dart';
import '../../../widgets/game_chrome.dart';
import '../../../widgets/guide_hand.dart';
import '../../../widgets/ocean_backdrop.dart';
import '../../../widgets/sea_art.dart';

enum _WhaleStage { toothpaste, brushing, rinsing, done }

/// Orkanın ağız ve diş yerleşimi; çizim ve dokunma aynı geometriyi kullanır.
class WhaleMouthLayout {
  factory WhaleMouthLayout(Size size) {
    final side = math.min(size.width * .62, size.height * 1.05);
    final box = Rect.fromCenter(
      center: Offset(size.width * .5, size.height * .5),
      width: side,
      height: side,
    );
    return WhaleMouthLayout._(
      box,
      Rect.fromCenter(
        center: Offset(box.left + side * .5, box.top + side * .68),
        width: side * .40,
        height: side * .22,
      ),
    );
  }

  WhaleMouthLayout._(this.box, this.mouth);

  /// Önden orka sprite'ının kare kutusu.
  final Rect box;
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
    final y = upper ? mouth.top + h * .62 : mouth.bottom - h * .62;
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

  /// Aşamaya göre hareketli el yönlendirmesi.
  Widget _guide(Size size) {
    final layout = WhaleMouthLayout(size);
    final idle = _toolPosition == null;
    switch (_stage) {
      case _WhaleStage.toothpaste:
        return GuideHand.drag(
          from: Offset(38 + 105, size.height - 28 - 43),
          to: Offset(size.width - 38 - 105, size.height - 28 - 43),
        );
      case _WhaleStage.brushing:
        var dirtiest = 0;
        for (var i = 1; i < _cleanliness.length; i++) {
          if (_cleanliness[i] < _cleanliness[dirtiest]) dirtiest = i;
        }
        return GuideHand.rub(
          at: layout.tooth(dirtiest).center,
          width: layout.mouth.width * .3,
          visible: idle,
        );
      case _WhaleStage.rinsing:
        final left = _foam.where((f) => f.pop == 0);
        return GuideHand.rub(
          at: left.isEmpty
              ? layout.mouth.center
              : left.first.position - const Offset(0, 46),
          visible: idle,
        );
      case _WhaleStage.done:
        return const SizedBox.shrink();
    }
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
        final before = _cleanliness[i];
        _cleanliness[i] = (_cleanliness[i] + movement / 150).clamp(0, 1);
        if (before < .8 && _cleanliness[i] >= .8) {
          // Her diş temizlendiğinde ayrı bir "parıl" sesi.
          AudioService.instance.play(Sfx.sparkle, volume: .8, gapMs: 0);
        }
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
                                  final layout = WhaleMouthLayout(size);
                                  final t = _ticker.value * 8;
                                  final happy = _stage == _WhaleStage.done;
                                  final bob = _WhalePainter.bobFor(t, happy);
                                  final blink = happy || (t % 4.2) < .14;
                                  return Stack(
                                    children: [
                                      Positioned.fromRect(
                                        rect: layout.box.shift(Offset(0, bob)),
                                        child: Image.asset(
                                          blink
                                              ? 'assets/characters/orca_front_blink.png'
                                              : 'assets/characters/orca_front.png',
                                          key: const Key('orca_front'),
                                          fit: BoxFit.contain,
                                          gaplessPlayback: true,
                                          errorBuilder: (_, _, _) =>
                                              const SizedBox.shrink(),
                                        ),
                                      ),
                                      Positioned.fill(
                                        child: CustomPaint(
                                          painter: _WhalePainter(
                                            t: _ticker.value * 8,
                                            cleanliness: _cleanliness,
                                            foam: _foam,
                                            toolPosition: _toolPosition,
                                            stage: _stage,
                                          ),
                                        ),
                                      ),
                                    ],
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
                          Positioned.fill(child: _guide(size)),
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

  bool get happy => stage == _WhaleStage.done;

  static double bobFor(double t, bool happy) =>
      (math.sin(t * 1.6) * 6 + (happy ? -math.sin(t * 6).abs() * 12 : 0)) * .4;

  @override
  void paint(Canvas canvas, Size size) {
    final layout = WhaleMouthLayout(size);
    final bob = bobFor(t, happy);
    canvas.save();
    canvas.translate(0, bob);
    _mouth(canvas, layout);
    canvas.restore();
    _foamLayer(canvas);
    _tool(canvas, size);
    if (happy) {
      final box = layout.box;
      _spout(canvas, Offset(box.center.dx, box.top + box.height * .21 + bob));
    }
  }

  void _mouth(Canvas canvas, WhaleMouthLayout layout) {
    final mouth = layout.mouth;
    final rr = RRect.fromRectAndCorners(
      mouth,
      topLeft: Radius.circular(mouth.height * .38),
      topRight: Radius.circular(mouth.height * .38),
      bottomLeft: Radius.circular(mouth.height * .62),
      bottomRight: Radius.circular(mouth.height * .62),
    );
    // Dudak çevresi (pembe kenar, hafif gölge)
    canvas.drawRRect(
      rr.inflate(7).shift(const Offset(0, 4)),
      Paint()
        ..color = const Color(0x55152036)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawRRect(
      rr.inflate(6),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE88AA4), Color(0xFFB64F72)],
        ).createShader(mouth.inflate(6)),
    );
    // Ağız içi: derinlik için koyu merkez
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -.1),
          radius: .75,
          colors: const [
            Color(0xFF3A0F22),
            Color(0xFF6E2443),
            Color(0xFF9B3F62),
          ],
          stops: const [0, .6, 1],
        ).createShader(mouth),
    );
    canvas.save();
    canvas.clipRRect(rr);
    // Dil
    final tongue = Rect.fromCenter(
      center: mouth.bottomCenter + Offset(0, -mouth.height * .08),
      width: mouth.width * .62,
      height: mouth.height * .62,
    );
    canvas.drawOval(
      tongue,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.2, -.5),
          colors: [Color(0xFFFFA3B5), Color(0xFFE0607E)],
        ).createShader(tongue),
    );
    canvas.drawLine(
      tongue.topCenter + Offset(0, tongue.height * .15),
      tongue.topCenter + Offset(0, tongue.height * .38),
      Paint()
        ..color = const Color(0x66A0304E)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    // Dişetleri
    final gum = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF59AB0), Color(0xFFD9718F)],
      ).createShader(mouth);
    canvas.drawRect(
      Rect.fromLTWH(mouth.left, mouth.top, mouth.width, mouth.height * .13),
      gum,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        mouth.left,
        mouth.bottom - mouth.height * .13,
        mouth.width,
        mouth.height * .13,
      ),
      gum,
    );
    canvas.restore();
    for (var i = 0; i < cleanliness.length; i++) {
      _tooth(
        canvas,
        layout.tooth(i),
        i,
        cleanliness[i],
        i < WhaleMouthLayout.teethPerRow,
      );
    }
    // Üst dudakta parlama
    canvas.drawArc(
      mouth.deflate(2),
      math.pi * 1.15,
      math.pi * .25,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: .45),
    );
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
      path.shift(const Offset(0, 3)),
      Paint()..color = const Color(0x55300818),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.3),
          radius: .9,
          colors: [
            Color.lerp(const Color(0xFFF6EAB4), Colors.white, clean)!,
            Color.lerp(dirty, const Color(0xFFD3E4F2), clean)!,
          ],
        ).createShader(r),
    );
    canvas.drawOval(
      Rect.fromLTWH(
        r.left + r.width * .2,
        r.top + r.height * (upper ? .18 : .3),
        r.width * .22,
        r.height * .3,
      ),
      Paint()..color = Colors.white.withValues(alpha: .35 + clean * .5),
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

  void _tool(Canvas canvas, Size size) {
    var p = toolPosition;
    if (p == null && stage == _WhaleStage.brushing) {
      // Parmak kalkınca fırça ağzın yanında bekler ve hafifçe sallanır;
      // en kirli dişi işaret eden bir parıltı çıkar.
      final layout = WhaleMouthLayout(size);
      var dirtiest = 0;
      for (var i = 1; i < cleanliness.length; i++) {
        if (cleanliness[i] < cleanliness[dirtiest]) dirtiest = i;
      }
      final target = layout.tooth(dirtiest).center;
      final rest = Offset.lerp(
        layout.mouth.centerRight + const Offset(90, 0),
        target,
        (math.sin(t * 2.4) + 1) / 2 * .55,
      )!;
      paintSparkle(canvas, target, 10 + math.sin(t * 6).abs() * 8);
      p = rest;
    }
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
