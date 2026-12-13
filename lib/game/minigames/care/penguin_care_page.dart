import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/guide_hand.dart';
import '../common/levels.dart';
import '../common/mini_game_shell.dart';

/// Penguen Bakımı: buzdan çıkan ıslak yavru pengueni havluyla kurula,
/// kovadaki balıklarla doyur, sonra sevdiği atkıyı seçip sıcacık sar.
/// Üç seviye, üç farklı yavru; her seviyede biraz daha fazla balık.
class PenguinCarePage extends StatefulWidget {
  const PenguinCarePage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<PenguinCarePage> createState() => _PenguinCarePageState();
}

enum _Step { dry, feed, scarf }

/// Bir yavru penguenin görünümü.
class _Chick {
  const _Chick({
    required this.back,
    required this.face,
    required this.belly,
    required this.fluffy,
    required this.scale,
  });

  final Color back;
  final Color face;
  final Color belly;
  final bool fluffy;
  final double scale;
}

const _chicks = [
  // Gri, tüylü minik yavru.
  _Chick(
    back: Color(0xFF8C98A8),
    face: Color(0xFFF4F7FA),
    belly: Color(0xFFE3E9EF),
    fluffy: true,
    scale: .85,
  ),
  // Klasik siyah-beyaz penguen.
  _Chick(
    back: Color(0xFF2B3446),
    face: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    fluffy: false,
    scale: .95,
  ),
  // İmparator yavrusu: siyah başlık, beyaz yüz, gri tüyler.
  _Chick(
    back: Color(0xFF9AA5B4),
    face: Color(0xFFFFFFFF),
    belly: Color(0xFFDCE3EA),
    fluffy: true,
    scale: 1,
  ),
];

const _scarfColors = [Color(0xFFFF5C7A), Color(0xFF4FB6FF), Color(0xFF7ED957)];

