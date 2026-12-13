import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/guide_hand.dart';
import '../common/levels.dart';
import '../common/mini_game_shell.dart';
import '../common/sprites.dart';

/// Denizaltı Treni: deniz altındaki raylarda giden treni yolculuğuna
/// çıkar. Raydaki boşluğa doğru parçayı (düz ray, köprü, tünel)
/// sürükle; istasyonda bekleyen arkadaşlara dokun, vagonlara binsinler.
class SubTrainPage extends StatefulWidget {
  const SubTrainPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<SubTrainPage> createState() => _SubTrainPageState();
}

enum TrackPiece { straight, bridge, tunnel }

/// Bir yolculuk ekranı: ya raydaki boşluk ya da yolcu istasyonu.
class TrainStop {
  const TrainStop.gap(TrackPiece this.piece) : riders = 0;
  const TrainStop.station(this.riders) : piece = null;

  final TrackPiece? piece;
  final int riders;
}

const subTrainLevels = [
  [
    TrainStop.station(1),
    TrainStop.gap(TrackPiece.straight),
    TrainStop.station(1),
  ],
  [
    TrainStop.gap(TrackPiece.bridge),
    TrainStop.station(2),
    TrainStop.gap(TrackPiece.straight),
  ],
  [
    TrainStop.gap(TrackPiece.tunnel),
    TrainStop.station(2),
    TrainStop.gap(TrackPiece.bridge),
    TrainStop.station(1),
  ],
];

const _riderNames = ['turtle', 'crab', 'dolphin', 'ahto'];

enum _Phase { entering, waiting, leaving }

