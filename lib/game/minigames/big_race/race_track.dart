part of 'big_race_page.dart';

/// Dünyaya göre değişen, katmanlı (paralaks) yarış parkuru.
class _TrackPainter extends CustomPainter {
  _TrackPainter({
    required this.world,
    required this.trackLength,
    required this.camera,
    required this.time,
    required this.bandTop,
    required this.bandHeight,
    required this.pickups,
    required this.bumpers,
    required this.currents,
    required this.rings,
    required this.trail,
  });

  final RaceWorld world;
  final double trackLength;
  final double camera;
  final double time;
  final double bandTop;
  final double bandHeight;
  final List<_Pickup> pickups;
  final List<_Bumper> bumpers;
  final List<_Current> currents;
  final List<_Ring> rings;
  final Offset? trail;

  double _y(double lane) => bandTop + lane * bandHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    paintRaceBackdrop(canvas, size, world, camera, time);
    _laneLines(canvas, size);
    _lines(canvas, size);
    for (final c in currents) {
      _current(canvas, c, w);
    }
    // Halkaların arka yarısı
    for (final r in rings) {
      _ring(canvas, r, w, back: true);
    }
    for (final b in bumpers) {
      final x = b.x - camera;
      if (x < -120 || x > w + 120) continue;
      final hit = (time - b.hitAt).clamp(0.0, 1.0);
      final squash = hit < .4 ? 1 + math.sin(hit / .4 * math.pi) * .18 : 1.0;
      _bumper(
        canvas,
        Offset(x, _y(b.y) + math.sin(time * 2 + b.x) * 5),
        bandHeight * .11,
        squash,
      );
    }
    for (final p in pickups) {
      final x = p.x - camera;
      if (x < -80 || x > w + 80) continue;
      final y = _y(p.y);
      if (p.taken) {
        final age = time - p.takenAt;
        if (age > .6) continue;
        _pickup(
          canvas,
          p.kind,
          Offset(x, y - age * 160),
          1 + age,
          1 - age / .6,
        );
        continue;
      }
      _pickup(
        canvas,
        p.kind,
        Offset(x, y + math.sin(time * 3 + p.x) * 6),
        1,
        1,
      );
    }
    for (final r in rings) {
      _ring(canvas, r, w, back: false);
    }
    // Hız kabarcıkları
    final t = trail;
    if (t != null) {
      final p = Paint()
        ..color = Colors.white.withValues(alpha: .7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      for (var i = 0; i < 7; i++) {
        final k = (time * 3 + i / 7) % 1;
        canvas.drawCircle(
          t + Offset(-60 - k * 140, math.sin(i * 2.1 + time * 5) * 22),
          5 + 8 * (1 - k),
          p,
        );
      }
    }
  }

