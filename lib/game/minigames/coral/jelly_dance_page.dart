import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/guide_hand.dart';
import '../common/mini_game_shell.dart';

/// Denizanası Dansı: denizanaları sırayla parlayıp dans eder; çocuk aynı
/// sırayla dokunur (dikkat / sıra hafızası). Yanlışta ceza yok: dans
/// yeniden gösterilir.
class JellyDancePage extends StatefulWidget {
  const JellyDancePage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<JellyDancePage> createState() => _JellyDancePageState();
}

class _JellyDancePageState extends State<JellyDancePage>
    with SingleTickerProviderStateMixin {
  static const colors = [
    Color(0xFFFF8FB1),
    Color(0xFF9B8CFF),
    Color(0xFF6FD3FF),
    Color(0xFFFFD166),
  ];
  static const sfx = [Sfx.pop, Sfx.chirp, Sfx.boing, Sfx.sparkle];
  static const rounds = 4; // 2, 3, 4, 5 adımlık danslar

  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat();
  final _rng = math.Random();
  final _sequence = <int>[];
  int _round = 0;
  int _input = 0;
  int? _lit;
  bool _showing = false;
  final _timers = <Timer>[];

  @override
  void initState() {
    super.initState();
    _clock.addListener(() => setState(() {}));
    _sequence.addAll([_rng.nextInt(4), _rng.nextInt(4)]);
    _later(800, _show);
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _clock.dispose();
    super.dispose();
  }

  void _later(int ms, VoidCallback f) => _timers.add(
    Timer(Duration(milliseconds: ms), () {
      if (mounted) f();
    }),
  );

  void _show() {
    setState(() {
      _showing = true;
      _input = 0;
    });
    for (var i = 0; i < _sequence.length; i++) {
      _later(i * 750, () {
        AudioService.instance.play(sfx[_sequence[i]]);
        setState(() => _lit = _sequence[i]);
      });
      _later(i * 750 + 480, () => setState(() => _lit = null));
    }
    _later(_sequence.length * 750, () => setState(() => _showing = false));
  }

  void _tap(int j) {
    if (_showing || _round >= rounds) return;
    AudioService.instance.play(sfx[j]);
    setState(() => _lit = j);
    _later(300, () => setState(() => _lit = null));
    if (_sequence[_input] == j) {
      _input++;
      if (_input == _sequence.length) {
        _round++;
        AudioService.instance.play(Sfx.giggle, volume: .8);
        if (_round < rounds) {
          _sequence.add(_rng.nextInt(4));
          _later(1100, _show);
        } else {
          setState(() {});
        }
      }
    } else {
      // Nazik tekrar: dans baştan gösterilir.
      AudioService.instance.play(Sfx.hmm, volume: .6);
      _later(900, _show);
      _showing = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MiniGameShell(
      region: widget.region,
      done: _round >= rounds,
      progress: _round / rounds,
      depth: 4.5,
      doneMessage: 'Dans bitti!',
      doneDetail: 'Denizanaları seninle dans etmeyi çok sevdi.',
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final h = c.maxHeight;
          final t = _clock.value * 8;
          final size = math.min(w / 5, h * .55);
          Offset center(int i) =>
              Offset(w * (.2 + i * .2), h * (.5 + (i.isEven ? -.06 : .06)));
          final waiting = !_showing && _round < rounds;
          return Stack(
            children: [
              for (var i = 0; i < 4; i++)
                Positioned(
                  left: center(i).dx - size / 2,
                  top: center(i).dy - size / 2 + math.sin(t * 2 + i) * 10,
                  width: size,
                  height: size,
                  child: GestureDetector(
                    key: Key('jelly_$i'),
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) => _tap(i),
                    child: CustomPaint(
                      painter: _JellyPainter(
                        color: colors[i],
                        lit: _lit == i,
                        t: t + i,
                      ),
                    ),
                  ),
                ),
              if (_lit != null)
                Positioned(
                  left: 0,
                  top: 0,
                  child: SizedBox(key: Key('lit_$_lit'), width: 1, height: 1),
                ),
              // Sıra göstergesi: dans adımları kadar boncuk
              Positioned(
                left: 0,
                right: 0,
                bottom: 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _sequence.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < _input
                              ? colors[_sequence[i]]
                              : Colors.white.withValues(alpha: .35),
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                      ),
                  ],
                ),
              ),
              // İzleme sırasında göz, sıra çocukta olduğunda el.
              if (_showing)
                const Positioned(
                  top: 10,
                  right: 20,
                  child: Icon(
                    Icons.visibility_rounded,
                    size: 54,
                    color: Colors.white,
                  ),
                ),
              if (waiting && _round == 0 && _input == 0)
                Positioned.fill(
                  child: GuideHand.tap(at: center(_sequence.first)),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _JellyPainter extends CustomPainter {
  _JellyPainter({required this.color, required this.lit, required this.t});

  final Color color;
  final bool lit;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final squash = lit ? 1.12 : 1 + math.sin(t * 3) * .04;
    canvas.save();
    canvas.translate(w / 2, h * .4);
    canvas.scale(squash, 2 - squash);
    if (lit) {
      canvas.drawCircle(
        Offset.zero,
        w * .5,
        Paint()
          ..color = color.withValues(alpha: .55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30),
      );
    }
    // Dokunaçlar
    for (var i = 0; i < 5; i++) {
      final x = (i - 2) * w * .1;
      final path = Path()..moveTo(x, h * .05);
      for (var k = 1; k <= 6; k++) {
        path.lineTo(
          x + math.sin(t * 4 + k * .9 + i) * w * .035,
          h * .05 + k * h * .075,
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * .035
          ..strokeCap = StrokeCap.round
          ..color = Color.lerp(color, Colors.white, .3)!.withValues(alpha: .85),
      );
    }
    // Şemsiye gövde
    final dome = Rect.fromCenter(
      center: Offset.zero,
      width: w * .7,
      height: h * .56,
    );
    final body = Path()
      ..addArc(dome, math.pi, math.pi)
      ..quadraticBezierTo(w * .2, h * .1, 0, h * .06)
      ..quadraticBezierTo(-w * .2, h * .1, -w * .35, 0)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.6),
          radius: 1.1,
          colors: [
            Colors.white.withValues(alpha: .95),
            Color.lerp(color, Colors.white, lit ? .2 : .05)!,
            Color.lerp(color, Colors.black, .12)!,
          ],
          stops: const [0, .45, 1],
        ).createShader(dome),
    );
    // Yüz
    final eye = Paint()..color = const Color(0xFF2E2245);
    for (final s in [-1.0, 1.0]) {
      final e = Offset(s * w * .09, -h * .04);
      if (lit) {
        canvas.drawArc(
          Rect.fromCenter(center: e, width: w * .08, height: w * .06),
          math.pi,
          math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF2E2245),
        );
      } else {
        canvas.drawCircle(e, w * .03, eye);
        canvas.drawCircle(
          e + Offset(-w * .01, -w * .012),
          w * .01,
          Paint()..color = Colors.white,
        );
      }
      canvas.drawCircle(
        Offset(s * w * .16, h * .02),
        w * .03,
        Paint()..color = const Color(0x66FF6B8B),
      );
    }
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(0, h * .01),
        width: w * .08,
        height: w * .06,
      ),
      .2,
      math.pi - .4,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF2E2245),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-w * .14, -h * .17),
        width: w * .14,
        height: h * .07,
      ),
      Paint()..color = Colors.white.withValues(alpha: .6),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _JellyPainter old) => true;
}