class _SubTrainPageState extends State<SubTrainPage>
    with
        TickerProviderStateMixin,
        GameClock<SubTrainPage>,
        LevelFlow<SubTrainPage> {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  int get levelCount => subTrainLevels.length;

  int _stop = 0;
  _Phase _phase = _Phase.entering;
  Duration _phaseAt = Duration.zero;
  final List<String> _aboard = [];
  final Set<int> _boarded = {};
  final Map<int, Duration> _boardAt = {};
  bool _fixed = false;
  bool _hoverGap = false;
  bool _ending = false;

  static const _enterMs = 1500;
  static const _leaveMs = 1300;

  List<TrainStop> get _stops => subTrainLevels[level];
  TrainStop get _current => _stops[_stop];

  @override
  void setUpLevel(int level) {
    _stop = 0;
    _aboard.clear();
    _startStop();
  }

  void _startStop() {
    _phase = _Phase.entering;
    _phaseAt = gameNow;
    _boarded.clear();
    _boardAt.clear();
    _fixed = false;
    _ending = false;
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    final ms = (now - _phaseAt).inMilliseconds;
    if (_phase == _Phase.entering && ms >= _enterMs) {
      _phase = _Phase.waiting;
      _phaseAt = now;
      AudioService.instance.play(Sfx.chirp, volume: .6);
    } else if (_phase == _Phase.leaving && ms >= _leaveMs) {
      if (_stop + 1 >= _stops.length) {
        // Tren ekrandan çıktı; seviye bitti (tren dışarıda kalır).
        if (!_ending) {
          _ending = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) levelFinished();
          });
        }
      } else {
        _stop++;
        _startStop();
      }
    }
  }

  void _leave() {
    AudioService.instance.play(Sfx.go);
    setState(() {
      _phase = _Phase.leaving;
      _phaseAt = gameNow;
    });
  }

  void _board(int i) {
    if (_phase != _Phase.waiting || _boarded.contains(i)) return;
    AudioService.instance.play(Sfx.boing);
    AudioService.instance.play(Sfx.giggle, volume: .6);
    final name = _riderNames[(level + _stop + i) % _riderNames.length];
    setState(() {
      _boarded.add(i);
      _boardAt[i] = gameNow;
      _aboard.add(name);
    });
    if (_boarded.length >= _current.riders) {
      Future.delayed(const Duration(milliseconds: 700), () {
        if (mounted && _phase == _Phase.waiting) _leave();
      });
    }
  }

  void _place(TrackPiece p) {
    if (_phase != _Phase.waiting || _fixed) return;
    AudioService.instance.play(Sfx.drop);
    AudioService.instance.play(Sfx.sparkle, volume: .7);
    setState(() {
      _fixed = true;
      _hoverGap = false;
    });
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted && _phase == _Phase.waiting) _leave();
    });
  }

  double _trainFront(double w, Duration now) {
    final ms = (now - _phaseAt).inMilliseconds;
    final stopX = _current.piece != null ? w * .42 : w * .72;
    switch (_phase) {
      case _Phase.entering:
        final k = Curves.easeOut.transform(
          (ms / _enterMs).clamp(0, 1).toDouble(),
        );
        return -w * .05 + (stopX + w * .05) * k;
      case _Phase.waiting:
        return stopX;
      case _Phase.leaving:
        final k = Curves.easeIn.transform(
          (ms / _leaveMs).clamp(0, 1).toDouble(),
        );
        return stopX + (w * 1.75 - stopX) * k;
    }
  }

  double get _levelProgress {
    final part = switch (_phase) {
      _Phase.entering => 0.0,
      _Phase.waiting => .5,
      _Phase.leaving => 1.0,
    };
    return (_stop + part) / _stops.length;
  }

  @override
  Widget build(BuildContext context) {
    return MiniGameShell(
      region: widget.region,
      done: allDone,
      progress: allDone ? 1 : (level + _levelProgress) / levelCount,
      doneMessage: 'Tren yolculuğu bitti!',
      doneDetail: 'Bütün arkadaşlar güvenle vardı.',
      background: CustomPaint(painter: _SeaFloorBackdrop(_clock)),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final h = c.maxHeight;
          final railY = h * .66;
          final gapX = w * .6;
          final gapW = w * .16;
          final pieceS = math.min(w * .14, h * .22);
          final riderS = math.min(h * .2, w * .1);
          return AnimatedBuilder(
            animation: _clock,
            builder: (context, _) {
              final now = gameNow;
              _tick(now);
              final t = _clock.value * math.pi * 2 * 6;
              final stop = _current;
              final front = _trainFront(w, now);
              final waiting = _phase == _Phase.waiting && !between && !allDone;
              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _TrackPainter(
                        railY: railY,
                        gap: stop.piece == null
                            ? null
                            : Rect.fromLTWH(
                                gapX - gapW / 2,
                                railY - gapW * .5,
                                gapW,
                                gapW * .7,
                              ),
                        gapPiece: stop.piece,
                        fixed: _fixed,
                        glow: _hoverGap,
                        station: stop.piece == null,
                        t: t,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _TrainPainter(
                        front: front,
                        railY: railY,
                        unit: math.min(w * .13, h * .2),
                        moving: _phase != _Phase.waiting,
                        aboard: _aboard.length,
                        t: t,
                      ),
                    ),
                  ),
                  // Vagonlardaki yolcular (sprite).
                  for (var i = 0; i < _aboard.length && i < 4; i++)
                    Positioned(
                      left:
                          front -
                          math.min(w * .13, h * .2) * (1.55 + i * 1.05) -
                          riderS * .35,
                      top:
                          railY - math.min(w * .13, h * .2) * .95 - riderS * .3,
                      width: riderS * .7,
                      height: riderS * .7,
                      child: _rider(_aboard[i]),
                    ),
                  // İstasyondaki bekleyenler.
                  if (stop.piece == null)
                    for (var i = 0; i < stop.riders; i++)
                      if (!_boarded.contains(i))
                        Positioned(
                          left: w * (.3 + i * .12) - riderS / 2,
                          top:
                              railY -
                              riderS * 2.05 -
                              math.sin(t * 2 + i).abs() * 8,
                          width: riderS,
                          height: riderS,
                          child: GestureDetector(
                            key: Key('passenger_$i'),
                            onTap: () => _board(i),
                            child: _rider(
                              _riderNames[(level + _stop + i) %
                                  _riderNames.length],
                            ),
                          ),
                        ),
                  // Boşluk hedefi ve parça tepsisi.
                  if (stop.piece != null && !_fixed) ...[
                    Positioned(
                      key: const Key('gap_target'),
                      left: gapX - gapW * .7,
                      top: railY - gapW * .8,
                      width: gapW * 1.4,
                      height: gapW * 1.2,
                      child: DragTarget<TrackPiece>(
                        onWillAcceptWithDetails: (d) {
                          final ok = d.data == stop.piece;
                          setState(() => _hoverGap = ok);
                          if (!ok) {
                            AudioService.instance.play(Sfx.hmm, volume: .5);
                          }
                          return ok;
                        },
                        onLeave: (_) => setState(() => _hoverGap = false),
                        onAcceptWithDetails: (d) => _place(d.data),
                        builder: (context, _, _) => const SizedBox.expand(),
                      ),
                    ),
                    for (final p in TrackPiece.values)
                      Positioned(
                        left: w * (.25 + p.index * .22) - pieceS / 2,
                        top: h * .82 - pieceS * .4,
                        width: pieceS,
                        height: pieceS * .8,
                        child: Draggable<TrackPiece>(
                          key: Key('piece_${p.name}'),
                          data: p,
                          maxSimultaneousDrags: waiting ? 1 : 0,
                          feedback: SizedBox(
                            width: pieceS * 1.1,
                            height: pieceS * .88,
                            child: CustomPaint(
                              painter: _PiecePainter(piece: p, tray: false),
                            ),
                          ),
                          childWhenDragging: Opacity(
                            opacity: .3,
                            child: CustomPaint(
                              painter: _PiecePainter(piece: p, tray: true),
                            ),
                          ),
                          child: CustomPaint(
                            painter: _PiecePainter(piece: p, tray: true),
                          ),
                        ),
                      ),
                  ],
                  if (level == 0 &&
                      waiting &&
                      stop.piece == null &&
                      _boarded.isEmpty)
                    Positioned.fill(
                      child: GuideHand.tap(
                        at: Offset(w * .3, railY - riderS * 1.55),
                      ),
                    ),
                  if (level == 0 && waiting && stop.piece != null && !_fixed)
                    Positioned.fill(
                      child: GuideHand.drag(
                        from: Offset(
                          w * (.25 + stop.piece!.index * .22),
                          h * .82,
                        ),
                        to: Offset(gapX, railY - gapW * .2),
                      ),
                    ),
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

  Widget _rider(String name) => name == 'crab'
      ? const CrabSprite()
      : CharacterSprite(name, flip: name != 'ahto');
}

class _SeaFloorBackdrop extends CustomPainter {
  _SeaFloorBackdrop(this.clock) : super(repaint: clock);

  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final t = clock.value * math.pi * 2;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3FB5E8), Color(0xFF1C7FC0), Color(0xFF125C99)],
        ).createShader(Offset.zero & size),
    );
    // Işık dalgaları.
    for (var i = 0; i < 5; i++) {
      final x = w * (.1 + i * .2) + math.sin(t + i) * 30;
      canvas.drawPath(
        Path()
          ..moveTo(x - 25, 0)
          ..lineTo(x + 25, 0)
          ..lineTo(x + 110, h * .75)
          ..lineTo(x + 10, h * .75)
          ..close(),
        Paint()..color = Colors.white.withValues(alpha: .07),
      );
    }
    // Uzak kayalar ve mercanlar.
    final rock = Paint()..color = const Color(0xFF0E4B7D);
    for (var i = 0; i < 7; i++) {
      final cx = w * (i * .17);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, h * .6),
          width: w * .22,
          height: h * .25,
        ),
        rock,
      );
    }
    const corals = [
      Color(0xFFFF7B8A),
      Color(0xFFFFB347),
      Color(0xFFB58BE8),
      Color(0xFF6FE3C1),
    ];
    for (var i = 0; i < 9; i++) {
      final base = Offset(w * (.05 + i * .115), h * .6);
      final sway = math.sin(t * 2 + i) * 6;
      final p = Paint()
        ..color = corals[i % corals.length]
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(base, base + Offset(sway, -h * .1), p);
      canvas.drawLine(
        base + Offset(sway * .5, -h * .05),
        base + Offset(-18 + sway, -h * .13),
        p,
      );
      canvas.drawLine(
        base + Offset(sway * .5, -h * .06),
        base + Offset(18 + sway, -h * .14),
        p,
      );
    }
    // Kum.
    canvas.drawRect(
      Rect.fromLTWH(0, h * .7, w, h * .3),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF2D69B), Color(0xFFE0BC76)],
        ).createShader(Rect.fromLTWH(0, h * .7, w, h * .3)),
    );
    // Baloncuklar.
    final bubble = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white.withValues(alpha: .6);
    for (var i = 0; i < 12; i++) {
      final x = w * (i / 12) + math.sin(t * 3 + i) * 12;
      final y = h * .7 - ((t * 30 + i * 53) % (h * .7));
      canvas.drawCircle(Offset(x, y), 3 + (i % 4) * 2.0, bubble);
    }
  }

  @override
  bool shouldRepaint(covariant _SeaFloorBackdrop old) => false;
}