  // ------------------------------------------------------------ parkur ögeleri
  void _current(Canvas canvas, _Current c, double w) {
    final x0 = c.x0 - camera, x1 = c.x1 - camera;
    if (x1 < -50 || x0 > w + 50) return;
    final y = _y(c.y);
    final hh = bandHeight * .12;
    final rect = Rect.fromLTRB(x0, y - hh, x1, y + hh);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(hh)),
      Paint()..color = world.accent.withValues(alpha: .22),
    );
    final chevron = Paint()
      ..color = Colors.white.withValues(alpha: .75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const step = 70.0;
    final off = (time * 160) % step;
    for (var x = x0 + off; x < x1 - 20; x += step) {
      canvas.drawPath(
        Path()
          ..moveTo(x - 12, y - hh * .5)
          ..lineTo(x + 8, y)
          ..lineTo(x - 12, y + hh * .5),
        chevron,
      );
    }
  }

  void _ring(Canvas canvas, _Ring r, double w, {required bool back}) {
    final x = r.x - camera;
    if (x < -100 || x > w + 100) return;
    final y = _y(r.y);
    final rh = bandHeight * .17;
    final rect = Rect.fromCenter(
      center: Offset(x, y),
      width: rh * .7,
      height: rh * 2,
    );
    final glow = r.passed ? (1 - (time - r.passedAt).clamp(0.0, 1.0)) : 0.0;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: world == RaceWorld.rainbow || world == RaceWorld.glow
            ? const [
                Color(0xFFFF6F91),
                Color(0xFFFFC93C),
                Color(0xFF4FCB6E),
                Color(0xFF38C6E8),
                Color(0xFF9B8CFF),
                Color(0xFFFF6F91),
              ]
            : const [Color(0xFFFFE27A), Color(0xFFF29E1F), Color(0xFFFFE27A)],
      ).createShader(rect);
    // Arka yarı önce, ön yarı karakterlerin üstünde değil ama
    // toplanabilirlerin üstünde çizilir: derinlik hissi.
    canvas.drawArc(
      rect,
      back ? -math.pi / 2 : math.pi / 2,
      math.pi,
      false,
      paint,
    );
    if (!back && glow > 0) {
      canvas.drawOval(
        rect.inflate(10 * glow),
        Paint()
          ..color = Colors.white.withValues(alpha: .6 * glow)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6,
      );
    }
  }

  void _bumper(Canvas canvas, Offset c, double r, double squash) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(squash, 2 - squash);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, r * .9),
        width: r * 1.8,
        height: r * .4,
      ),
      Paint()..color = Colors.black.withValues(alpha: .12),
    );
    switch (world) {
      case RaceWorld.coral:
      case RaceWorld.ice:
        // Buz kütlesi (mercanda pembe anemon topu)
        final ice = world == RaceWorld.ice;
        final body = Path();
        for (var k = 0; k < 7; k++) {
          final a = k / 7 * math.pi * 2;
          final rr = r * (ice ? (k.isEven ? 1 : .82) : .95);
          final p = Offset(math.cos(a) * rr, math.sin(a) * rr * .85);
          k == 0 ? body.moveTo(p.dx, p.dy) : body.lineTo(p.dx, p.dy);
        }
        body.close();
        final rect = Rect.fromCircle(center: Offset.zero, radius: r);
        if (ice) {
          canvas.drawPath(
            body,
            Paint()
              ..shader = const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFFFFF),
                  Color(0xFFBFE8FA),
                  Color(0xFF7CC4E8),
                ],
              ).createShader(rect),
          );
          canvas.drawPath(
            body,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = Colors.white,
          );
        } else {
          canvas.drawCircle(
            Offset.zero,
            r * .8,
            Paint()
              ..shader = const RadialGradient(
                center: Alignment(-.3, -.4),
                colors: [
                  Color(0xFFFFD6E2),
                  Color(0xFFFF7A9C),
                  Color(0xFFD9457A),
                ],
              ).createShader(rect),
          );
          final tent = Paint()
            ..color = const Color(0xFFFF9FB8)
            ..strokeWidth = r * .14
            ..strokeCap = StrokeCap.round;
          for (var k = 0; k < 9; k++) {
            final a = -math.pi + k / 8 * math.pi;
            final sway = math.sin(time * 3 + k) * .15;
            canvas.drawLine(
              Offset(math.cos(a) * r * .7, math.sin(a) * r * .6),
              Offset(
                math.cos(a + sway) * r * 1.1,
                math.sin(a + sway) * r * 1.0,
              ),
              tent,
            );
          }
        }
        _face(canvas, r * .6);
      case RaceWorld.wreck:
        // Fıçı
        final rect = Rect.fromCenter(
          center: Offset.zero,
          width: r * 1.6,
          height: r * 1.9,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(r * .5)),
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF8A5A33), Color(0xFFC98A4B), Color(0xFF8A5A33)],
            ).createShader(rect),
        );
        final band = Paint()..color = const Color(0xFF5B5F66);
        for (final y in [-.55, .55]) {
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(0, r * y),
              width: r * 1.62,
              height: r * .16,
            ),
            band,
          );
        }
        _face(canvas, r * .55);
      case RaceWorld.glow:
        // Parlayan denizanası
        canvas.drawCircle(
          Offset.zero,
          r * 1.3,
          Paint()
            ..color = world.accent.withValues(alpha: .25)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
        );
        final dome = Rect.fromCenter(
          center: Offset(0, -r * .1),
          width: r * 1.8,
          height: r * 1.5,
        );
        canvas.drawArc(
          dome,
          math.pi,
          math.pi,
          true,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-.3, -.5),
              colors: [Colors.white, world.accent, const Color(0xFF3A6FD8)],
            ).createShader(dome),
        );
        final tent = Paint()
          ..color = world.accent.withValues(alpha: .8)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round;
        for (var k = -2; k <= 2; k++) {
          canvas.drawLine(
            Offset(k * r * .3, -r * .1),
            Offset(k * r * .3 + math.sin(time * 4 + k) * 6, r * .9),
            tent,
          );
        }
        _face(canvas, r * .5, dy: -r * .35);
      case RaceWorld.rainbow:
        // Pamuk bulut
        final cloud = Paint()..color = Colors.white;
        for (final (dx, dy, rr) in const [
          (-.55, .1, .55),
          (.0, -.2, .7),
          (.55, .1, .55),
          (.0, .25, .6),
        ]) {
          canvas.drawCircle(Offset(dx * r, dy * r), rr * r, cloud);
        }
        canvas.drawCircle(
          Offset(-r * .25, -r * .35),
          r * .25,
          Paint()..color = const Color(0xFFFFE6F6),
        );
        _face(canvas, r * .55, dy: r * .05);
    }
    canvas.restore();
  }

  void _face(Canvas canvas, double s, {double dy = 0}) {
    final ink = Paint()..color = const Color(0xFF3A2A3A);
    canvas.drawCircle(Offset(-s * .35, dy - s * .1), s * .1, ink);
    canvas.drawCircle(Offset(s * .35, dy - s * .1), s * .1, ink);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(0, dy + s * .12),
        width: s * .5,
        height: s * .35,
      ),
      .2,
      math.pi - .4,
      false,
      Paint()
        ..color = const Color(0xFF3A2A3A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .08
        ..strokeCap = StrokeCap.round,
    );
  }

  void _pickup(
    Canvas canvas,
    RacePickup kind,
    Offset c,
    double scale,
    double alpha,
  ) {
    final r = bandHeight * .055 * scale;
    switch (kind) {
      case RacePickup.coin:
        _coin(canvas, c, r, alpha);
      case RacePickup.pearl:
        canvas.drawCircle(
          c,
          r * .95,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-.35, -.45),
              colors: [
                Colors.white.withValues(alpha: alpha),
                const Color(0xFFF2E9FF).withValues(alpha: alpha),
                const Color(0xFFC8B6E8).withValues(alpha: alpha),
              ],
              stops: const [0, .5, 1],
            ).createShader(Rect.fromCircle(center: c, radius: r)),
        );
        canvas.drawCircle(
          c + Offset(-r * .3, -r * .35),
          r * .22,
          Paint()..color = Colors.white.withValues(alpha: .9 * alpha),
        );
      case RacePickup.rainbowStar:
        canvas.drawCircle(
          c,
          r * 1.8,
          Paint()
            ..color = const Color(0xFFFFF4B0).withValues(alpha: .35 * alpha)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
        );
        final path = starPath(c, r * 1.35, r * .62, 5);
        canvas.drawPath(
          path,
          Paint()
            ..shader = SweepGradient(
              center: Alignment.center,
              transform: GradientRotation(time * 2),
              colors: [
                const Color(0xFFFF6F91).withValues(alpha: alpha),
                const Color(0xFFFFC93C).withValues(alpha: alpha),
                const Color(0xFF4FCB6E).withValues(alpha: alpha),
                const Color(0xFF38C6E8).withValues(alpha: alpha),
                const Color(0xFF9B8CFF).withValues(alpha: alpha),
                const Color(0xFFFF6F91).withValues(alpha: alpha),
              ],
            ).createShader(Rect.fromCircle(center: c, radius: r * 1.4)),
        );
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = Colors.white.withValues(alpha: alpha),
        );
      case RacePickup.boost:
        final br = r * 1.5;
        canvas.drawCircle(
          c,
          br,
          Paint()
            ..color = const Color(0xFF7FF3FF).withValues(alpha: .35 * alpha)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
        canvas.drawCircle(
          c,
          br,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-.3, -.4),
              colors: [
                Colors.white.withValues(alpha: .85 * alpha),
                const Color(0xFFB8F6FF).withValues(alpha: .55 * alpha),
                const Color(0xFF38C6E8).withValues(alpha: .7 * alpha),
              ],
              stops: const [0, .55, 1],
            ).createShader(Rect.fromCircle(center: c, radius: br)),
        );
        final arrow = Paint()
          ..color = Colors.white.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = br * .16
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        for (final dx in [-.25, .15]) {
          canvas.drawPath(
            Path()
              ..moveTo(c.dx + br * (dx - .15), c.dy - br * .35)
              ..lineTo(c.dx + br * (dx + .15), c.dy)
              ..lineTo(c.dx + br * (dx - .15), c.dy + br * .35),
            arrow,
          );
        }
    }
  }

  void _coin(Canvas canvas, Offset c, double r, double alpha) {
    // Dönen para: yatay ölçek zamanla değişir.
    final spin = math.cos(time * 4 + c.dx * .01).abs() * .75 + .25;
    final rect = Rect.fromCenter(center: c, width: r * 2 * spin, height: r * 2);
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.3, -.4),
          colors: [
            const Color(0xFFFFF4B0).withValues(alpha: alpha),
            const Color(0xFFFFC93C).withValues(alpha: alpha),
            const Color(0xFFD98A14).withValues(alpha: alpha),
          ],
          stops: const [0, .5, 1],
        ).createShader(rect),
    );
    canvas.drawOval(
      rect.deflate(r * .22),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .12
        ..color = const Color(0xFFF29E1F).withValues(alpha: alpha),
    );
  }

  void _laneLines(Canvas canvas, Size size) {
    final dot = Paint()..color = Colors.white.withValues(alpha: .22);
    for (final lane in [.265, .51, .755]) {
      final y = bandTop + lane * bandHeight;
      const spacing = 48.0;
      final start = (camera / spacing).floor();
      for (var i = start; i < start + size.width / spacing + 2; i++) {
        canvas.drawCircle(Offset(i * spacing - camera, y), 4, dot);
      }
    }
  }

  void _lines(Canvas canvas, Size size) {
    final h = size.height;
    // Başlangıç çizgisi
    final sx = 60 - camera;
    if (sx > -40 && sx < size.width + 40) {
      canvas.drawRect(
        Rect.fromLTWH(sx - 6, bandTop - 30, 12, bandHeight + 60),
        Paint()..color = Colors.white.withValues(alpha: .7),
      );
    }
    // Bitiş kemeri
    final fx = trackLength - camera;
    if (fx < -200 || fx > size.width + 200) return;
    const sq = 22.0;
    for (var row = 0; row * sq < bandHeight + 80; row++) {
      for (var col = 0; col < 2; col++) {
        canvas.drawRect(
          Rect.fromLTWH(fx - sq + col * sq, bandTop - 22 + row * sq, sq, sq),
          Paint()
            ..color = (row + col).isEven
                ? Colors.white
                : const Color(0xFF243447),
        );
      }
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(fx - 90, bandTop - 62, 180, 40),
        const Radius.circular(25),
      ),
      Paint()..color = world.accent,
    );
    const colors = [
      Color(0xFFFF6F91),
      Color(0xFFFFC93C),
      Color(0xFF4FCB6E),
      Color(0xFF7B8CFF),
      Color(0xFF38C6E8),
    ];
    for (var i = 0; i < 5; i++) {
      final bx = fx - 120 + i * 60.0;
      final by = bandTop - 92 + math.sin(time * 2 + i) * 6;
      canvas.drawLine(
        Offset(bx, by + 28),
        Offset(bx, bandTop - 50),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(bx, by), width: 36, height: 44),
        Paint()..color = colors[i],
      );
      canvas.drawCircle(
        Offset(bx - 9, by - 10),
        6,
        Paint()..color = Colors.white.withValues(alpha: .6),
      );
    }
    canvas.drawCircle(
      Offset(fx, bandTop - 42),
      13,
      Paint()..color = const Color(0xFFFFC93C),
    );
    canvas.drawRect(
      Rect.fromLTWH(fx - 3, h * .86 - 6, 6, 6),
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_TrackPainter old) => true;
}

