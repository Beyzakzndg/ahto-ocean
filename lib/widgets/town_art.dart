import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'sea_art.dart';

enum TownBuilding { gameWorld, market, home, dressing }

/// Su altı kasabasının hareketli arka planı: ışık huzmeleri, uzak kayalıklar,
/// salınan yosunlar, yüzen balıklar ve baloncuklar.
class TownBackdropPainter extends CustomPainter {
  const TownBackdropPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7FE3F0), Color(0xFF2AA9CF), Color(0xFF137BB0)],
          stops: [0, .55, 1],
        ).createShader(rect),
    );
    // Işık huzmeleri
    for (var i = 0; i < 5; i++) {
      final x = w * (.1 + i * .2) + math.sin(t * .3 + i) * 30;
      final ray = Path()
        ..moveTo(x - 30, 0)
        ..lineTo(x + 30, 0)
        ..lineTo(x + 140, h * .8)
        ..lineTo(x + 40, h * .8)
        ..close();
      canvas.drawPath(
        ray,
        Paint()
          ..color = Colors.white.withValues(
            alpha: .06 + (math.sin(t * .8 + i * 1.7) + 1) * .03,
          ),
      );
    }
    // Uzak kayalık siluetleri
    final far = Path()..moveTo(0, h * .62);
    for (var i = 0; i <= 8; i++) {
      far.quadraticBezierTo(
        w * (i + .5) / 8,
        h * (.5 + (i % 3) * .04),
        w * (i + 1) / 8,
        h * .62,
      );
    }
    far
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(far, Paint()..color = const Color(0x553A7FB0));
    // Uzaktan yüzen balık sürüsü
    for (var i = 0; i < 5; i++) {
      final x = (w * 1.2) - ((t * 38 + i * 70) % (w * 1.4));
      final y = h * .16 + i * 14 + math.sin(t + i) * 8;
      SeaCreatures.fish(
        canvas,
        Offset(x, y),
        9,
        const Color(0xFF9BE7FF),
        t: t + i,
      );
    }
    // Kum zemin
    final sand = Path()
      ..moveTo(0, h * .8)
      ..quadraticBezierTo(w * .25, h * .74, w * .5, h * .79)
      ..quadraticBezierTo(w * .75, h * .84, w, h * .77)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      sand,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE7A3), Color(0xFFE8C77E)],
        ).createShader(Rect.fromLTWH(0, h * .74, w, h * .26)),
    );
    // Taş yol
    for (var i = 0; i < 9; i++) {
      final x = w * (.06 + i * .11);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, h * (.9 + (i % 2) * .02)),
          width: 54,
          height: 18,
        ),
        Paint()..color = const Color(0xFFD9B26A),
      );
    }
    // Salınan yosunlar
    for (var i = 0; i < 7; i++) {
      final x = w * (.02 + i * .165);
      final baseY = h * .86;
      for (var k = 0; k < 3; k++) {
        final sway = math.sin(t * 1.3 + i + k) * 14;
        canvas.drawPath(
          Path()
            ..moveTo(x + k * 10, baseY)
            ..quadraticBezierTo(
              x + k * 10 - 14 + sway * .5,
              baseY - 60,
              x + k * 10 + sway,
              baseY - 110 - k * 12,
            ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 9
            ..color = [
              const Color(0xFF2F9E5C),
              const Color(0xFF55C46D),
              const Color(0xFF8BDC6B),
            ][k],
        );
      }
    }
    // Baloncuklar
    for (var i = 0; i < 18; i++) {
      final phase = (t * .12 + i / 18) % 1;
      final x = w * ((i * 37 % 100) / 100) + math.sin(t + i) * 10;
      final y = h * (1 - phase);
      final r = 4.0 + (i % 4) * 3;
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: .55),
      );
      canvas.drawCircle(
        Offset(x - r * .3, y - r * .3),
        r * .25,
        Paint()..color = Colors.white.withValues(alpha: .7),
      );
    }
  }

  @override
  bool shouldRepaint(covariant TownBackdropPainter oldDelegate) =>
      oldDelegate.t != t;
}