class _PenguinCarePageState extends State<PenguinCarePage>
    with
        TickerProviderStateMixin,
        GameClock<PenguinCarePage>,
        LevelFlow<PenguinCarePage> {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat();

  @override
  int get levelCount => 3;

  _Step _step = _Step.dry;
  double _wet = 1;
  int _fed = 0;
  int? _scarf;
  Offset? _towel;
  Duration _munchAt = longAgo;
  bool _beakHover = false;

  int get _fishNeeded => 2 + level;

  @override
  void setUpLevel(int level) {
    _step = _Step.dry;
    _wet = 1;
    _fed = 0;
    _scarf = null;
    _towel = null;
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _rub(Offset p, _Layout l) {
    if (_step != _Step.dry) return;
    final inside = (p - l.penguin).distance < l.size * .55;
    setState(() => _towel = p);
    if (!inside) return;
    AudioService.instance.play(Sfx.brush, volume: .35, gapMs: 200);
    setState(() => _wet = math.max(0.0, _wet - .03));
    if (_wet <= 0) {
      AudioService.instance.play(Sfx.sparkle);
      AudioService.instance.play(Sfx.chirp);
      setState(() {
        _step = _Step.feed;
        _towel = null;
      });
    }
  }

  void _eat() {
    AudioService.instance.play(Sfx.munch);
    setState(() {
      _fed++;
      _beakHover = false;
      _munchAt = gameNow;
    });
    if (_fed >= _fishNeeded) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (!mounted) return;
        AudioService.instance.play(Sfx.giggle);
        setState(() => _step = _Step.scarf);
      });
    }
  }

  void _wear(int i) {
    if (_step != _Step.scarf || _scarf != null) return;
    AudioService.instance.play(Sfx.swoosh);
    AudioService.instance.play(Sfx.sparkle, volume: .7);
    setState(() => _scarf = i);
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) levelFinished();
    });
  }

  double get _levelProgress => switch (_step) {
    _Step.dry => (1 - _wet) / 3,
    _Step.feed => 1 / 3 + _fed / _fishNeeded / 3,
    _Step.scarf => _scarf == null ? 2 / 3 : 1.0,
  };

  @override
  Widget build(BuildContext context) {
    return MiniGameShell(
      region: widget.region,
      done: allDone,
      progress: allDone ? 1 : (level + _levelProgress) / levelCount,
      doneMessage: 'Sıcacık penguenler!',
      doneDetail: 'Üç yavru penguen de kuru, tok ve mutlu.',
      background: CustomPaint(painter: _IceBackdrop(_clock)),
      child: LayoutBuilder(
        builder: (context, c) {
          final l = _Layout(Size(c.maxWidth, c.maxHeight), _chicks[level]);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (d) => _rub(d.localPosition, l),
            onPanUpdate: (d) => _rub(d.localPosition, l),
            onPanEnd: (_) => setState(() => _towel = null),
            child: AnimatedBuilder(
              animation: _clock,
              builder: (context, _) {
                final t = _clock.value * math.pi * 2 * 8;
                final munch = (gameNow - _munchAt).inMilliseconds;
                return Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _PenguinPainter(
                          layout: l,
                          chick: _chicks[level],
                          wet: _wet,
                          t: t,
                          chomp: munch < 450
                              ? math.sin(munch / 450 * math.pi)
                              : 0,
                          scarf: _scarf == null ? null : _scarfColors[_scarf!],
                          happy: _step == _Step.scarf && _scarf != null,
                          towel: _step == _Step.dry ? _towel : null,
                          openBeak: _beakHover,
                        ),
                      ),
                    ),
                    Positioned(
                      key: const Key('penguin'),
                      left: l.penguin.dx - l.size * .4,
                      top: l.penguin.dy - l.size * .5,
                      width: l.size * .8,
                      height: l.size,
                      child: const IgnorePointer(child: SizedBox.expand()),
                    ),
                    if (_step == _Step.feed) ..._feeding(l),
                    if (_step == _Step.scarf) ..._scarves(l),
                    if (_step == _Step.dry && _wet > .97)
                      Positioned.fill(
                        child: GuideHand.rub(at: l.penguin, width: l.size * .5),
                      ),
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

  List<Widget> _feeding(_Layout l) {
    final fishSize = l.size * .3;
    final left = _fishNeeded - _fed;
    return [
      // Kova ve içindeki balıklar.
      Positioned(
        left: l.bucket.dx - l.size * .36,
        top: l.bucket.dy - l.size * .12,
        width: l.size * .72,
        height: l.size * .5,
        child: const CustomPaint(painter: _BucketPainter()),
      ),
      Positioned(
        key: const Key('penguin_beak'),
        left: l.beak.dx - l.size * .3,
        top: l.beak.dy - l.size * .3,
        width: l.size * .6,
        height: l.size * .6,
        child: DragTarget<int>(
          onWillAcceptWithDetails: (_) {
            setState(() => _beakHover = true);
            return true;
          },
          onLeave: (_) => setState(() => _beakHover = false),
          onAcceptWithDetails: (_) => _eat(),
          builder: (context, _, _) => const SizedBox.expand(),
        ),
      ),
      for (var i = 0; i < left; i++)
        Positioned(
          left:
              l.bucket.dx -
              fishSize / 2 +
              (i - (left - 1) / 2) * fishSize * .55,
          top: l.bucket.dy - fishSize * .75 - (i.isEven ? 0 : fishSize * .12),
          width: fishSize,
          height: fishSize * .6,
          child: Draggable<int>(
            key: Key('fish_$i'),
            data: i,
            feedback: SizedBox(
              width: fishSize * 1.15,
              height: fishSize * .7,
              child: const CustomPaint(painter: _FishPainter(wiggle: .3)),
            ),
            childWhenDragging: const SizedBox.shrink(),
            child: Transform.rotate(
              angle: -.5 + i * .25,
              child: CustomPaint(painter: _FishPainter(wiggle: i * .2)),
            ),
          ),
        ),
      if (_fed == 0)
        Positioned.fill(
          child: GuideHand.drag(
            from: l.bucket - Offset(0, fishSize * .45),
            to: l.beak,
          ),
        ),
    ];
  }

  List<Widget> _scarves(_Layout l) {
    final s = l.size * .34;
    return [
      for (var i = 0; i < _scarfColors.length; i++)
        Positioned(
          left: l.shelf.dx - s / 2,
          top: l.shelf.dy + (i - 1) * s * 1.1 - s / 2,
          width: s,
          height: s,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 300),
            opacity: _scarf == null || _scarf == i ? 1 : .35,
            child: GestureDetector(
              key: Key('scarf_$i'),
              onTap: () => _wear(i),
              child: CustomPaint(
                painter: _ScarfIconPainter(color: _scarfColors[i]),
              ),
            ),
          ),
        ),
      if (_scarf == null)
        Positioned.fill(
          child: GuideHand.tap(at: Offset(l.shelf.dx, l.shelf.dy - s * 1.1)),
        ),
    ];
  }
}

class _Layout {
  _Layout(this.screen, _Chick chick)
    : size = math.min(screen.width * .3, screen.height * .62) * chick.scale,
      penguin = Offset(screen.width * .42, screen.height * .56);

  final Size screen;
  final double size;
  final Offset penguin;

  Offset get beak => penguin + Offset(size * .17, -size * .22);
  Offset get bucket => Offset(screen.width * .8, screen.height * .74);
  Offset get shelf => Offset(screen.width * .8, screen.height * .55);
}

class _IceBackdrop extends CustomPainter {
  _IceBackdrop(this.clock) : super(repaint: clock);

  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final t = clock.value * 8;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8FD3F5), Color(0xFFCDEEFC), Color(0xFFF2FBFF)],
        ).createShader(Offset.zero & size),
    );
    // Kuzey ışıkları gibi hafif şeritler.
    for (var i = 0; i < 3; i++) {
      final path = Path()..moveTo(0, h * (.12 + i * .05));
      for (var x = 0.0; x <= w; x += w / 12) {
        path.lineTo(
          x,
          h * (.12 + i * .05) + math.sin(x / w * 6 + t * .6 + i) * h * .03,
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = h * .035
          ..strokeCap = StrokeCap.round
          ..color = [
            const Color(0x3389F7C8),
            const Color(0x33B89CFF),
            const Color(0x337FE3FF),
          ][i],
      );
    }
    // Uzak buz dağları.
    final far = Path()..moveTo(0, h * .62);
    const peaks = [.0, .1, .18, .3, .38, .52, .6, .72, .82, .93, 1.0];
    for (var i = 0; i < peaks.length; i++) {
      far.lineTo(w * peaks[i], h * (i.isEven ? .58 : .34 + (i % 3) * .05));
    }
    far
      ..lineTo(w, h * .62)
      ..close();
    canvas.drawPath(
      far,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFB7DDF2)],
        ).createShader(Rect.fromLTWH(0, h * .3, w, h * .32)),
    );
    // İglo.
    final igloo = Offset(w * .14, h * .68);
    final r = h * .16;
    final dome = Rect.fromCircle(center: igloo, radius: r);
    canvas.drawArc(
      dome,
      math.pi,
      math.pi,
      true,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.4, -.6),
          colors: [Color(0xFFFFFFFF), Color(0xFFD5ECF8), Color(0xFFA9CFE6)],
        ).createShader(dome),
    );
    final brick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0x5582B4D0);
    for (var row = 1; row < 4; row++) {
      final y = igloo.dy - r * row / 4;
      final half = math.sqrt(r * r - (r * row / 4) * (r * row / 4));
      canvas.drawLine(
        Offset(igloo.dx - half, y),
        Offset(igloo.dx + half, y),
        brick,
      );
    }
    canvas.drawArc(
      Rect.fromCircle(center: igloo + Offset(r * .2, 0), radius: r * .35),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFF3E6F96),
    );
    // Karlı zemin.
    final ground = Path()..moveTo(0, h * .7);
    for (var x = 0.0; x <= w; x += w / 8) {
      ground.lineTo(x, h * .7 + math.sin(x / w * 5) * h * .02);
    }
    ground
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      ground,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFDDEFFA)],
        ).createShader(Rect.fromLTWH(0, h * .68, w, h * .32)),
    );
    // Buz deliği (penguenin çıktığı yer).
    final hole = Rect.fromCenter(
      center: Offset(w * .62, h * .86),
      width: w * .16,
      height: h * .07,
    );
    canvas.drawOval(hole, Paint()..color = const Color(0xFF2D86C4));
    canvas.drawOval(
      hole.deflate(4),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF5BB8EE), Color(0xFF1F6FA8)],
        ).createShader(hole),
    );
    // Yağan kar.
    final flake = Paint()..color = Colors.white.withValues(alpha: .9);
    for (var i = 0; i < 46; i++) {
      final x = (i * 137.0 + math.sin(t + i) * 22) % w;
      final y = (i * 91.0 + t * 38 * (1 + i % 3 * .3)) % h;
      canvas.drawCircle(Offset(x, y), 2 + (i % 3).toDouble(), flake);
    }
  }

  @override
  bool shouldRepaint(covariant _IceBackdrop old) => false;
}