/// Dünyanın arka planı: su, ışık, uzak ve yakın dekor, zemin, parçacıklar.
/// Hem yarışta hem seviye haritasında kullanılır.
void paintRaceBackdrop(
  Canvas canvas,
  Size size,
  RaceWorld world,
  double camera,
  double time,
) {
  final w = size.width, h = size.height;
  canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: world.water,
        stops: const [0, .45, 1],
      ).createShader(Offset.zero & size),
  );
  // Işık huzmeleri (ışıltılı okyanusta yok: derin ve karanlık)
  if (world != RaceWorld.glow) {
    final ray = Paint()
      ..color = Colors.white.withValues(
        alpha: world == RaceWorld.wreck ? .05 : .08,
      );
    for (var i = 0; i < 6; i++) {
      final x = ((i * 260 - camera * .08) % (w + 300)) - 150;
      canvas.drawPath(
        Path()
          ..moveTo(x, 0)
          ..lineTo(x + 70, 0)
          ..lineTo(x + 220, h)
          ..lineTo(x + 120, h)
          ..close(),
        ray,
      );
    }
  }
  switch (world) {
    case RaceWorld.coral:
      _coralFar(canvas, size, camera);
      _kelp(canvas, size, camera, time, const [
        Color(0xFF3FBF7F),
        Color(0xFF2FA56C),
      ]);
    case RaceWorld.ice:
      _iceFar(canvas, size, camera, time);
    case RaceWorld.wreck:
      _wreckFar(canvas, size, camera, time);
      _kelp(canvas, size, camera, time, const [
        Color(0xFF3E7F5A),
        Color(0xFF2E6B4A),
      ]);
    case RaceWorld.glow:
      _glowFar(canvas, size, camera, time);
    case RaceWorld.rainbow:
      _rainbowFar(canvas, size, camera, time);
  }
  _floor(canvas, size, world, camera, time);
  _particles(canvas, size, world, camera, time);
}

