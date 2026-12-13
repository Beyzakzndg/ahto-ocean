import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/guide_hand.dart';
import '../common/levels.dart';
import '../common/mini_game_shell.dart';

/// Araba Yıkama: çamurlu araç yıkama tünelinden geçer. Su musluğuna
/// dokun, çarkı çevirip dev fırçaları döndür, sonra fanla kurut.
/// Araç her istasyonda bekler; acele yoktur. Üç seviye: küçük araba,
/// okul otobüsü ve itfaiye.
class CarWashPage extends StatefulWidget {
  const CarWashPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<CarWashPage> createState() => _CarWashPageState();
}

enum VehicleKind { car, bus, truck }

class _Vehicle {
  const _Vehicle(this.kind, this.color, this.length);

  final VehicleKind kind;
  final Color color;

  /// Ekran genişliğine oranla boy.
  final double length;
}

const _vehicles = [
  _Vehicle(VehicleKind.car, Color(0xFFFF5C5C), .22),
  _Vehicle(VehicleKind.bus, Color(0xFFFFC233), .3),
  _Vehicle(VehicleKind.truck, Color(0xFFE53935), .3),
];

/// Araçtaki çamur lekeleri (araca göre konum, boyut).
const _mudSpots = [
  (.2, .55, .12),
  (.45, .7, .14),
  (.7, .5, .1),
  (.85, .72, .11),
  (.3, .35, .09),
  (.6, .3, .1),
  (.1, .75, .08),
];