class _TrackPainter extends CustomPainter {
  _TrackPainter({
    required this.railY,
    required this.gap,
    required this.gapPiece,
    required this.fixed,
    required this.glow,
    required this.station,
    required this.t,
  });

  final double railY;
  final Rect? gap;
  final TrackPiece? gapPiece;
  final bool fixed;
  final bool glow;
  final bool station;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    // İstasyon peronu.
    if (station) {
      final platform = Rect.fromLTWH(
        w * .2,
        railY - railY * .12,
        w * .45,
        railY * .1,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(platform, const Radius.circular(10)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFE08A), Color(0xFFE0A35B)],
          ).createShader(platform),
      );
      // Deniz kabuğu çatılı durak.
      final roof = Path()
        ..moveTo(w * .18, railY * .62)
        ..quadraticBezierTo(w * .425, railY * .42, w * .67, railY * .62)
        ..close();
      canvas.drawPath(roof, Paint()..color = const Color(0xFFFF8FA8));
      for (var i = 0; i < 6; i++) {
        canvas.drawLine(
          Offset(w * .425, railY * .5),
          Offset(w * (.2 + i * .093), railY * .62),
          Paint()
            ..color = const Color(0xFFFFC2D1)
            ..strokeWidth = 3,
        );
      }
      final pole = Paint()..color = const Color(0xFFB0BEC5);
      canvas.drawRect(Rect.fromLTWH(w * .2, railY * .62, 8, railY * .27), pole);
      canvas.drawRect(
        Rect.fromLTWH(w * .64, railY * .62, 8, railY * .27),
        pole,
      );
    }

    // Raylar ve traversler.
    final sleeper = Paint()..color = const Color(0xFF8D6E63);
    final rail = Paint()
      ..color = const Color(0xFFB0BEC5)
      ..strokeWidth = 6;
    final g = gap;
    bool inGap(double x) => g != null && !fixed && x > g.left && x < g.right;
    for (var x = 0.0; x < w; x += 34) {
      if (inGap(x) || inGap(x + 22)) continue;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, railY - 4, 22, 14),
          const Radius.circular(3),
        ),
        sleeper,
      );
    }
    if (g == null || fixed) {
      canvas.drawLine(Offset(0, railY), Offset(w, railY), rail);
    } else {
      canvas.drawLine(Offset(0, railY), Offset(g.left, railY), rail);
      canvas.drawLine(Offset(g.right, railY), Offset(w, railY), rail);
      // Boşluğun altı: derin hendek.
      canvas.drawRect(
        Rect.fromLTWH(g.left, railY + 4, g.width, g.height),
        Paint()..color = const Color(0xFF0E4B7D),
      );
      // Gereken parçanın kesikli silüeti.
      final outline = _piecePath(
        gapPiece!,
        Rect.fromLTWH(g.left, railY - g.width * .45, g.width, g.width * .6),
      );
      final pulse = .5 + math.sin(t * 3).abs() * .5;
      canvas.drawPath(
        outline,
        Paint()
          ..color = (glow ? const Color(0xFFFFF176) : Colors.white).withValues(
            alpha: .25 * pulse,
          ),
      );
      _dashed(
        canvas,
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = Colors.white.withValues(alpha: .6 + .4 * pulse),
      );
    }
    if (g != null && fixed) {
      final r = Rect.fromLTWH(
        g.left,
        railY - g.width * .45,
        g.width,
        g.width * .6,
      );
      _drawPiece(canvas, gapPiece!, r);
      canvas.drawLine(Offset(g.left, railY), Offset(g.right, railY), rail);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

void _dashed(Canvas canvas, Path path, Paint paint) {
  for (final m in path.computeMetrics()) {
    var d = 0.0;
    while (d < m.length) {
      canvas.drawPath(m.extractPath(d, math.min(d + 12, m.length)), paint);
      d += 22;
    }
  }
}

/// Parçanın dış hattı, [r] içinde (rayın üstü r.bottom - r.height * .25).
Path _piecePath(TrackPiece p, Rect r) {
  switch (p) {
    case TrackPiece.straight:
      return Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            r.left,
            r.bottom - r.height * .3,
            r.width,
            r.height * .3,
          ),
          const Radius.circular(6),
        ),
      );
    case TrackPiece.bridge:
      return Path()
        ..moveTo(r.left, r.top + r.height * .3)
        ..lineTo(r.right, r.top + r.height * .3)
        ..lineTo(r.right, r.bottom)
        ..lineTo(r.right - r.width * .15, r.bottom)
        ..arcToPoint(
          Offset(r.left + r.width * .15, r.bottom),
          radius: Radius.elliptical(r.width * .35, r.height * .5),
          clockwise: false,
        )
        ..lineTo(r.left, r.bottom)
        ..close();
    case TrackPiece.tunnel:
      return Path()
        ..moveTo(r.left, r.bottom)
        ..lineTo(r.left, r.top + r.height * .4)
        ..arcToPoint(
          Offset(r.right, r.top + r.height * .4),
          radius: Radius.elliptical(r.width * .5, r.height * .45),
        )
        ..lineTo(r.right, r.bottom)
        ..lineTo(r.right - r.width * .18, r.bottom)
        ..lineTo(r.right - r.width * .18, r.top + r.height * .5)
        ..arcToPoint(
          Offset(r.left + r.width * .18, r.top + r.height * .5),
          radius: Radius.elliptical(r.width * .32, r.height * .3),
          clockwise: false,
        )
        ..lineTo(r.left + r.width * .18, r.bottom)
        ..close();
  }
}