double _wrap(double x, double span) => ((x % span) + span) % span;

void _coralFar(Canvas canvas, Size size, double camera) {
  final h = size.height;
  const colors = [Color(0xFF2E8FC7), Color(0xFF3C9DD2)];
  for (var layer = 0; layer < 2; layer++) {
    final par = layer == 0 ? .15 : .3;
    final paint = Paint()..color = colors[layer];
    final base = h * (layer == 0 ? .72 : .8);
    const spacing = 220.0;
    final start = ((camera * par) / spacing).floor() - 1;
    for (var i = start; i < start + size.width / spacing + 3; i++) {
      final x = i * spacing - camera * par;
      final r = 70 + ((i * 37) % 50).abs() + layer * 20.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, base),
          width: r * 2.4,
          height: r * 1.6,
        ),
        paint,
      );
      final branch = Paint()
        ..color = colors[layer]
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round;
      for (var b = -1; b <= 1; b++) {
        canvas.drawLine(
          Offset(x + b * 30, base - r * .5),
          Offset(x + b * 45, base - r * 1.15 - (i % 3).abs() * 12),
          branch,
        );
      }
    }
  }
  // Ön planda renkli mercanlar
  const tones = [Color(0xFFFF7A9C), Color(0xFFFFB347), Color(0xFFB57BFF)];
  const spacing = 300.0;
  final start = ((camera * .7) / spacing).floor() - 1;
  for (var i = start; i < start + size.width / spacing + 3; i++) {
    final x = i * spacing - camera * .7 + 80;
    final c = tones[(i % 3).abs()];
    final p = Paint()
      ..color = c
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    final base = Offset(x, h * .9);
    canvas.drawLine(base, base + const Offset(0, -70), p);
    canvas.drawLine(
      base + const Offset(0, -40),
      base + const Offset(-30, -85),
      p,
    );
    canvas.drawLine(
      base + const Offset(0, -50),
      base + const Offset(28, -95),
      p,
    );
    for (final tip in const [
      Offset(0, -70),
      Offset(-30, -85),
      Offset(28, -95),
    ]) {
      canvas.drawCircle(
        base + tip,
        8,
        Paint()..color = Color.lerp(c, Colors.white, .4)!,
      );
    }
  }
}

