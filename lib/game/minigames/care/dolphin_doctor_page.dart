import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/guide_hand.dart';
import '../common/mini_game_shell.dart';

/// Yunus Doktoru: hasta deniz canlısını sırayla iyileştir — ateş ölçer
/// ağza, şurup kaşığı ağza, yara bandı acıyan yere. Sıradaki alet parlar;
/// diğerleri bekler. İki hasta iyileşince oyun biter.
class DolphinDoctorPage extends StatefulWidget {
  const DolphinDoctorPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<DolphinDoctorPage> createState() => _DolphinDoctorPageState();
}

class _Patient {
  const _Patient(this.sprite, this.sick, this.happy, this.mouth, this.hurt);
  final String sprite;
  final String sick;
  final String happy;
  final Offset mouth; // sprite içinde 0..1
  final Offset hurt;
}

enum DoctorTool { thermometer, medicine, bandage }

class _DolphinDoctorPageState extends State<DolphinDoctorPage>
    with SingleTickerProviderStateMixin {
  static const patients = [
    _Patient(
      'dolphin',
      'dolphin',
      'dolphin_blink',
      Offset(.85, .6),
      Offset(.3, .44),
    ),
    _Patient(
      'turtle',
      'turtle_sad',
      'turtle_blink',
      Offset(.875, .52),
      Offset(.66, .72),
    ),
  ];
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();
  int _patient = 0;
  int _step = 0; // 0 ateş, 1 şurup, 2 bant, 3 iyileşti
  bool _hover = false;
  final _timers = <Timer>[];

  @override
  void initState() {
    super.initState();
    _clock.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _clock.dispose();
    super.dispose();
  }

  void _apply(DoctorTool tool) {
    if (tool.index != _step) return;
    AudioService.instance.play(switch (tool) {
      DoctorTool.thermometer => Sfx.chirp,
      DoctorTool.medicine => Sfx.munch,
      DoctorTool.bandage => Sfx.pop,
    });
    setState(() {
      _step++;
      _hover = false;
    });
    if (_step == 3) {
      AudioService.instance.play(Sfx.sparkle);
      AudioService.instance.play(Sfx.giggle, volume: .8);
      if (_patient < patients.length - 1) {
        _timers.add(
          Timer(const Duration(milliseconds: 1800), () {
            if (!mounted) return;
            AudioService.instance.play(Sfx.swoosh, volume: .6);
            setState(() {
              _patient++;
              _step = 0;
            });
          }),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = _patient == patients.length - 1 && _step == 3;
    final p = patients[_patient];
    return MiniGameShell(
      region: widget.region,
      done: done,
      progress: (_patient * 3 + _step) / (patients.length * 3),
      depth: 3,
      doneMessage: 'Hepsi iyileşti!',
      doneDetail: 'Harika bir doktorsun.',
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final h = c.maxHeight;
          final side = math.min(w * .5, h * .9);
          final box = Rect.fromCenter(
            center: Offset(w * .42, h * .44),
            width: side,
            height: side,
          );
          Offset inBox(Offset f) =>
              Offset(box.left + box.width * f.dx, box.top + box.height * f.dy);
          final target = _step == 2 ? inBox(p.hurt) : inBox(p.mouth);
          final zone = side * .22;
          final toolSize = math.min(h * .2, 110.0);
          Offset toolAt(int i) => Offset(w * .89, h * (.2 + i * .3));
          final t = _clock.value * math.pi * 2;
          final healed = _step == 3;
          return AnimatedBuilder(
            animation: _clock,
            builder: (context, _) => Stack(
              children: [
                // Yatak (yumuşak deniz süngeri)
                Positioned(
                  left: box.left,
                  top: box.bottom - side * .22,
                  width: box.width,
                  height: side * .2,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0xFFFFE6A8),
                      borderRadius: BorderRadius.all(Radius.circular(60)),
                      boxShadow: [
                        BoxShadow(color: Color(0x33000000), blurRadius: 12),
                      ],
                    ),
                  ),
                ),
                Positioned.fromRect(
                  rect: box.shift(Offset(0, math.sin(t) * 6)),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    child: _sprite(p, healed, t),
                  ),
                ),
                // Bant yapıştıysa yerinde kalır
                if (_step >= 3)
                  Positioned(
                    left: inBox(p.hurt).dx - side * .08,
                    top: inBox(p.hurt).dy - side * .05 + math.sin(t) * 6,
                    width: side * .16,
                    height: side * .1,
                    child: const CustomPaint(
                      painter: _ToolPainter(DoctorTool.bandage),
                    ),
                  ),
                if (_step == 2)
                  Positioned(
                    left: inBox(p.hurt).dx - side * .06,
                    top: inBox(p.hurt).dy - side * .06 + math.sin(t) * 6,
                    width: side * .12,
                    height: side * .12,
                    child: const CustomPaint(painter: _OuchPainter()),
                  ),
                if (healed)
                  for (var k = 0; k < 4; k++)
                    Positioned(
                      left: box.left + box.width * (.25 + k * .17),
                      top: box.top + box.height * (.1 - ((t + k) % 2.0) * .05),
                      child: Icon(
                        Icons.favorite_rounded,
                        color: const Color(0xFFFF6B8B).withValues(alpha: .9),
                        size: 30 + k * 4,
                      ),
                    ),
                // Hedef bölgesi
                if (!healed)
                  Positioned(
                    left: target.dx - zone / 2,
                    top: target.dy - zone / 2 + math.sin(t) * 6,
                    width: zone,
                    height: zone,
                    child: DragTarget<DoctorTool>(
                      key: const Key('doctor_target'),
                      onWillAcceptWithDetails: (d) {
                        final ok = d.data.index == _step;
                        if (ok) setState(() => _hover = true);
                        return ok;
                      },
                      onLeave: (_) => setState(() => _hover = false),
                      onAcceptWithDetails: (d) => _apply(d.data),
                      builder: (context, _, _) => DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(
                              alpha: _hover ? 1 : .45 + .35 * math.sin(t * 3),
                            ),
                            width: 5,
                          ),
                        ),
                      ),
                    ),
                  ),
                // Alet tepsisi
                Positioned(
                  left: w * .89 - toolSize * .75,
                  top: h * .04,
                  width: toolSize * 1.5,
                  height: h * .92,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .35),
                      borderRadius: BorderRadius.circular(40),
                    ),
                  ),
                ),
                for (final tool in DoctorTool.values)
                  Positioned(
                    left: toolAt(tool.index).dx - toolSize / 2,
                    top: toolAt(tool.index).dy - toolSize / 2,
                    width: toolSize,
                    height: toolSize,
                    child: _tool(tool, toolSize, t),
                  ),
                if (_patient == 0 && _step == 0)
                  Positioned.fill(
                    child: GuideHand.drag(from: toolAt(0), to: target),
                  ),
                if (_patient == 0 && _step > 0 && _step < 3)
                  Positioned.fill(
                    child: GuideHand.drag(from: toolAt(_step), to: target),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sprite(_Patient p, bool healed, double t) {
    final name = healed && (t % 2.4) < .3
        ? p.happy
        : healed
        ? p.sprite
        : p.sick;
    final image = Image.asset(
      'assets/characters/$name.png',
      key: ValueKey('${p.sprite}_$healed'),
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
    if (healed) return image;
    // Hastayken biraz soluk
    return ColorFiltered(
      key: ValueKey('${p.sprite}_sick'),
      colorFilter: const ColorFilter.matrix([
        .8, .1, .1, 0, 10, //
        .1, .8, .1, 0, 10, //
        .1, .1, .85, 0, 18, //
        0, 0, 0, 1, 0,
      ]),
      child: image,
    );
  }

  Widget _tool(DoctorTool tool, double size, double t) {
    final active = tool.index == _step;
    final art = CustomPaint(
      size: Size.square(size),
      painter: _ToolPainter(tool, glow: active ? .5 + .5 * math.sin(t * 3) : 0),
    );
    return Draggable<DoctorTool>(
      key: Key('tool_${tool.name}'),
      data: tool,
      maxSimultaneousDrags: active ? 1 : 0,
      onDragStarted: () => AudioService.instance.play(Sfx.pickup, volume: .6),
      feedback: SizedBox.square(
        dimension: size * 1.1,
        child: CustomPaint(painter: _ToolPainter(tool)),
      ),
      childWhenDragging: Opacity(opacity: .2, child: art),
      child: Opacity(
        opacity: active || _step > tool.index ? 1 : .55,
        child: art,
      ),
    );
  }
}

class _ToolPainter extends CustomPainter {
  const _ToolPainter(this.tool, {this.glow = 0});

  final DoctorTool tool;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    if (glow > 0) {
      canvas.drawCircle(
        c,
        s * .48,
        Paint()
          ..color = const Color(0xFFFFF4B0).withValues(alpha: .35 + glow * .4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
    }
    switch (tool) {
      case DoctorTool.thermometer:
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(-.7);
        final tube = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(0, -s * .05),
            width: s * .16,
            height: s * .7,
          ),
          Radius.circular(s * .08),
        );
        canvas.drawRRect(tube, Paint()..color = Colors.white);
        canvas.drawRRect(
          tube,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = const Color(0xFF8FB8D0),
        );
        canvas.drawRect(
          Rect.fromLTWH(-s * .03, -s * .15, s * .06, s * .4),
          Paint()..color = const Color(0xFFFF5C6C),
        );
        canvas.drawCircle(
          Offset(0, s * .3),
          s * .12,
          Paint()..color = const Color(0xFFFF5C6C),
        );
        canvas.drawCircle(
          Offset(-s * .04, s * .27),
          s * .035,
          Paint()..color = Colors.white.withValues(alpha: .7),
        );
        canvas.restore();
      case DoctorTool.medicine:
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(-.5);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(-s * .05, 0, s * .1, s * .42),
            Radius.circular(s * .05),
          ),
          Paint()..color = const Color(0xFFFFB86B),
        );
        final bowl = Rect.fromCenter(
          center: Offset(0, -s * .1),
          width: s * .48,
          height: s * .34,
        );
        canvas.drawOval(
          bowl,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-.3, -.4),
              colors: [Color(0xFFFFF1DE), Color(0xFFFFB86B)],
            ).createShader(bowl),
        );
        canvas.drawOval(
          bowl.deflate(s * .06),
          Paint()..color = const Color(0xFFFF6FA8),
        );
        canvas.drawCircle(
          Offset(-s * .07, -s * .14),
          s * .04,
          Paint()..color = Colors.white.withValues(alpha: .8),
        );
        canvas.restore();
      case DoctorTool.bandage:
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(-.35);
        final r = Rect.fromCenter(
          center: Offset.zero,
          width: s * .9,
          height: s * .36,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, Radius.circular(s * .18)),
          Paint()..color = const Color(0xFFF7C99A),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: s * .32,
              height: s * .3,
            ),
            Radius.circular(s * .06),
          ),
          Paint()..color = const Color(0xFFFFEBD6),
        );
        final dot = Paint()..color = const Color(0xFFD9A273);
        for (final x in [-.33, -.24, .24, .33]) {
          for (final y in [-.07, .07]) {
            canvas.drawCircle(Offset(s * x, s * y), s * .018, dot);
          }
        }
        canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ToolPainter old) => old.glow != glow;
}

/// Acıyan yer: kırmızımsı halka ve küçük çizgiler.
class _OuchPainter extends CustomPainter {
  const _OuchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
      c,
      r * .55,
      Paint()
        ..color = const Color(0x88FF4D6D)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    final line = Paint()
      ..color = const Color(0xFFFF4D6D)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 4; k++) {
      final a = k * math.pi / 2 + math.pi / 4;
      canvas.drawLine(
        c + Offset(math.cos(a), math.sin(a)) * r * .7,
        c + Offset(math.cos(a), math.sin(a)) * r * .95,
        line,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