class _CarWashPageState extends State<CarWashPage>
    with
        TickerProviderStateMixin,
        GameClock<CarWashPage>,
        LevelFlow<CarWashPage> {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  int get levelCount => _vehicles.length;

  /// 0 su, 1 fırça, 2 kurutma, 3 çıkış.
  int _station = 0;
  double _fromX = -.3;
  Duration _moveAt = Duration.zero;
  bool _wet = false;
  Duration _rainAt = longAgo;
  double _scrub = 0;
  double _brushAngle = 0;
  double? _lastAngle;
  int _gusts = 0;
  Duration _gustAt = longAgo;

  double get _scrubNeeded => math.pi * 4 * (1 + level * .5);
  double get _mud => (1 - _scrub / _scrubNeeded).clamp(0, 1).toDouble();

  static const _stationX = [.24, .5, .76, 1.35];

  @override
  void setUpLevel(int level) {
    _station = 0;
    _fromX = -.3;
    _moveAt = gameNow;
    _wet = false;
    _scrub = 0;
    _gusts = 0;
    _lastAngle = null;
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  double _carX(Duration now) {
    final age = (now - _moveAt).inMilliseconds / 1100;
    final k = Curves.easeInOut.transform(age.clamp(0, 1).toDouble());
    return _fromX + (_stationX[_station] - _fromX) * k;
  }

  bool _arrived(Duration now) => (now - _moveAt).inMilliseconds >= 1100;

  void _moveOn() {
    setState(() {
      _fromX = _stationX[_station];
      _station++;
      _moveAt = gameNow;
    });
    AudioService.instance.play(Sfx.go, volume: .5);
    if (_station == 3) {
      AudioService.instance.play(Sfx.sparkle);
      Future.delayed(const Duration(milliseconds: 1300), () {
        if (mounted) levelFinished();
      });
    }
  }

  void _water() {
    if (_station != 0 || _wet || !_arrived(gameNow)) return;
    AudioService.instance.play(Sfx.splash);
    setState(() {
      _wet = true;
      _rainAt = gameNow;
    });
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (mounted && _station == 0) _moveOn();
    });
  }

  void _crank(Offset local, double size) {
    if (_station != 1 || !_arrived(gameNow) || _mud <= 0) return;
    final c = Offset(size / 2, size / 2);
    final a = math.atan2(local.dy - c.dy, local.dx - c.dx);
    final last = _lastAngle;
    _lastAngle = a;
    if (last == null) return;
    var d = a - last;
    if (d > math.pi) d -= math.pi * 2;
    if (d < -math.pi) d += math.pi * 2;
    AudioService.instance.play(Sfx.brush, volume: .4, gapMs: 160);
    setState(() {
      _scrub += d.abs();
      _brushAngle += d * 3;
    });
    if (_mud <= 0) {
      AudioService.instance.play(Sfx.foam);
      _lastAngle = null;
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted && _station == 1) _moveOn();
      });
    }
  }

  void _dry() {
    if (_station != 2 || !_arrived(gameNow) || _gusts >= 3) return;
    AudioService.instance.play(Sfx.swoosh);
    setState(() {
      _gusts++;
      _gustAt = gameNow;
    });
    if (_gusts >= 3) {
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted && _station == 2) _moveOn();
      });
    }
  }

  double get _levelProgress => switch (_station) {
    0 => _wet ? .2 : 0.0,
    1 => .25 + (1 - _mud) * .4,
    2 => .65 + _gusts / 3 * .3,
    _ => 1.0,
  };

  @override
  Widget build(BuildContext context) {
    return MiniGameShell(
      region: widget.region,
      done: allDone,
      progress: allDone ? 1 : (level + _levelProgress) / levelCount,
      doneMessage: 'Pırıl pırıl araçlar!',
      doneDetail: 'Araba, otobüs ve itfaiye tertemiz oldu.',
      background: const CustomPaint(painter: _TunnelBackdrop()),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final h = c.maxHeight;
          final ctrl = math.min(h * .24, 130.0);
          final buttons = [
            Offset(w * .24, h * .86),
            Offset(w * .5, h * .86),
            Offset(w * .76, h * .86),
          ];
          return AnimatedBuilder(
            animation: _clock,
            builder: (context, _) {
              final now = gameNow;
              final t = _clock.value * math.pi * 2 * 6;
              final arrived = _arrived(now);
              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _WashPainter(
                        vehicle: _vehicles[level],
                        carX: _carX(now),
                        moving: !arrived,
                        mud: _mud,
                        wet: _wet && _station < 3,
                        rain: (now - _rainAt).inMilliseconds / 1400,
                        brushAngle: _brushAngle,
                        gust: (now - _gustAt).inMilliseconds / 600,
                        dryness: _station >= 3 ? 1.0 : _gusts / 3,
                        shiny: _station >= 3,
                        t: t,
                      ),
                    ),
                  ),
                  // Su musluğu.
                  _control(
                    buttons[0],
                    ctrl,
                    const Key('sprinkler'),
                    _station == 0 && arrived && !_wet,
                    _water,
                    const _TapPainter(),
                  ),
                  // Fırça çarkı.
                  Positioned(
                    left: buttons[1].dx - ctrl / 2,
                    top: buttons[1].dy - ctrl / 2,
                    width: ctrl,
                    height: ctrl,
                    child: GestureDetector(
                      key: const Key('crank'),
                      onPanStart: (d) {
                        _lastAngle = null;
                        _crank(d.localPosition, ctrl);
                      },
                      onPanUpdate: (d) => _crank(d.localPosition, ctrl),
                      child: AnimatedScale(
                        duration: const Duration(milliseconds: 250),
                        scale: _station == 1 && arrived ? 1.1 : .85,
                        child: CustomPaint(
                          painter: _CrankPainter(
                            angle: _brushAngle / 3,
                            active: _station == 1 && arrived,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Kurutma fanı.
                  _control(
                    buttons[2],
                    ctrl,
                    const Key('dryer'),
                    _station == 2 && arrived,
                    _dry,
                    _FanPainter(spin: t * (_station == 2 ? 3 : .3)),
                  ),
                  if (level == 0 && arrived && _station == 0 && !_wet)
                    Positioned.fill(child: GuideHand.tap(at: buttons[0])),
                  if (level == 0 && arrived && _station == 1 && _scrub == 0)
                    Positioned.fill(
                      child: GuideHand.rub(at: buttons[1], width: ctrl * .6),
                    ),
                  if (level == 0 && arrived && _station == 2 && _gusts == 0)
                    Positioned.fill(child: GuideHand.tap(at: buttons[2])),
                  levelBadge(),
                  levelOverlay(),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _control(
    Offset at,
    double size,
    Key key,
    bool active,
    VoidCallback onTap,
    CustomPainter painter,
  ) {
    return Positioned(
      left: at.dx - size / 2,
      top: at.dy - size / 2,
      width: size,
      height: size,
      child: GestureDetector(
        key: key,
        onTap: onTap,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 250),
          scale: active ? 1.1 : .85,
          child: Opacity(
            opacity: active ? 1 : .6,
            child: CustomPaint(painter: painter),
          ),
        ),
      ),
    );
  }
}

class _TunnelBackdrop extends CustomPainter {
  const _TunnelBackdrop();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7BD3F7), Color(0xFFCFF1FF)],
        ).createShader(Offset.zero & size),
    );
    // Uzakta deniz kasabası evleri.
    const houses = [
      Color(0xFFFFB3C7),
      Color(0xFFFFE08A),
      Color(0xFFB9E6A5),
      Color(0xFFB3D4FF),
    ];
    for (var i = 0; i < 8; i++) {
      final x = w * (i * .14 - .02);
      final hh = h * (.16 + (i % 3) * .04);
      final r = Rect.fromLTWH(x, h * .42 - hh, w * .1, hh);
      canvas.drawRect(r, Paint()..color = houses[i % houses.length]);
      final roof = Path()
        ..moveTo(r.left - 6, r.top)
        ..lineTo(r.center.dx, r.top - h * .06)
        ..lineTo(r.right + 6, r.top)
        ..close();
      canvas.drawPath(roof, Paint()..color = const Color(0xFFD9645A));
      canvas.drawRect(
        Rect.fromLTWH(
          r.left + r.width * .3,
          r.top + hh * .3,
          r.width * .4,
          hh * .3,
        ),
        Paint()..color = const Color(0xFF8FD3F7),
      );
    }
    // Yıkama tüneli: üç renkli kemer.
    const arches = [Color(0xFF4FB6FF), Color(0xFFB59CF0), Color(0xFFFF9F43)];
    for (var i = 0; i < 3; i++) {
      final cx = w * (.24 + i * .26);
      final r = Rect.fromCenter(
        center: Offset(cx, h * .5),
        width: w * .24,
        height: h * .7,
      );
      canvas.drawArc(
        r,
        math.pi,
        math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = h * .05
          ..color = arches[i],
      );
      for (final side in [-1.0, 1.0]) {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(cx + side * w * .12, h * .62),
            width: h * .05,
            height: h * .25,
          ),
          Paint()..color = arches[i],
        );
      }
    }
    // Yol.
    final road = Rect.fromLTWH(0, h * .72, w, h * .08);
    canvas.drawRect(road, Paint()..color = const Color(0xFF7A8796));
    final dash = Paint()
      ..color = Colors.white
      ..strokeWidth = 4;
    for (var x = 0.0; x < w; x += 60) {
      canvas.drawLine(Offset(x, h * .76), Offset(x + 30, h * .76), dash);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, h * .8, w, h * .2),
      Paint()..color = const Color(0xFFE8F4FA),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WashPainter extends CustomPainter {
  _WashPainter({
    required this.vehicle,
    required this.carX,
    required this.moving,
    required this.mud,
    required this.wet,
    required this.rain,
    required this.brushAngle,
    required this.gust,
    required this.dryness,
    required this.shiny,
    required this.t,
  });

  final _Vehicle vehicle;
  final double carX;
  final bool moving;
  final double mud;
  final bool wet;
  final double rain;
  final double brushAngle;
  final double gust;
  final double dryness;
  final bool shiny;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final roadY = h * .73;
    final len = w * vehicle.length;
    final bodyH = vehicle.kind == VehicleKind.car ? len * .42 : len * .5;
    final box = Rect.fromLTWH(
      w * carX - len / 2,
      roadY - bodyH - len * .06,
      len,
      bodyH,
    );

    // İstasyon 0: duş borusu ve su.
    final pipeY = h * .2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * .14, pipeY, w * .2, h * .03),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF9AA9B5),
    );
    if (rain >= 0 && rain < 1) {
      final drop = Paint()
        ..color = const Color(0xFF4FB6FF)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 18; i++) {
        final x = w * .15 + i * w * .011;
        final y = pipeY + ((rain * 4 + i * .17) % 1) * (roadY - pipeY);
        canvas.drawLine(Offset(x, y), Offset(x, y + 14), drop);
      }
    }

    // İstasyon 1: iki dönen fırça (arkadaki).
    _brush(canvas, Offset(w * .5 - len * .62, h * .5), h * .42, w * .035);

    // Araç.
    _vehicle(canvas, box);

    // Öndeki fırça.
    _brush(canvas, Offset(w * .5 + len * .62, h * .5), h * .42, w * .035);

    // İstasyon 2: fan rüzgarı.
    if (gust >= 0 && gust < 1) {
      final wind = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 1 - gust);
      for (var i = 0; i < 5; i++) {
        final y = h * (.35 + i * .07);
        final x0 = w * .9 - gust * w * .2;
        final p = Path()..moveTo(x0, y);
        p.quadraticBezierTo(x0 - w * .05, y - 12, x0 - w * .1, y);
        canvas.drawPath(p, wind);
      }
    }

    // Parıltı.
    if (shiny) {
      for (var i = 0; i < 5; i++) {
        final a = t * 2 + i * 1.3;
        final p = Offset(
          box.left + box.width * ((i * .23 + .1) % 1),
          box.top + box.height * (.2 + (i % 3) * .25),
        );
        final s = 8 + math.sin(a).abs() * 10;
        final star = Paint()..color = Colors.white;
        canvas.drawPath(
          Path()
            ..moveTo(p.dx, p.dy - s)
            ..lineTo(p.dx + s * .25, p.dy - s * .25)
            ..lineTo(p.dx + s, p.dy)
            ..lineTo(p.dx + s * .25, p.dy + s * .25)
            ..lineTo(p.dx, p.dy + s)
            ..lineTo(p.dx - s * .25, p.dy + s * .25)
            ..lineTo(p.dx - s, p.dy)
            ..lineTo(p.dx - s * .25, p.dy - s * .25)
            ..close(),
          star,
        );
      }
    }
  }

  void _brush(Canvas canvas, Offset c, double height, double radius) {
    final r = Rect.fromCenter(center: c, width: radius * 2, height: height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(radius)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF1E88E5), Color(0xFF90CAF9), Color(0xFF1E88E5)],
        ).createShader(r),
    );
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(r, Radius.circular(radius)));
    final bristle = Paint()
      ..color = const Color(0xFFFFEB3B)
      ..strokeWidth = radius * .35;
    for (var i = -2; i < 14; i++) {
      final y = r.top + ((i * height / 10 + brushAngle * 12) % (height * 1.2));
      canvas.drawLine(Offset(r.left, y), Offset(r.right, y - radius), bristle);
    }
    canvas.restore();
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(c.dx, r.top - 6),
        width: radius * .6,
        height: 16,
      ),
      Paint()..color = const Color(0xFF9AA9B5),
    );
  }

  void _vehicle(Canvas canvas, Rect box) {
    final color = vehicle.color;
    final wheelR = box.height * .2;
    final bounce = moving ? math.sin(t * 10).abs() * 3 : 0.0;
    final b = box.translate(0, -bounce);

    // Gövde.
    final body = Path();
    switch (vehicle.kind) {
      case VehicleKind.car:
        body
          ..moveTo(b.left, b.bottom)
          ..lineTo(b.left, b.top + b.height * .45)
          ..quadraticBezierTo(
            b.left + b.width * .1,
            b.top + b.height * .4,
            b.left + b.width * .22,
            b.top + b.height * .38,
          )
          ..quadraticBezierTo(
            b.left + b.width * .3,
            b.top,
            b.left + b.width * .55,
            b.top,
          )
          ..quadraticBezierTo(
            b.left + b.width * .75,
            b.top,
            b.left + b.width * .8,
            b.top + b.height * .38,
          )
          ..quadraticBezierTo(
            b.right,
            b.top + b.height * .42,
            b.right,
            b.top + b.height * .6,
          )
          ..lineTo(b.right, b.bottom)
          ..close();
      case VehicleKind.bus:
        body.addRRect(
          RRect.fromRectAndRadius(b, Radius.circular(b.height * .18)),
        );
      case VehicleKind.truck:
        body
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                b.left + b.width * .68,
                b.top + b.height * .1,
                b.width * .32,
                b.height * .9,
              ),
              Radius.circular(b.height * .15),
            ),
          )
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                b.left,
                b.top + b.height * .35,
                b.width * .7,
                b.height * .65,
              ),
              Radius.circular(b.height * .08),
            ),
          );
    }
    canvas.drawPath(
      body.shift(const Offset(0, 6)),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(color, Colors.white, .35)!,
            color,
            Color.lerp(color, Colors.black, .25)!,
          ],
        ).createShader(b),
    );

    // Pencereler.
    final glass = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFBFEAFF), Color(0xFF6CC4EE)],
      ).createShader(b);
    switch (vehicle.kind) {
      case VehicleKind.car:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              b.left + b.width * .3,
              b.top + b.height * .1,
              b.width * .44,
              b.height * .28,
            ),
            Radius.circular(b.height * .08),
          ),
          glass,
        );
      case VehicleKind.bus:
        for (var i = 0; i < 4; i++) {
          final win = Rect.fromLTWH(
            b.left + b.width * (.06 + i * .2),
            b.top + b.height * .12,
            b.width * .15,
            b.height * .3,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(win, const Radius.circular(6)),
            glass,
          );
          // Penceredeki küçük balık yolcu.
          canvas.drawOval(
            Rect.fromCenter(
              center: win.center + Offset(0, win.height * .15),
              width: win.width * .5,
              height: win.height * .35,
            ),
            Paint()
              ..color = [
                const Color(0xFFFF8A65),
                const Color(0xFFB39DDB),
                const Color(0xFF81C784),
                const Color(0xFFFFD54F),
              ][i],
          );
          canvas.drawCircle(
            win.center + Offset(-win.width * .1, win.height * .1),
            2.5,
            Paint()..color = Colors.black87,
          );
        }
        canvas.drawRect(
          Rect.fromLTWH(
            b.left,
            b.top + b.height * .55,
            b.width,
            b.height * .08,
          ),
          Paint()..color = const Color(0xFF333333),
        );
      case VehicleKind.truck:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              b.left + b.width * .74,
              b.top + b.height * .2,
              b.width * .2,
              b.height * .3,
            ),
            const Radius.circular(6),
          ),
          glass,
        );
        // Merdiven.
        final ladder = Paint()
          ..color = const Color(0xFFDDDDDD)
          ..strokeWidth = 4;
        final y0 = b.top + b.height * .25;
        canvas.drawLine(
          Offset(b.left + b.width * .05, y0),
          Offset(b.left + b.width * .62, y0),
          ladder,
        );
        canvas.drawLine(
          Offset(b.left + b.width * .05, y0 + 12),
          Offset(b.left + b.width * .62, y0 + 12),
          ladder,
        );
        for (var i = 0; i < 8; i++) {
          final x = b.left + b.width * (.07 + i * .075);
          canvas.drawLine(Offset(x, y0), Offset(x, y0 + 12), ladder);
        }
        // Siren.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              b.left + b.width * .8,
              b.top,
              b.width * .1,
              b.height * .12,
            ),
            const Radius.circular(4),
          ),
          Paint()
            ..color = math.sin(t * 4) > 0
                ? const Color(0xFF42A5F5)
                : const Color(0xFFEF5350),
        );
    }

    // Sevimli yüz: farlar göz, ızgara gülümseme.
    final eye = Offset(b.right - b.width * .06, b.top + b.height * .62);
    canvas.drawCircle(eye, b.height * .09, Paint()..color = Colors.white);
    canvas.drawCircle(
      eye + const Offset(2, 0),
      b.height * .045,
      Paint()..color = const Color(0xFF263238),
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(b.right - b.width * .08, b.top + b.height * .78),
        width: b.height * .25,
        height: b.height * .14,
      ),
      .2,
      math.pi - .4,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF263238),
    );

    // Çamur lekeleri.
    if (mud > 0.01) {
      for (final (fx, fy, fs) in _mudSpots) {
        final p = Offset(b.left + b.width * fx, b.top + b.height * fy);
        final r = b.width * fs * .5;
        final mudPaint = Paint()
          ..color = const Color(0xFF7B5536).withValues(alpha: .85 * mud);
        canvas.drawCircle(p, r, mudPaint);
        canvas.drawCircle(p + Offset(r * .7, r * .3), r * .5, mudPaint);
        canvas.drawCircle(p + Offset(-r * .6, r * .4), r * .4, mudPaint);
        if (wet) {
          // Köpük.
          final foam = Paint()
            ..color = Colors.white.withValues(alpha: .8 * (1 - mud) + .1);
          canvas.drawCircle(p + Offset(0, -r * .4), r * .45, foam);
        }
      }
    }

    // Su damlaları (kurudukça azalır).
    if (wet && dryness < 1) {
      final drop = Paint()..color = const Color(0xCC4FB6FF);
      for (var i = 0; i < 10; i++) {
        final p = Offset(
          b.left + b.width * ((i * .37 + .05) % 1),
          b.top + b.height * ((i * .29 + .15) % .9),
        );
        canvas.drawOval(
          Rect.fromCenter(center: p, width: 6, height: 9),
          drop
            ..color = const Color(
              0xFF4FB6FF,
            ).withValues(alpha: .8 * (1 - dryness)),
        );
      }
    }

    // Tekerlekler.
    for (final fx in [.2, .8]) {
      final c = Offset(b.left + b.width * fx, b.bottom + bounce);
      canvas.drawCircle(c, wheelR, Paint()..color = const Color(0xFF263238));
      canvas.drawCircle(
        c,
        wheelR * .5,
        Paint()..color = const Color(0xFFB0BEC5),
      );
      final spoke = Paint()
        ..color = const Color(0xFF607D8B)
        ..strokeWidth = 3;
      final a = moving ? t * 6 : 0.0;
      for (var i = 0; i < 3; i++) {
        final aa = a + i * math.pi / 3;
        canvas.drawLine(
          c + Offset(math.cos(aa), math.sin(aa)) * wheelR * .45,
          c - Offset(math.cos(aa), math.sin(aa)) * wheelR * .45,
          spoke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _TapPainter extends CustomPainter {
  const _TapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    canvas.drawCircle(
      c,
      s * .48,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.3, -.4),
          colors: [Color(0xFFB3E5FC), Color(0xFF29B6F6), Color(0xFF0277BD)],
        ).createShader(Rect.fromCircle(center: c, radius: s * .48)),
    );
    // Musluk.
    final tap = Paint()..color = Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: c + Offset(0, -s * .08),
          width: s * .5,
          height: s * .14,
        ),
        Radius.circular(s * .05),
      ),
      tap,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(c.dx + s * .1, c.dy - s * .08, s * .12, s * .22),
        Radius.circular(s * .04),
      ),
      tap,
    );
    canvas.drawCircle(c + Offset(-s * .12, -s * .2), s * .07, tap);
    // Damla.
    final d = c + Offset(s * .16, s * .25);
    canvas.drawPath(
      Path()
        ..moveTo(d.dx, d.dy - s * .08)
        ..quadraticBezierTo(d.dx + s * .06, d.dy, d.dx, d.dy + s * .04)
        ..quadraticBezierTo(d.dx - s * .06, d.dy, d.dx, d.dy - s * .08),
      tap,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CrankPainter extends CustomPainter {
  const _CrankPainter({required this.angle, required this.active});

  final double angle;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    canvas.drawCircle(
      c,
      s * .48,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.3, -.4),
          colors: [Color(0xFFFFF59D), Color(0xFFFFCA28), Color(0xFFF57F17)],
        ).createShader(Rect.fromCircle(center: c, radius: s * .48)),
    );
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    final spoke = Paint()
      ..color = const Color(0xFFE65100)
      ..strokeWidth = s * .06
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2;
      canvas.drawLine(
        Offset.zero,
        Offset(math.cos(a), math.sin(a)) * s * .36,
        spoke,
      );
    }
    canvas.drawCircle(Offset(s * .3, 0), s * .1, Paint()..color = Colors.white);
    canvas.restore();
    canvas.drawCircle(c, s * .08, Paint()..color = const Color(0xFFE65100));
    if (active) {
      canvas.drawCircle(
        c,
        s * .46,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CrankPainter old) =>
      old.angle != angle || old.active != active;
}

class _FanPainter extends CustomPainter {
  const _FanPainter({required this.spin});

  final double spin;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    canvas.drawCircle(
      c,
      s * .48,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.3, -.4),
          colors: [Color(0xFFE1BEE7), Color(0xFFAB47BC), Color(0xFF6A1B9A)],
        ).createShader(Rect.fromCircle(center: c, radius: s * .48)),
    );
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(spin);
    final blade = Paint()..color = Colors.white.withValues(alpha: .9);
    for (var i = 0; i < 3; i++) {
      canvas.rotate(math.pi * 2 / 3);
      canvas.drawOval(
        Rect.fromLTWH(-s * .08, -s * .4, s * .16, s * .34),
        blade,
      );
    }
    canvas.restore();
    canvas.drawCircle(c, s * .07, Paint()..color = const Color(0xFF4A148C));
  }

  @override
  bool shouldRepaint(covariant _FanPainter old) => old.spin != spin;
}