void _kelp(
  Canvas canvas,
  Size size,
  double camera,
  double time,
  List<Color> tones,
) {
  final h = size.height;
  const spacing = 170.0;
  const par = .6;
  final start = ((camera * par) / spacing).floor() - 1;
  for (var i = start; i < start + size.width / spacing + 3; i++) {
    final x = i * spacing - camera * par + (i % 2).abs() * 40;
    final height = 140 + ((i * 53) % 90).abs().toDouble();
    final path = Path()..moveTo(x, h * .92);
    for (var k = 1; k <= 6; k++) {
      final y = h * .92 - height * k / 6;
      final sway = math.sin(time * 1.4 + i + k * .6) * 10 * k / 6;
      path.lineTo(x + sway, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = i.isEven ? tones[0] : tones[1]
        ..strokeWidth = 12
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }
}

void _iceFar(Canvas canvas, Size size, double camera, double time) {
  final w = size.width, h = size.height;
  // Üstte buz tabakası ve sarkıtlar
  final shelf = Path()..moveTo(0, 0);
  for (var x = 0.0; x <= w + 30; x += 30) {
    final k = ((x + camera * .5) / 30).floor();
    final drop = 18 + ((k * 31) % 22).abs().toDouble();
    shelf.lineTo(x, drop);
  }
  shelf
    ..lineTo(w, 0)
    ..close();
  canvas.drawPath(shelf, Paint()..color = Colors.white.withValues(alpha: .9));
  const spacing = 140.0;
  final start = ((camera * .5) / spacing).floor() - 1;
  final icicle = Paint()..color = const Color(0xFFDDF3FF);
  for (var i = start; i < start + w / spacing + 3; i++) {
    final x = i * spacing - camera * .5 + 40;
    final len = 40 + ((i * 47) % 60).abs().toDouble();
    canvas.drawPath(
      Path()
        ..moveTo(x - 12, 20)
        ..lineTo(x + 12, 20)
        ..lineTo(x, 20 + len)
        ..close(),
      icicle,
    );
  }
  // Uzakta buz dağları
  for (var layer = 0; layer < 2; layer++) {
    final par = layer == 0 ? .15 : .32;
    final paint = Paint()
      ..color = layer == 0 ? const Color(0xFFB9E2F5) : const Color(0xFFD5EEFA);
    const sp = 360.0;
    final s0 = ((camera * par) / sp).floor() - 1;
    for (var i = s0; i < s0 + w / sp + 3; i++) {
      final x = i * sp - camera * par;
      final peak = h * (layer == 0 ? .5 : .6) - ((i * 41) % 60).abs();
      canvas.drawPath(
        Path()
          ..moveTo(x - 190, h * .9)
          ..lineTo(x - 40, peak + 30)
          ..lineTo(x, peak)
          ..lineTo(x + 50, peak + 40)
          ..lineTo(x + 190, h * .9)
          ..close(),
        paint,
      );
      // Karlı tepe
      canvas.drawPath(
        Path()
          ..moveTo(x - 40, peak + 30)
          ..lineTo(x, peak)
          ..lineTo(x + 50, peak + 40)
          ..lineTo(x + 10, peak + 28)
          ..close(),
        Paint()..color = Colors.white,
      );
    }
  }
  // Ön planda penguen kayaları
  const sp = 520.0;
  final s1 = ((camera * .75) / sp).floor() - 1;
  for (var i = s1; i < s1 + w / sp + 3; i++) {
    final x = i * sp - camera * .75 + 120;
    final base = h * .9;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, base), width: 150, height: 60),
      Paint()..color = const Color(0xFFEAF7FF),
    );
    _penguin(canvas, Offset(x, base - 48), 28, time + i);
  }
}