class _PenguinPainter extends CustomPainter {
  _PenguinPainter({
    required this.layout,
    required this.chick,
    required this.wet,
    required this.t,
    required this.chomp,
    required this.scarf,
    required this.happy,
    required this.towel,
    required this.openBeak,
  });

  final _Layout layout;
  final _Chick chick;
  final double wet;
  final double t;
  final double chomp;
  final Color? scarf;
  final bool happy;
  final Offset? towel;
  final bool openBeak;

  @override
  void paint(Canvas canvas, Size size) {
    final s = layout.size;
    final shiver = wet > .05 ? math.sin(t * 9) * s * .012 * wet : 0.0;
    final hop = happy ? -(math.sin(t * 2).abs()) * s * .06 : 0.0;
    final c = layout.penguin + Offset(shiver, hop);

    // Gölge.
    canvas.drawOval(
      Rect.fromCenter(
        center: layout.penguin + Offset(0, s * .47),
        width: s * .62,
        height: s * .1,
      ),
      Paint()..color = const Color(0x332A5B7E),
    );

    // Ayaklar.
    final foot = Paint()..color = const Color(0xFFFF9F2E);
    for (final dx in [-.13, .13]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: c + Offset(s * dx, s * .44),
          width: s * .2,
          height: s * .08,
        ),
        foot,
      );
    }

    // Kanatlar (çırpar).
    final flap = happy ? math.sin(t * 4) * .5 : math.sin(t) * .12;
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(c.dx + side * s * .3, c.dy - s * .02);
      canvas.rotate(side * (.35 + flap));
      final wing = Rect.fromCenter(
        center: Offset(0, s * .14),
        width: s * .15,
        height: s * .38,
      );
      canvas.drawOval(
        wing,
        Paint()
          ..shader = LinearGradient(
            colors: [_shade(chick.back, -.15), chick.back],
          ).createShader(wing),
      );
      canvas.restore();
    }

    // Gövde.
    final body = Rect.fromCenter(
      center: c + Offset(0, s * .08),
      width: s * .66,
      height: s * .78,
    );
    canvas.drawOval(
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.45),
          radius: .9,
          colors: [
            _shade(chick.back, .25),
            chick.back,
            _shade(chick.back, -.3),
          ],
        ).createShader(body),
    );
    if (chick.fluffy) {
      final fluff = Paint()..color = _shade(chick.back, .12);
      for (var i = 0; i < 14; i++) {
        final a = i / 14 * math.pi * 2;
        canvas.drawCircle(
          body.center +
              Offset(
                math.cos(a) * body.width * .47,
                math.sin(a) * body.height * .47,
              ),
          s * .045,
          fluff,
        );
      }
    }
    // Karın.
    final belly = Rect.fromCenter(
      center: c + Offset(0, s * .16),
      width: s * .44,
      height: s * .56,
    );
    canvas.drawOval(
      belly,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.3, -.4),
          colors: [Colors.white, chick.belly],
        ).createShader(belly),
    );

    // Baş.
    final headC = c + Offset(0, -s * .26);
    final head = Rect.fromCircle(center: headC, radius: s * .24);
    final headColor = chick.fluffy && chick.scale >= 1
        ? const Color(0xFF232A36)
        : chick.back;
    canvas.drawOval(
      head,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.5),
          colors: [_shade(headColor, .3), headColor, _shade(headColor, -.25)],
        ).createShader(head),
    );
    // Yüz maskesi.
    final face = Rect.fromCenter(
      center: headC + Offset(0, s * .03),
      width: s * .34,
      height: s * .3,
    );
    canvas.drawOval(face, Paint()..color = chick.face);

    // Gözler.
    for (final dx in [-.075, .075]) {
      final e = headC + Offset(s * dx, -s * .01);
      if (happy) {
        canvas.drawArc(
          Rect.fromCircle(center: e, radius: s * .035),
          math.pi,
          math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * .015
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF1C2230),
        );
      } else {
        canvas.drawCircle(
          e,
          s * .036,
          Paint()..color = const Color(0xFF1C2230),
        );
        canvas.drawCircle(
          e + Offset(-s * .012, -s * .012),
          s * .012,
          Paint()..color = Colors.white,
        );
      }
    }
    // Yanaklar.
    for (final dx in [-.12, .12]) {
      canvas.drawCircle(
        headC + Offset(s * dx, s * .05),
        s * .03,
        Paint()..color = const Color(0x66FF8FA8),
      );
    }
    // Gaga (balık yerken açılır).
    final open = math.max(chomp, openBeak ? .7 : 0.0) * s * .05;
    final beak = headC + Offset(0, s * .07);
    final upper = Path()
      ..moveTo(beak.dx - s * .05, beak.dy - open * .2)
      ..quadraticBezierTo(
        beak.dx,
        beak.dy - s * .04 - open * .2,
        beak.dx + s * .05,
        beak.dy - open * .2,
      )
      ..lineTo(beak.dx, beak.dy + s * .03 - open * .2)
      ..close();
    final lower = Path()
      ..moveTo(beak.dx - s * .04, beak.dy + open * .6)
      ..lineTo(beak.dx + s * .04, beak.dy + open * .6)
      ..lineTo(beak.dx, beak.dy + s * .04 + open)
      ..close();
    if (open > 0) {
      canvas.drawOval(
        Rect.fromCenter(
          center: beak + Offset(0, open * .3),
          width: s * .07,
          height: open * 1.2 + 1,
        ),
        Paint()..color = const Color(0xFFB2384F),
      );
    }
    canvas.drawPath(lower, Paint()..color = const Color(0xFFE88A1A));
    canvas.drawPath(upper, Paint()..color = const Color(0xFFFFA931));

    // Atkı.
    if (scarf != null) {
      final band = Rect.fromCenter(
        center: c + Offset(0, -s * .07),
        width: s * .56,
        height: s * .1,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(band, Radius.circular(s * .05)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_shade(scarf!, .25), scarf!, _shade(scarf!, -.2)],
          ).createShader(band),
      );
      final tail = Rect.fromLTWH(
        c.dx + s * .1,
        c.dy - s * .05,
        s * .1,
        s * .24,
      );
      canvas.save();
      canvas.translate(tail.left, tail.top);
      canvas.rotate(.15 + math.sin(t * 2) * .08);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, tail.width, tail.height),
          Radius.circular(s * .03),
        ),
        Paint()..color = _shade(scarf!, -.08),
      );
      final stripe = Paint()..color = Colors.white.withValues(alpha: .8);
      for (var i = 1; i <= 2; i++) {
        canvas.drawRect(
          Rect.fromLTWH(0, tail.height * i / 3, tail.width, s * .02),
          stripe,
        );
      }
      canvas.restore();
    }

    // Islaklık: parlak su damlaları ve altta su birikintisi.
    if (wet > .02) {
      final drop = Paint()
        ..color = const Color(0xFF6CC8F5).withValues(alpha: .85 * wet);
      for (var i = 0; i < 8; i++) {
        final x = c.dx + (i - 3.5) * s * .08;
        final fall = ((t * .5 + i * .37) % 1);
        final y = c.dy - s * .2 + fall * s * .65;
        final p = Path()
          ..moveTo(x, y - s * .03)
          ..quadraticBezierTo(x + s * .02, y, x, y + s * .015)
          ..quadraticBezierTo(x - s * .02, y, x, y - s * .03);
        canvas.drawPath(p, drop);
      }
      canvas.drawOval(
        Rect.fromCenter(
          center: layout.penguin + Offset(0, s * .48),
          width: s * .8 * wet + 10,
          height: s * .07,
        ),
        Paint()..color = const Color(0x553AA8E6),
      );
      // Islak parlaklık.
      canvas.drawOval(
        Rect.fromCenter(
          center: c + Offset(-s * .14, -s * .05),
          width: s * .08,
          height: s * .3,
        ),
        Paint()..color = Colors.white.withValues(alpha: .35 * wet),
      );
    }

    // Havlu.
    if (towel != null) {
      canvas.save();
      canvas.translate(towel!.dx, towel!.dy);
      canvas.rotate(math.sin(t * 6) * .15);
      final r = Rect.fromCenter(
        center: Offset.zero,
        width: s * .34,
        height: s * .24,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(s * .05)),
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFFFD1DC), Color(0xFFFF9FB6)],
          ).createShader(r),
      );
      final line = Paint()
        ..color = Colors.white
        ..strokeWidth = s * .015;
      canvas.drawLine(
        r.centerLeft + Offset(0, -s * .05),
        r.centerRight + Offset(0, -s * .05),
        line,
      );
      canvas.drawLine(
        r.centerLeft + Offset(0, s * .05),
        r.centerRight + Offset(0, s * .05),
        line,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

Color _shade(Color c, double amount) => amount >= 0
    ? Color.lerp(c, Colors.white, amount)!
    : Color.lerp(c, Colors.black, -amount)!;

class _FishPainter extends CustomPainter {
  const _FishPainter({required this.wiggle});

  final double wiggle;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final body = Rect.fromLTWH(w * .05, h * .15, w * .7, h * .7);
    final tail = Path()
      ..moveTo(w * .7, h * .5)
      ..lineTo(w * .98, h * (.15 + wiggle * .1))
      ..lineTo(w * .98, h * (.85 - wiggle * .1))
      ..close();
    canvas.drawPath(tail, Paint()..color = const Color(0xFF5E8FB8));
    canvas.drawOval(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7FB2DA), Color(0xFFDDEFFA), Color(0xFFB7CFE0)],
        ).createShader(body),
    );
    canvas.drawCircle(
      Offset(w * .2, h * .42),
      h * .09,
      Paint()..color = const Color(0xFF1C2230),
    );
    canvas.drawCircle(
      Offset(w * .19, h * .4),
      h * .03,
      Paint()..color = Colors.white,
    );
    canvas.drawArc(
      Rect.fromLTWH(w * .3, h * .25, w * .15, h * .5),
      -1,
      2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF5E8FB8),
    );
  }

  @override
  bool shouldRepaint(covariant _FishPainter old) => old.wiggle != wiggle;
}