/// Kasaba binaları; 200×220 birimlik alanda çizilir.
class TownBuildingPainter extends CustomPainter {
  const TownBuildingPainter(this.building, this.t);

  final TownBuilding building;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final k = math.min(size.width / 200, size.height / 220);
    canvas.translate((size.width - 200 * k) / 2, (size.height - 220 * k));
    canvas.scale(k);
    canvas.drawOval(
      const Rect.fromLTWH(14, 204, 172, 18),
      Paint()
        ..color = const Color(0x44002840)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    switch (building) {
      case TownBuilding.gameWorld:
        _castle(canvas);
      case TownBuilding.market:
        _market(canvas);
      case TownBuilding.home:
        _shellHouse(canvas);
      case TownBuilding.dressing:
        _boutique(canvas);
    }
    canvas.restore();
  }

  Paint _sh(Rect r, Color a, Color b) => shaded(r, a, b);

  void _castle(Canvas c) {
    const pink = Color(0xFFFF9FB0), deep = Color(0xFFE0607A);
    for (final x in [14.0, 146.0]) {
      final tower = Rect.fromLTWH(x, 70, 40, 140);
      c.drawRRect(
        RRect.fromRectAndRadius(tower, const Radius.circular(10)),
        _sh(tower, pink, deep),
      );
      c.drawPath(
        Path()
          ..moveTo(x - 6, 74)
          ..lineTo(x + 20, 22)
          ..lineTo(x + 46, 74)
          ..close(),
        _sh(
          Rect.fromLTWH(x - 6, 22, 52, 52),
          const Color(0xFFB98CF0),
          const Color(0xFF7A58C4),
        ),
      );
      c.drawLine(
        Offset(x + 20, 22),
        Offset(x + 20, 6),
        Paint()
          ..color = const Color(0xFF8C6A4A)
          ..strokeWidth = 3,
      );
      final flap = math.sin(t * 4 + x) * 3;
      c.drawPath(
        Path()
          ..moveTo(x + 20, 6)
          ..lineTo(x + 40, 11 + flap)
          ..lineTo(x + 20, 16)
          ..close(),
        Paint()..color = const Color(0xFFFFD45E),
      );
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + 12, 104, 16, 22),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFF7A3150),
      );
    }
    final body = const Rect.fromLTWH(40, 96, 120, 114);
    c.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(14)),
      _sh(body, pink, deep),
    );
    for (var i = 0; i < 5; i++) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(42 + i * 24.0, 84, 18, 16),
          const Radius.circular(4),
        ),
        _sh(const Rect.fromLTWH(40, 84, 120, 16), pink, deep),
      );
    }
    // Dönen renkli geçit
    final portal = const Rect.fromLTWH(68, 128, 64, 82);
    final arch = Path()
      ..moveTo(portal.left, portal.bottom)
      ..lineTo(portal.left, portal.top + 32)
      ..arcToPoint(
        Offset(portal.right, portal.top + 32),
        radius: const Radius.circular(32),
      )
      ..lineTo(portal.right, portal.bottom)
      ..close();
    c.save();
    c.clipPath(arch);
    c.drawRect(portal, Paint()..color = const Color(0xFF3B2A7A));
    final center = Offset(portal.center.dx, portal.center.dy + 6);
    for (var i = 0; i < 6; i++) {
      final a = t * 1.6 + i * math.pi / 3;
      c.drawArc(
        Rect.fromCircle(center: center, radius: 12.0 + i * 6),
        a,
        2.2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = [
            const Color(0xFF7FE3F0),
            const Color(0xFFFFD45E),
            const Color(0xFFFF6F91),
            const Color(0xFF8BE07A),
            const Color(0xFFB98CF0),
            const Color(0xFFFF9F43),
          ][i],
      );
    }
    c.restore();
    c.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = const Color(0xFFFFD45E),
    );
    paintSparkle(
      c,
      Offset(100 + math.sin(t * 2) * 20, 118),
      7,
      opacity: (math.sin(t * 3) + 1) / 2,
    );
  }

  void _market(Canvas c) {
    final body = const Rect.fromLTWH(22, 90, 156, 120);
    c.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(12)),
      _sh(body, const Color(0xFFFFF3D6), const Color(0xFFF2C98A)),
    );
    // Çizgili tente
    final awning = Path()
      ..moveTo(10, 60)
      ..lineTo(190, 60)
      ..lineTo(196, 100)
      ..lineTo(4, 100)
      ..close();
    c.save();
    c.clipPath(awning);
    for (var i = 0; i < 10; i++) {
      c.drawRect(
        Rect.fromLTWH(4 + i * 20.0, 60, 20, 40),
        Paint()..color = i.isEven ? const Color(0xFFFF6F61) : Colors.white,
      );
    }
    c.restore();
    for (var i = 0; i < 10; i++) {
      c.drawArc(
        Rect.fromLTWH(4 + i * 19.2, 90, 19.2, 20),
        0,
        math.pi,
        true,
        Paint()..color = i.isEven ? const Color(0xFFFF6F61) : Colors.white,
      );
    }
    // Vitrin
    final window = const Rect.fromLTWH(34, 124, 66, 58);
    c.drawRRect(
      RRect.fromRectAndRadius(window, const Radius.circular(8)),
      Paint()..color = const Color(0xFF9FE3FF),
    );
    c.save();
    c.translate(44, 130);
    SeaItemPainter(SeaItem.shellLamp).paint(c, const Size(46, 46));
    c.restore();
    c.drawLine(
      const Offset(40, 134),
      const Offset(60, 128),
      Paint()
        ..color = Colors.white70
        ..strokeWidth = 3,
    );
    // Kapı
    final door = const Rect.fromLTWH(114, 130, 48, 80);
    c.drawRRect(
      RRect.fromRectAndRadius(door, const Radius.circular(22)),
      _sh(door, const Color(0xFF8FD3F2), const Color(0xFF3F9FD6)),
    );
    c.drawCircle(
      const Offset(150, 172),
      4,
      Paint()..color = const Color(0xFFFFD45E),
    );
    // Dönen altın tabela
    final coin = Offset(100, 34 + math.sin(t * 2) * 4);
    final squash = math.cos(t * 2.4).abs() * .8 + .2;
    c.save();
    c.translate(coin.dx, coin.dy);
    c.scale(squash, 1);
    c.drawCircle(
      Offset.zero,
      24,
      _sh(
        const Rect.fromLTWH(-24, -24, 48, 48),
        const Color(0xFFFFF09A),
        const Color(0xFFE5A623),
      ),
    );
    c.drawPath(
      starPath(Offset.zero, 12, 5, 5),
      Paint()..color = const Color(0xFFFFF6C4),
    );
    c.restore();
  }

  void _shellHouse(Canvas c) {
    // Büyük deniz kabuğu ev
    final shell = Path()
      ..moveTo(18, 210)
      ..cubicTo(0, 120, 40, 30, 100, 24)
      ..cubicTo(160, 30, 200, 120, 182, 210)
      ..close();
    c.drawPath(
      shell,
      _sh(
        const Rect.fromLTWH(0, 24, 200, 186),
        const Color(0xFFFFD0B8),
        const Color(0xFFF08A68),
      ),
    );
    final ridge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x55C85A3A);
    for (var i = -3; i <= 3; i++) {
      c.drawLine(
        Offset(100 + i * 12.0, 206),
        Offset(100 + i * 26.0, 40 + i.abs() * 14.0),
        ridge,
      );
    }
    // Baca ve baloncuklar
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(132, 30, 24, 40),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF9C6AD6),
    );
    for (var i = 0; i < 4; i++) {
      final ph = (t * .5 + i / 4) % 1;
      c.drawCircle(
        Offset(144 + math.sin(ph * 6 + i) * 8, 26 - ph * 40),
        4 + ph * 6,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: 1 - ph),
      );
    }
    // Yuvarlak pencereler, ışıklı
    final glow = .7 + math.sin(t * 2) * .15;
    for (final p in const [Offset(62, 108), Offset(138, 108)]) {
      c.drawCircle(p, 20, Paint()..color = const Color(0xFF8C5A44));
      c.drawCircle(p, 15, Paint()..color = Color.fromRGBO(255, 230, 140, glow));
      c.drawLine(
        p - const Offset(15, 0),
        p + const Offset(15, 0),
        Paint()
          ..color = const Color(0xFF8C5A44)
          ..strokeWidth = 3,
      );
      c.drawLine(
        p - const Offset(0, 15),
        p + const Offset(0, 15),
        Paint()
          ..color = const Color(0xFF8C5A44)
          ..strokeWidth = 3,
      );
    }
    // Kapı
    final door = const Rect.fromLTWH(74, 140, 52, 70);
    c.drawRRect(
      RRect.fromRectAndCorners(
        door,
        topLeft: const Radius.circular(26),
        topRight: const Radius.circular(26),
      ),
      _sh(door, const Color(0xFF8FE3C8), const Color(0xFF3FAE86)),
    );
    c.drawCircle(
      const Offset(116, 178),
      4,
      Paint()..color = const Color(0xFFFFD45E),
    );
    // Kalp tabela
    final heart = Path()
      ..moveTo(100, 136)
      ..cubicTo(80, 124, 86, 108, 100, 118)
      ..cubicTo(114, 108, 120, 124, 100, 136)
      ..close();
    c.drawPath(heart, Paint()..color = const Color(0xFFFF6F91));
  }

  void _boutique(Canvas c) {
    final body = const Rect.fromLTWH(26, 70, 148, 140);
    c.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(18)),
      _sh(body, const Color(0xFFE6D6FF), const Color(0xFFB194E8)),
    );
    // Kubbe çatı
    c.drawArc(
      const Rect.fromLTWH(20, 20, 160, 100),
      math.pi,
      math.pi,
      true,
      _sh(
        const Rect.fromLTWH(20, 20, 160, 50),
        const Color(0xFFFFB7D5),
        const Color(0xFFE5689C),
      ),
    );
    c.drawCircle(
      const Offset(100, 20),
      9,
      Paint()..color = const Color(0xFFFFD45E),
    );
    // Askı tabelası
    final swing = math.sin(t * 2) * .1;
    c.save();
    c.translate(100, 76);
    c.rotate(swing);
    final hanger = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF8C5A44);
    c.drawArc(
      const Rect.fromLTWH(-6, -2, 12, 12),
      math.pi,
      math.pi * 1.4,
      false,
      hanger,
    );
    c.drawPath(
      Path()
        ..moveTo(0, 10)
        ..lineTo(-26, 26)
        ..lineTo(26, 26)
        ..close(),
      hanger,
    );
    c.restore();
    // Perdeli vitrin
    final window = const Rect.fromLTWH(40, 112, 120, 56);
    c.drawRRect(
      RRect.fromRectAndRadius(window, const Radius.circular(10)),
      Paint()..color = const Color(0xFFFFF4FA),
    );
    for (final left in [true, false]) {
      final x = left ? 40.0 : 160.0;
      final dir = left ? 1 : -1;
      c.drawPath(
        Path()
          ..moveTo(x, 112)
          ..lineTo(x + dir * 34, 112)
          ..quadraticBezierTo(x + dir * 14, 140, x + dir * 22, 168)
          ..lineTo(x, 168)
          ..close(),
        Paint()..color = const Color(0xFFFF8FB8),
      );
    }
    // Vitrinde şapka ve papyon
    c.save();
    c.translate(76, 118);
    SeaItemPainter(SeaItem.captainHat).paint(c, const Size(48, 48));
    c.restore();
    // Kapı
    final door = const Rect.fromLTWH(78, 172, 44, 38);
    c.drawRRect(
      RRect.fromRectAndCorners(
        door,
        topLeft: const Radius.circular(14),
        topRight: const Radius.circular(14),
      ),
      Paint()..color = const Color(0xFF8C6AD6),
    );
    paintSparkle(
      c,
      Offset(150, 96 + math.sin(t * 3) * 4),
      7,
      opacity: (math.sin(t * 2.6) + 1) / 2,
    );
  }

  @override
  bool shouldRepaint(covariant TownBuildingPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.building != building;
}