const _pieceColors = {
  TrackPiece.straight: Color(0xFF90A4AE),
  TrackPiece.bridge: Color(0xFFE57373),
  TrackPiece.tunnel: Color(0xFF64B5F6),
};

void _drawPiece(Canvas canvas, TrackPiece p, Rect r) {
  final color = _pieceColors[p]!;
  final path = _piecePath(p, r);
  canvas.drawPath(
    path.shift(const Offset(0, 4)),
    Paint()..color = const Color(0x33000000),
  );
  canvas.drawPath(
    path,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(color, Colors.white, .35)!,
          color,
          Color.lerp(color, Colors.black, .2)!,
        ],
      ).createShader(r),
  );
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = Color.lerp(color, Colors.black, .35)!,
  );
}

class _PiecePainter extends CustomPainter {
  const _PiecePainter({required this.piece, required this.tray});

  final TrackPiece piece;
  final bool tray;

  @override
  void paint(Canvas canvas, Size size) {
    if (tray) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(size.height * .2),
        ),
        Paint()..color = Colors.white.withValues(alpha: .85),
      );
    }
    final r = Rect.fromLTWH(
      size.width * .1,
      size.height * .15,
      size.width * .8,
      size.height * .7,
    );
    _drawPiece(canvas, piece, r);
  }

  @override
  bool shouldRepaint(covariant _PiecePainter old) =>
      old.piece != piece || old.tray != tray;
}