void _penguin(Canvas canvas, Offset c, double s, double t) {
  final bob = math.sin(t * 2) * 3;
  final o = c + Offset(0, bob);
  canvas.drawOval(
    Rect.fromCenter(center: o, width: s * 1.3, height: s * 1.8),
    Paint()..color = const Color(0xFF2A3048),
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: o + Offset(0, s * .15),
      width: s * .85,
      height: s * 1.35,
    ),
    Paint()..color = Colors.white,
  );
  canvas.drawCircle(
    o + Offset(-s * .18, -s * .45),
    s * .08,
    Paint()..color = const Color(0xFF2A3048),
  );
  canvas.drawCircle(
    o + Offset(s * .18, -s * .45),
    s * .08,
    Paint()..color = const Color(0xFF2A3048),
  );
  canvas.drawPath(
    Path()
      ..moveTo(o.dx - s * .12, o.dy - s * .32)
      ..lineTo(o.dx + s * .12, o.dy - s * .32)
      ..lineTo(o.dx, o.dy - s * .18)
      ..close(),
    Paint()..color = const Color(0xFFFFA53C),
  );
}

void _wreckFar(Canvas canvas, Size size, double camera, double time) {
  final w = size.width, h = size.height;
  const sp = 700.0;
  final s0 = ((camera * .2) / sp).floor() - 1;
  final hull = Paint()..color = const Color(0xFF1F6A70);
  for (var i = s0; i < s0 + w / sp + 3; i++) {
    final x = i * sp - camera * .2;
    final tilt = ((i % 2).abs() == 0 ? -.12 : .1);
    canvas.save();
    canvas.translate(x, h * .78);
    canvas.rotate(tilt);
    canvas.drawPath(
      Path()
        ..moveTo(-200, -40)
        ..lineTo(200, -40)
        ..lineTo(160, 40)
        ..lineTo(-170, 40)
        ..close(),
      hull,
    );
    canvas.drawRect(const Rect.fromLTWH(-10, -230, 14, 190), hull);
    canvas.drawRect(const Rect.fromLTWH(-90, -170, 160, 10), hull);
    // Yırtık yelken
    canvas.drawPath(
      Path()
        ..moveTo(-80, -160)
        ..lineTo(60, -160)
        ..lineTo(40, -70)
        ..lineTo(-10, -90)
        ..lineTo(-70, -60)
        ..close(),
      Paint()..color = const Color(0xFF2B7D80),
    );
    // Lombozlar
    for (var k = -2; k <= 2; k++) {
      canvas.drawCircle(
        Offset(k * 55.0, 0),
        10,
        Paint()..color = const Color(0xFF0F4A50),
      );
    }
    canvas.restore();
  }
  // Ön planda çapa ve sandıklar
  const sp2 = 460.0;
  final s1 = ((camera * .7) / sp2).floor() - 1;
  for (var i = s1; i < s1 + w / sp2 + 3; i++) {
    final x = i * sp2 - camera * .7 + 60;
    final base = h * .9;
    if (i.isEven) {
      final anchor = Paint()
        ..color = const Color(0xFF55606B)
        ..strokeWidth = 10
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(x, base - 90), Offset(x, base - 10), anchor);
      canvas.drawArc(
        Rect.fromCenter(center: Offset(x, base - 30), width: 70, height: 50),
        .1,
        math.pi - .2,
        false,
        anchor,
      );
      canvas.drawCircle(Offset(x, base - 100), 10, anchor);
    } else {
      final r = Rect.fromCenter(
        center: Offset(x, base - 22),
        width: 70,
        height: 44,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(8)),
        Paint()..color = const Color(0xFF9A6234),
      );
      canvas.drawRect(
        Rect.fromCenter(center: r.center, width: 70, height: 8),
        Paint()..color = const Color(0xFFE6B648),
      );
      // Parlayan altın kenar
      final g = .5 + .5 * math.sin(time * 3 + i);
      canvas.drawCircle(
        r.topCenter + const Offset(0, 4),
        6 + g * 3,
        Paint()..color = const Color(0xFFFFE27A).withValues(alpha: .6 + g * .3),
      );
    }
  }
}