class _BucketPainter extends CustomPainter {
  const _BucketPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * .08, h * .2)
      ..lineTo(w * .92, h * .2)
      ..lineTo(w * .8, h * .95)
      ..lineTo(w * .2, h * .95)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF2F7FC1), Color(0xFF5BB4F0), Color(0xFF2F7FC1)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawOval(
      Rect.fromLTWH(w * .06, h * .1, w * .88, h * .2),
      Paint()..color = const Color(0xFF1D5B8E),
    );
    canvas.drawArc(
      Rect.fromLTWH(w * .1, -h * .45, w * .8, h * 1.1),
      math.pi * 1.05,
      math.pi * .9,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xFF9AA9B5),
    );
    final band = Paint()..color = Colors.white.withValues(alpha: .6);
    canvas.drawRect(Rect.fromLTWH(w * .15, h * .55, w * .7, h * .06), band);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ScarfIconPainter extends CustomPainter {
  const _ScarfIconPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    canvas.drawCircle(
      c,
      s * .48,
      Paint()..color = Colors.white.withValues(alpha: .85),
    );
    final ring = Rect.fromCenter(
      center: c + Offset(0, -s * .08),
      width: s * .62,
      height: s * .34,
    );
    canvas.drawOval(
      ring,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .13
        ..color = color,
    );
    final tail = RRect.fromRectAndRadius(
      Rect.fromLTWH(c.dx + s * .04, c.dy, s * .14, s * .32),
      Radius.circular(s * .04),
    );
    canvas.drawRRect(tail, Paint()..color = _shade(color, -.1));
    final stripe = Paint()..color = Colors.white;
    canvas.drawRect(
      Rect.fromLTWH(c.dx + s * .04, c.dy + s * .12, s * .14, s * .035),
      stripe,
    );
    canvas.drawRect(
      Rect.fromLTWH(c.dx + s * .04, c.dy + s * .21, s * .14, s * .035),
      stripe,
    );
  }

  @override
  bool shouldRepaint(covariant _ScarfIconPainter old) => old.color != color;
}