class _TrainPainter extends CustomPainter {
  _TrainPainter({
    required this.front,
    required this.railY,
    required this.unit,
    required this.moving,
    required this.aboard,
    required this.t,
  });

  final double front;
  final double railY;
  final double unit;
  final bool moving;
  final int aboard;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final bob = moving ? math.sin(t * 8) * 2 : math.sin(t) * 1.5;
    // Vagonlar (arkada), sonra lokomotif.
    for (var i = 3; i >= 0; i--) {
      final cx = front - unit * (1.55 + i * 1.05);
      _wagon(canvas, Offset(cx, railY - unit * .55 + bob), i < aboard);
      if (i == 0) {
        canvas.drawLine(
          Offset(cx + unit * .45, railY - unit * .3 + bob),
          Offset(front - unit * 1.05, railY - unit * .3 + bob),
          Paint()
            ..color = const Color(0xFF607D8B)
            ..strokeWidth = 5,
        );
      } else {
        canvas.drawLine(
          Offset(cx + unit * .45, railY - unit * .3 + bob),
          Offset(cx + unit * .6, railY - unit * .3 + bob),
          Paint()
            ..color = const Color(0xFF607D8B)
            ..strokeWidth = 5,
        );
      }
    }
    _engine(canvas, Offset(front - unit * .55, railY - unit * .6 + bob), bob);
  }

  void _wheels(Canvas canvas, double cx, double halfW) {
    for (final dx in [-halfW * .55, halfW * .55]) {
      final c = Offset(cx + dx, railY - unit * .08);
      canvas.drawCircle(
        c,
        unit * .13,
        Paint()..color = const Color(0xFF37474F),
      );
      canvas.drawCircle(
        c,
        unit * .06,
        Paint()..color = const Color(0xFFFFCA28),
      );
      final a = moving ? t * 8 : 0.0;
      canvas.drawLine(
        c + Offset(math.cos(a), math.sin(a)) * unit * .1,
        c - Offset(math.cos(a), math.sin(a)) * unit * .1,
        Paint()
          ..color = const Color(0xFF90A4AE)
          ..strokeWidth = 2,
      );
    }
  }

  void _wagon(Canvas canvas, Offset c, bool full) {
    _wheels(canvas, c.dx, unit * .45);
    final base = Rect.fromCenter(
      center: c + Offset(0, unit * .28),
      width: unit * .9,
      height: unit * .22,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(base, Radius.circular(unit * .06)),
      Paint()..color = const Color(0xFF26A69A),
    );
    // Cam baloncuk.
    final dome = Rect.fromCircle(center: c, radius: unit * .42);
    canvas.drawCircle(
      c,
      unit * .42,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.3, -.4),
          colors: [
            Colors.white.withValues(alpha: .6),
            const Color(0xFF9EE6FF).withValues(alpha: .35),
            const Color(0xFF4FC3F7).withValues(alpha: .5),
          ],
        ).createShader(dome),
    );
    canvas.drawCircle(
      c,
      unit * .42,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white.withValues(alpha: .85),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(-unit * .16, -unit * .2),
        width: unit * .14,
        height: unit * .08,
      ),
      Paint()..color = Colors.white.withValues(alpha: .8),
    );
    if (!full) {
      canvas.drawCircle(
        c,
        unit * .06,
        Paint()..color = Colors.white.withValues(alpha: .4),
      );
    }
  }

  void _engine(Canvas canvas, Offset c, double bob) {
    _wheels(canvas, c.dx, unit * .55);
    // Denizaltı gövdesi.
    final body = Rect.fromCenter(
      center: c,
      width: unit * 1.15,
      height: unit * .72,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(unit * .36)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF176), Color(0xFFFFC107), Color(0xFFFF8F00)],
        ).createShader(body),
    );
    // Kule ve periskop.
    final tower = Rect.fromLTWH(
      c.dx - unit * .2,
      body.top - unit * .22,
      unit * .34,
      unit * .26,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(tower, Radius.circular(unit * .08)),
      Paint()..color = const Color(0xFFFFB300),
    );
    final scope = Paint()
      ..color = const Color(0xFF8D6E63)
      ..strokeWidth = unit * .05
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(c.dx, tower.top),
      Offset(c.dx, tower.top - unit * .2),
      scope,
    );
    canvas.drawLine(
      Offset(c.dx, tower.top - unit * .2),
      Offset(c.dx + unit * .1, tower.top - unit * .2),
      scope,
    );
    // Bacadan çıkan baloncuklar.
    for (var i = 0; i < 4; i++) {
      final k = ((t * (moving ? .9 : .4) + i * .25) % 1);
      canvas.drawCircle(
        Offset(
          c.dx - k * unit * (moving ? .9 : .2),
          tower.top - unit * .25 - k * unit * .9,
        ),
        unit * (.04 + k * .06),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: 1 - k),
      );
    }
    // Lombozlar ve yüz.
    final port = c + Offset(-unit * .22, -unit * .02);
    canvas.drawCircle(
      port,
      unit * .13,
      Paint()..color = const Color(0xFF8D6E63),
    );
    canvas.drawCircle(
      port,
      unit * .1,
      Paint()..color = const Color(0xFF9EE6FF),
    );
    final eye = c + Offset(unit * .3, -unit * .06);
    canvas.drawCircle(eye, unit * .09, Paint()..color = Colors.white);
    canvas.drawCircle(
      eye + Offset(unit * .02, 0),
      unit * .045,
      Paint()..color = const Color(0xFF263238),
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: c + Offset(unit * .32, unit * .12),
        width: unit * .2,
        height: unit * .12,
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
    // Arka pervane.
    canvas.save();
    canvas.translate(body.left - unit * .05, c.dy);
    canvas.rotate(moving ? t * 10 : t);
    final blade = Paint()..color = const Color(0xFF90A4AE);
    for (var i = 0; i < 3; i++) {
      canvas.rotate(math.pi * 2 / 3);
      canvas.drawOval(
        Rect.fromLTWH(-unit * .04, -unit * .18, unit * .08, unit * .18),
        blade,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