void _glowFar(Canvas canvas, Size size, double camera, double time) {
  final w = size.width, h = size.height;
  // Uzak kayalık kemerler
  const sp = 520.0;
  final s0 = ((camera * .2) / sp).floor() - 1;
  final rock = Paint()..color = const Color(0xFF161B52);
  for (var i = s0; i < s0 + w / sp + 3; i++) {
    final x = i * sp - camera * .2;
    canvas.drawPath(
      Path()
        ..moveTo(x - 220, h)
        ..quadraticBezierTo(x - 200, h * .45, x, h * .42)
        ..quadraticBezierTo(x + 200, h * .45, x + 220, h)
        ..lineTo(x + 140, h)
        ..quadraticBezierTo(x + 120, h * .62, x, h * .6)
        ..quadraticBezierTo(x - 120, h * .62, x - 140, h)
        ..close(),
      rock,
    );
    // Kemer üstünde ışık noktaları
    for (var k = 0; k < 5; k++) {
      final p = Offset(x - 160 + k * 80, h * .5 + (k.isEven ? 10 : -6));
      final g = .5 + .5 * math.sin(time * 2 + k + i);
      canvas.drawCircle(
        p,
        4 + g * 3,
        Paint()
          ..color = const Color(0xFF6CFFE4).withValues(alpha: .5 + g * .5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
  }
  // Süzülen denizanaları
  for (var i = 0; i < 6; i++) {
    final x = _wrap(i * 330.0 - camera * .35, w + 200) - 100;
    final y = h * (.2 + (i % 3) * .18) + math.sin(time * .8 + i) * 20;
    final c = [
      const Color(0xFFFF8FD8),
      const Color(0xFF6CFFE4),
      const Color(0xFFB79CFF),
    ][i % 3];
    canvas.drawCircle(
      Offset(x, y),
      34,
      Paint()
        ..color = c.withValues(alpha: .25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
    );
    canvas.drawArc(
      Rect.fromCenter(center: Offset(x, y), width: 46, height: 38),
      math.pi,
      math.pi,
      true,
      Paint()..color = c.withValues(alpha: .75),
    );
    final t = Paint()
      ..color = c.withValues(alpha: .6)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var k = -1; k <= 1; k++) {
      canvas.drawLine(
        Offset(x + k * 12, y),
        Offset(x + k * 12 + math.sin(time * 3 + k + i) * 5, y + 34),
        t,
      );
    }
  }
  // Işıldayan bitkiler
  const sp2 = 150.0;
  final s1 = ((camera * .65) / sp2).floor() - 1;
  for (var i = s1; i < s1 + w / sp2 + 3; i++) {
    final x = i * sp2 - camera * .65;
    final hgt = 70 + ((i * 29) % 60).abs().toDouble();
    final top = Offset(x + math.sin(time + i) * 6, h * .9 - hgt);
    canvas.drawLine(
      Offset(x, h * .92),
      top,
      Paint()
        ..color = const Color(0xFF2D3A8C)
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
    final g = .5 + .5 * math.sin(time * 2.5 + i * 1.3);
    final tone = i.isEven ? const Color(0xFF6CFFE4) : const Color(0xFFFF8FD8);
    canvas.drawCircle(
      top,
      12 + g * 6,
      Paint()
        ..color = tone.withValues(alpha: .35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawCircle(top, 8, Paint()..color = tone);
  }
}

void _rainbowFar(Canvas canvas, Size size, double camera, double time) {
  final w = size.width, h = size.height;
  // Uzakta gökkuşağı kemerleri
  const bands = [
    Color(0xFFFF8FA3),
    Color(0xFFFFC56E),
    Color(0xFFFFF07A),
    Color(0xFF8FE39A),
    Color(0xFF8FCBFF),
    Color(0xFFC1A2FF),
  ];
  const sp = 900.0;
  final s0 = ((camera * .12) / sp).floor() - 1;
  for (var i = s0; i < s0 + w / sp + 3; i++) {
    final cx = i * sp - camera * .12 + 300;
    for (var b = 0; b < bands.length; b++) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, h * .82), radius: 300 - b * 18.0),
        math.pi,
        math.pi,
        false,
        Paint()
          ..color = bands[b].withValues(alpha: .55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 18,
      );
    }
  }
  // Pamuk bulut köpükleri
  final cloud = Paint()..color = Colors.white.withValues(alpha: .7);
  for (var i = 0; i < 5; i++) {
    final x = _wrap(i * 420.0 - camera * .25, w + 300) - 150;
    final y = h * (.15 + (i % 2) * .12);
    for (final (dx, dy, r) in const [
      (-40.0, 8.0, 30.0),
      (0.0, -6.0, 40.0),
      (44.0, 8.0, 30.0),
    ]) {
      canvas.drawCircle(Offset(x + dx, y + dy), r, cloud);
    }
  }
  // Şeker renkli mercanlar
  const tones = [
    Color(0xFFFF8FD8),
    Color(0xFF8FCBFF),
    Color(0xFFFFC56E),
    Color(0xFF8FE39A),
  ];
  const sp2 = 200.0;
  final s1 = ((camera * .7) / sp2).floor() - 1;
  for (var i = s1; i < s1 + w / sp2 + 3; i++) {
    final x = i * sp2 - camera * .7 + 40;
    final c = tones[(i % 4).abs()];
    final base = Offset(x, h * .9);
    final sway = math.sin(time * 1.5 + i) * 4;
    canvas.drawLine(
      base,
      base + Offset(sway, -80),
      Paint()
        ..color = Color.lerp(c, Colors.white, .5)!
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
    // Lolipop sarmalı
    final top = base + Offset(sway, -95);
    canvas.drawCircle(top, 22, Paint()..color = c);
    canvas.drawArc(
      Rect.fromCircle(center: top, radius: 13),
      0,
      math.pi * 1.5,
      false,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
  }
}

void _floor(
  Canvas canvas,
  Size size,
  RaceWorld world,
  double camera,
  double time,
) {
  final w = size.width, h = size.height;
  final top = h * .86;
  final path = Path()..moveTo(0, h);
  for (var x = 0.0; x <= w + 20; x += 20) {
    path.lineTo(x, top + math.sin((x + camera) * .012) * 8);
  }
  path
    ..lineTo(w, h)
    ..close();
  canvas.drawPath(
    path,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: world.sand,
      ).createShader(Rect.fromLTWH(0, top, w, h - top)),
  );
  final speck = Paint()
    ..color = switch (world) {
      RaceWorld.ice => const Color(0xFFBFDDF0),
      RaceWorld.glow => const Color(0xFF6CFFE4).withValues(alpha: .6),
      RaceWorld.rainbow => const Color(0xFFFF9FD0),
      _ => const Color(0xFFD3A95E),
    };
  const spacing = 90.0;
  final start = (camera / spacing).floor() - 1;
  for (var i = start; i < start + w / spacing + 3; i++) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(i * spacing - camera, top + 22 + ((i * 17) % 30).abs()),
        width: 18,
        height: 9,
      ),
      speck,
    );
  }
}

void _particles(
  Canvas canvas,
  Size size,
  RaceWorld world,
  double camera,
  double time,
) {
  final w = size.width, h = size.height;
  final bubble = Paint()
    ..color = Colors.white.withValues(alpha: .45)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;
  for (var i = 0; i < 18; i++) {
    final bx = _wrap(i * 157.0 - camera * 1.2, w + 60) - 30;
    final by = h - _wrap(time * (40 + i * 3) + i * 90, h + 40);
    canvas.drawCircle(Offset(bx, by), 4 + (i % 4) * 2.0, bubble);
  }
  switch (world) {
    case RaceWorld.ice:
      // Kar taneleri yavaşça iner.
      final flake = Paint()..color = Colors.white.withValues(alpha: .9);
      for (var i = 0; i < 30; i++) {
        final x =
            _wrap(i * 97.0 - camera * .4 + math.sin(time + i) * 20, w + 40) -
            20;
        final y = _wrap(time * (25 + i % 5 * 6) + i * 53, h);
        canvas.drawCircle(Offset(x, y), 2.5 + (i % 3), flake);
      }
    case RaceWorld.glow || RaceWorld.rainbow:
      for (var i = 0; i < 24; i++) {
        final x = _wrap(i * 131.0 - camera * .5, w + 40) - 20;
        final y = (i * 71.0) % h;
        final g = .5 + .5 * math.sin(time * 3 + i * 1.7);
        final c = world == RaceWorld.glow
            ? const Color(0xFF6CFFE4)
            : [
                const Color(0xFFFF8FD8),
                const Color(0xFFFFE27A),
                const Color(0xFF8FCBFF),
              ][i % 3];
        canvas.drawCircle(
          Offset(x, y),
          2 + g * 3,
          Paint()..color = c.withValues(alpha: .4 + g * .6),
        );
      }
    case RaceWorld.coral || RaceWorld.wreck:
      break;
  }
}
