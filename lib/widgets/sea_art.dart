import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Ahto'nun yumuşak, parlak çizgi film stiline uygun, kodla çizilen oyun
/// nesneleri. Material ikonlarının yerine kullanılır; her nesne gradyan,
/// parlama ve yumuşak gölgeyle çizilir.
enum SeaItem {
  shellLamp,
  coralChair,
  toyDolphin,
  pearlClock,
  seaPlant,
  goldCoins,
  coralJewel,
  pearl,
  seashell,
  captainHat,
  coralBush,
  seaweed,
  clam,
  stone,
  seaweedLeaf,
  berry,
  cheese,
  goldenKey,
  toothpaste,
  toothbrush,
  sponge,
  soap,
  waterShell,
  mapPiece,
}

class SeaItemArt extends StatelessWidget {
  const SeaItemArt(this.item, {super.key, this.size = 72, this.glow = false});

  final SeaItem item;
  final double size;
  final bool glow;

  /// 3D ışıklandırılmış sprite yolu (tool/inflate_items.py --props).
  static String spritePath(SeaItem item) => 'assets/props/${item.name}.png';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _BackPainter(glow: glow)),
          Image.asset(
            spritePath(item),
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) =>
                CustomPaint(painter: SeaItemPainter(item, shadow: false)),
          ),
        ],
      ),
    );
  }
}

/// Sprite'ın arkasındaki yumuşak gölge ve isteğe bağlı parıltı.
class _BackPainter extends CustomPainter {
  _BackPainter({required this.glow});

  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 100;
    final c = size.center(Offset.zero);
    if (glow) {
      canvas.drawCircle(
        c,
        48 * s,
        Paint()
          ..color = const Color(0x66FFF0A0)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(0, 44 * s),
        width: 66 * s,
        height: 10 * s,
      ),
      Paint()
        ..color = const Color(0x33002840)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
  }

  @override
  bool shouldRepaint(covariant _BackPainter old) => old.glow != glow;
}

class SeaItemPainter extends CustomPainter {
  const SeaItemPainter(this.item, {this.glow = false, this.shadow = true});

  final SeaItem item;
  final bool glow;

  /// Sprite üretirken (tool/bake_sea_items_test.dart) gölge çizilmez.
  final bool shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(s / 100);
    if (glow) {
      canvas.drawCircle(
        Offset.zero,
        48,
        Paint()
          ..color = const Color(0x66FFF0A0)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    }
    if (shadow) _shadow(canvas);
    switch (item) {
      case SeaItem.shellLamp:
        _shellLamp(canvas);
      case SeaItem.coralChair:
        _coralChair(canvas);
      case SeaItem.toyDolphin:
        _toyDolphin(canvas);
      case SeaItem.pearlClock:
        _pearlClock(canvas);
      case SeaItem.seaPlant:
        _seaPlant(canvas);
      case SeaItem.goldCoins:
        _goldCoins(canvas);
      case SeaItem.coralJewel:
        _coralJewel(canvas);
      case SeaItem.pearl:
        _pearl(canvas);
      case SeaItem.seashell:
        _scallop(canvas, const Color(0xFFFFB08A), const Color(0xFFFF7E6B));
      case SeaItem.captainHat:
        _captainHat(canvas);
      case SeaItem.coralBush:
        _coralBush(canvas);
      case SeaItem.seaweed:
        _seaweed(canvas);
      case SeaItem.clam:
        _clam(canvas);
      case SeaItem.stone:
        _stone(canvas);
      case SeaItem.seaweedLeaf:
        _seaweedLeaf(canvas);
      case SeaItem.berry:
        _berry(canvas);
      case SeaItem.cheese:
        _cheese(canvas);
      case SeaItem.goldenKey:
        _key(canvas);
      case SeaItem.toothpaste:
        _toothpaste(canvas);
      case SeaItem.toothbrush:
        _toothbrush(canvas, paste: false);
      case SeaItem.sponge:
        _sponge(canvas);
      case SeaItem.soap:
        _soap(canvas);
      case SeaItem.waterShell:
        _waterShell(canvas);
      case SeaItem.mapPiece:
        _mapPiece(canvas);
    }
    canvas.restore();
  }

  void _shadow(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 44), width: 66, height: 10),
      Paint()
        ..color = const Color(0x33002840)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
  }

  void _shellLamp(Canvas canvas) {
    canvas.drawCircle(
      const Offset(0, -14),
      34,
      Paint()
        ..color = const Color(0x55FFE48A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 38), width: 44, height: 12),
        const Radius.circular(6),
      ),
      shaded(
        const Rect.fromLTWH(-22, 32, 44, 12),
        const Color(0xFF3FB6C9),
        const Color(0xFF1C7D93),
      ),
    );
    canvas.drawRect(
      const Rect.fromLTWH(-4, 6, 8, 30),
      Paint()..color = const Color(0xFF2A93A8),
    );
    canvas.save();
    canvas.translate(0, -2);
    _scallop(
      canvas,
      const Color(0xFFFFE9A6),
      const Color(0xFFFFB85C),
      scale: .82,
    );
    canvas.restore();
    canvas.drawCircle(
      const Offset(0, 6),
      7,
      Paint()..color = const Color(0xFFFFF7C8),
    );
  }

  void _scallop(Canvas canvas, Color light, Color dark, {double scale = 1}) {
    canvas.save();
    canvas.scale(scale);
    final rect = const Rect.fromLTWH(-40, -38, 80, 72);
    final shell = Path()
      ..moveTo(0, 30)
      ..cubicTo(-30, 24, -44, -4, -36, -20)
      ..cubicTo(-28, -36, -10, -40, 0, -40)
      ..cubicTo(10, -40, 28, -36, 36, -20)
      ..cubicTo(44, -4, 30, 24, 0, 30)
      ..close();
    canvas.drawPath(shell, shaded(rect, light, dark));
    final ridge = Paint()
      ..color = dark.withValues(alpha: .75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = -3; i <= 3; i++) {
      canvas.drawLine(
        const Offset(0, 28),
        Offset(i * 10.5, -34 + i.abs() * 3.0),
        ridge,
      );
    }
    final base = Path()
      ..moveTo(-12, 26)
      ..lineTo(12, 26)
      ..lineTo(8, 36)
      ..lineTo(-8, 36)
      ..close();
    canvas.drawPath(base, Paint()..color = dark);
    _gloss(canvas, const Offset(-14, -22), 10, 6);
    canvas.restore();
  }

  void _coralChair(Canvas canvas) {
    final back = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-34, -38, 68, 52),
      const Radius.circular(24),
    );
    canvas.drawRRect(
      back,
      shaded(back.outerRect, const Color(0xFFFF9C8E), const Color(0xFFE3524E)),
    );
    final seat = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-38, 4, 76, 28),
      const Radius.circular(14),
    );
    canvas.drawRRect(
      seat,
      shaded(seat.outerRect, const Color(0xFFFFB3A3), const Color(0xFFF06B5E)),
    );
    for (final x in [-40.0, 30.0]) {
      final arm = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, -8, 12, 36),
        const Radius.circular(6),
      );
      canvas.drawRRect(arm, Paint()..color = const Color(0xFFD84A48));
    }
    for (final x in [-30.0, 24.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 30, 7, 10),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF9C3B3B),
      );
    }
    final dots = Paint()..color = const Color(0x88FFE3DA);
    for (final p in const [
      Offset(-16, -22),
      Offset(6, -28),
      Offset(18, -12),
      Offset(-6, -8),
    ]) {
      canvas.drawCircle(p, 4, dots);
    }
    _gloss(canvas, const Offset(-18, -30), 10, 5);
  }

  void _toyDolphin(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-30, 28, 60, 12),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFFFC65B),
    );
    canvas.drawLine(
      const Offset(0, 28),
      const Offset(0, 14),
      Paint()
        ..color = const Color(0xFFE59B32)
        ..strokeWidth = 5,
    );
    SeaCreatures.dolphin(
      canvas,
      const Offset(0, -6),
      34,
      const Color(0xFF5CC4EC),
    );
  }

  void _pearlClock(Canvas canvas) {
    canvas.drawCircle(
      Offset.zero,
      40,
      shaded(
        const Rect.fromLTWH(-40, -40, 80, 80),
        const Color(0xFFD7C2F5),
        const Color(0xFF9D78D6),
      ),
    );
    canvas.drawCircle(
      Offset.zero,
      30,
      Paint()..color = const Color(0xFFFFFAF0),
    );
    for (var i = 0; i < 12; i++) {
      final a = i / 12 * math.pi * 2;
      canvas.drawCircle(
        Offset(math.cos(a), math.sin(a)) * 35,
        i % 3 == 0 ? 4.5 : 2.5,
        Paint()..color = const Color(0xFFFFFFFF),
      );
    }
    final hand = Paint()
      ..color = const Color(0xFF5B3E8E)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset.zero, const Offset(0, -20), hand);
    canvas.drawLine(Offset.zero, const Offset(15, 6), hand);
    canvas.drawCircle(Offset.zero, 4, Paint()..color = const Color(0xFFFF8A65));
    _gloss(canvas, const Offset(-16, -18), 9, 5);
  }

  void _seaPlant(Canvas canvas) {
    final leaf = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 11;
    final colors = [
      const Color(0xFF3FAE66),
      const Color(0xFF7BD86B),
      const Color(0xFF2E9B5E),
    ];
    for (var i = 0; i < 3; i++) {
      final dx = (i - 1) * 16.0;
      canvas.drawPath(
        Path()
          ..moveTo(dx * .4, 10)
          ..quadraticBezierTo(dx - 16, -14, dx + 6, -40 + i.toDouble() * 4),
        leaf..color = colors[i],
      );
    }
    final pot = Path()
      ..moveTo(-26, 6)
      ..lineTo(26, 6)
      ..lineTo(18, 40)
      ..lineTo(-18, 40)
      ..close();
    canvas.drawPath(
      pot,
      shaded(
        const Rect.fromLTWH(-26, 6, 52, 34),
        const Color(0xFFFFB27F),
        const Color(0xFFE07A4E),
      ),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-30, 2, 60, 10),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFF08F5E),
    );
  }

  void _coin(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(
      c,
      r,
      shaded(
        Rect.fromCircle(center: c, radius: r),
        const Color(0xFFFFEA7A),
        const Color(0xFFE5A623),
      ),
    );
    canvas.drawCircle(
      c,
      r * .72,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .12
        ..color = const Color(0xFFD7951E),
    );
    canvas.drawPath(
      starPath(c, r * .42, r * .2, 5),
      Paint()..color = const Color(0xFFFFF4B8),
    );
  }

  void _goldCoins(Canvas canvas) {
    for (var i = 0; i < 3; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(-12, 30 - i * 9.0),
          width: 52,
          height: 18,
        ),
        shaded(
          const Rect.fromLTWH(-38, 0, 52, 40),
          const Color(0xFFFFE27A),
          const Color(0xFFD99A1E),
        ),
      );
    }
    _coin(canvas, const Offset(16, -4), 26);
    _gloss(canvas, const Offset(6, -16), 7, 4);
  }

  void _coralJewel(Canvas canvas) {
    final gem = Path()
      ..moveTo(-34, -12)
      ..lineTo(-18, -32)
      ..lineTo(18, -32)
      ..lineTo(34, -12)
      ..lineTo(0, 36)
      ..close();
    canvas.drawPath(
      gem,
      shaded(
        const Rect.fromLTWH(-34, -32, 68, 68),
        const Color(0xFFFFA8C8),
        const Color(0xFFE0457E),
      ),
    );
    final facet = Paint()
      ..color = const Color(0x66FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawLine(const Offset(-34, -12), const Offset(34, -12), facet);
    canvas.drawLine(const Offset(-18, -32), const Offset(-8, -12), facet);
    canvas.drawLine(const Offset(18, -32), const Offset(8, -12), facet);
    canvas.drawLine(const Offset(-8, -12), const Offset(0, 36), facet);
    canvas.drawLine(const Offset(8, -12), const Offset(0, 36), facet);
    _gloss(canvas, const Offset(-14, -22), 8, 4);
    _sparkle(canvas, const Offset(26, -30), 8);
  }

  void _pearl(Canvas canvas) {
    final bottom = Path()
      ..moveTo(-40, 8)
      ..quadraticBezierTo(0, 52, 40, 8)
      ..close();
    canvas.drawPath(
      bottom,
      shaded(
        const Rect.fromLTWH(-40, 8, 80, 36),
        const Color(0xFFFFC2D6),
        const Color(0xFFD9779B),
      ),
    );
    final top = Path()
      ..moveTo(-40, 6)
      ..quadraticBezierTo(0, -50, 40, 6)
      ..close();
    canvas.drawPath(
      top,
      shaded(
        const Rect.fromLTWH(-40, -40, 80, 46),
        const Color(0xFFFFD6E4),
        const Color(0xFFE48CAE),
      ),
    );
    canvas.drawCircle(
      const Offset(0, 8),
      17,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.4, -.5),
          colors: [Colors.white, Color(0xFFE9E4FF), Color(0xFFB9B0E0)],
          stops: [0, .55, 1],
        ).createShader(Rect.fromCircle(center: const Offset(0, 8), radius: 17)),
    );
    _sparkle(canvas, const Offset(18, -8), 7);
  }

  void _captainHat(Canvas canvas) {
    final hat = Path()
      ..moveTo(-44, 10)
      ..quadraticBezierTo(-30, -40, 0, -38)
      ..quadraticBezierTo(30, -40, 44, 10)
      ..quadraticBezierTo(0, -2, -44, 10)
      ..close();
    canvas.drawPath(
      hat,
      shaded(
        const Rect.fromLTWH(-44, -40, 88, 50),
        const Color(0xFF4A6FB5),
        const Color(0xFF1E3A70),
      ),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-44, 10)
        ..quadraticBezierTo(0, -2, 44, 10),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = const Color(0xFFFFCF4D),
    );
    canvas.drawPath(
      starPath(const Offset(0, -16), 11, 5, 5),
      Paint()..color = const Color(0xFFFFE27A),
    );
    _gloss(canvas, const Offset(-18, -24), 9, 4);
  }

  void _coralBush(Canvas canvas) {
    final branch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 12
      ..shader = const LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [Color(0xFFE2465C), Color(0xFFFF9C8A)],
      ).createShader(const Rect.fromLTWH(-40, -44, 80, 84));
    final path = Path()
      ..moveTo(0, 40)
      ..lineTo(0, 0)
      ..quadraticBezierTo(-4, -20, -22, -30)
      ..moveTo(0, 4)
      ..quadraticBezierTo(10, -18, 24, -38)
      ..moveTo(0, 18)
      ..quadraticBezierTo(-20, 6, -34, -6)
      ..moveTo(0, 14)
      ..quadraticBezierTo(22, 6, 34, -10)
      ..moveTo(-14, -18)
      ..lineTo(-8, -42);
    canvas.drawPath(path, branch);
    final tip = Paint()..color = const Color(0xFFFFC0B2);
    for (final p in const [
      Offset(-22, -30),
      Offset(24, -38),
      Offset(-34, -6),
      Offset(34, -10),
      Offset(-8, -42),
    ]) {
      canvas.drawCircle(p, 6.5, tip);
    }
  }

  void _seaweed(Canvas canvas) {
    final colors = [
      const Color(0xFF2F9E5C),
      const Color(0xFF55C46D),
      const Color(0xFF8BDC6B),
    ];
    for (var i = 0; i < 5; i++) {
      final x = (i - 2) * 11.0;
      canvas.drawPath(
        Path()
          ..moveTo(x, 40)
          ..cubicTo(
            x - 14,
            14,
            x + 16,
            -8,
            x + (i.isEven ? -6 : 8),
            -40 + (i % 3) * 8.0,
          ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 9
          ..color = colors[i % 3],
      );
    }
  }

  void _clam(Canvas canvas) {
    final shell = Path()
      ..moveTo(-42, 14)
      ..quadraticBezierTo(-36, -36, 0, -36)
      ..quadraticBezierTo(36, -36, 42, 14)
      ..quadraticBezierTo(0, 30, -42, 14)
      ..close();
    canvas.drawPath(
      shell,
      shaded(
        const Rect.fromLTWH(-42, -36, 84, 64),
        const Color(0xFFD7B4FF),
        const Color(0xFF8E5FD0),
      ),
    );
    final ridge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0x557A3FB8);
    for (var i = -2; i <= 2; i++) {
      canvas.drawLine(
        Offset(i * 4.0, 20),
        Offset(i * 15.0, -30 + i.abs() * 4.0),
        ridge,
      );
    }
    _gloss(canvas, const Offset(-16, -20), 9, 5);
  }

  void _stone(Canvas canvas) {
    final rock = Path()
      ..moveTo(-40, 30)
      ..cubicTo(-48, 0, -30, -34, 0, -34)
      ..cubicTo(30, -36, 48, -6, 40, 30)
      ..close();
    canvas.drawPath(
      rock,
      shaded(
        const Rect.fromLTWH(-44, -36, 88, 68),
        const Color(0xFFB7C6CC),
        const Color(0xFF6C8088),
      ),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-30, -16)
        ..quadraticBezierTo(-10, -32, 14, -30),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF6FBF73),
    );
    canvas.drawCircle(
      const Offset(16, 8),
      5,
      Paint()..color = const Color(0x557D9097),
    );
    canvas.drawCircle(
      const Offset(-12, 14),
      3.5,
      Paint()..color = const Color(0x557D9097),
    );
    _gloss(canvas, const Offset(-18, -12), 10, 5);
  }

  void _seaweedLeaf(Canvas canvas) {
    final leaf = Path()
      ..moveTo(-30, 34)
      ..quadraticBezierTo(-40, -20, 24, -38)
      ..quadraticBezierTo(36, 12, -30, 34)
      ..close();
    canvas.drawPath(
      leaf,
      shaded(
        const Rect.fromLTWH(-40, -38, 76, 72),
        const Color(0xFF8CE07A),
        const Color(0xFF2F9B55),
      ),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-26, 30)
        ..quadraticBezierTo(-6, -2, 20, -32),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF237A44),
    );
  }

  void _berry(Canvas canvas) {
    const berries = [
      Offset(-14, 10),
      Offset(14, 10),
      Offset(0, -10),
      Offset(0, 24),
      Offset(-16, -10),
      Offset(16, -10),
    ];
    for (final p in berries) {
      canvas.drawCircle(
        p,
        14,
        shaded(
          Rect.fromCircle(center: p, radius: 14),
          const Color(0xFFFF9AA8),
          const Color(0xFFD93A56),
        ),
      );
      _gloss(canvas, p + const Offset(-5, -5), 4, 3);
    }
    canvas.drawPath(
      Path()
        ..moveTo(0, -24)
        ..quadraticBezierTo(4, -38, 14, -42),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF3E9B57),
    );
  }

  void _cheese(Canvas canvas) {
    final wedge = Path()
      ..moveTo(-40, 24)
      ..lineTo(40, 24)
      ..lineTo(40, -6)
      ..lineTo(-30, -30)
      ..close();
    canvas.drawPath(
      wedge,
      shaded(
        const Rect.fromLTWH(-40, -30, 80, 54),
        const Color(0xFFFFE98A),
        const Color(0xFFF2B53A),
      ),
    );
    final hole = Paint()..color = const Color(0xFFE5A52E);
    canvas.drawCircle(const Offset(-8, 6), 7, hole);
    canvas.drawCircle(const Offset(18, 12), 5, hole);
    canvas.drawCircle(const Offset(10, -6), 4, hole);
    canvas.drawCircle(const Offset(-24, 14), 3.5, hole);
  }

  void _key(Canvas canvas) {
    final gold = shaded(
      const Rect.fromLTWH(-44, -30, 88, 60),
      const Color(0xFFFFEC8A),
      const Color(0xFFE09A1F),
    );
    canvas.drawCircle(const Offset(-24, 0), 22, gold);
    canvas.drawCircle(
      const Offset(-24, 0),
      9,
      Paint()
        ..color = const Color(0x00000000)
        ..blendMode = BlendMode.clear,
    );
    canvas.drawCircle(
      const Offset(-24, 0),
      9,
      Paint()..color = const Color(0xFFB87512),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-6, -6, 50, 12),
        const Radius.circular(5),
      ),
      gold,
    );
    canvas.drawRect(const Rect.fromLTWH(26, 4, 8, 14), gold);
    canvas.drawRect(const Rect.fromLTWH(36, 4, 6, 10), gold);
    _gloss(canvas, const Offset(-32, -10), 6, 4);
    _sparkle(canvas, const Offset(-4, -24), 7);
  }

  void _toothpaste(Canvas canvas) {
    canvas.save();
    canvas.rotate(-.35);
    final tube = Path()
      ..moveTo(-38, -16)
      ..lineTo(24, -18)
      ..lineTo(30, -8)
      ..lineTo(30, 8)
      ..lineTo(24, 18)
      ..lineTo(-38, 16)
      ..close();
    canvas.drawPath(
      tube,
      shaded(
        const Rect.fromLTWH(-38, -18, 68, 36),
        const Color(0xFFFFFFFF),
        const Color(0xFFD4E8F2),
      ),
    );
    canvas.drawRect(
      const Rect.fromLTWH(-28, -16, 34, 32),
      Paint()..color = const Color(0xFFFF7C9C),
    );
    canvas.drawRect(
      const Rect.fromLTWH(-22, -6, 22, 12),
      Paint()..color = const Color(0xFF6AD5E8),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(30, -9, 14, 18),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF3FA9D6),
    );
    canvas.drawRect(
      const Rect.fromLTWH(-42, -18, 6, 36),
      Paint()..color = const Color(0xFFC9DDE6),
    );
    canvas.restore();
  }

  void _toothbrush(Canvas canvas, {required bool paste}) {
    canvas.save();
    canvas.rotate(-.5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-46, -7, 64, 14),
        const Radius.circular(7),
      ),
      shaded(
        const Rect.fromLTWH(-46, -7, 64, 14),
        const Color(0xFF8FD3FF),
        const Color(0xFF3B98D6),
      ),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(14, -9, 32, 18),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF3B98D6),
    );
    for (var i = 0; i < 5; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(17 + i * 5.6, -24, 4.4, 16),
          const Radius.circular(2),
        ),
        Paint()..color = i.isEven ? Colors.white : const Color(0xFF9AF0E6),
      );
    }
    if (paste) {
      canvas.drawPath(
        Path()
          ..moveTo(16, -24)
          ..cubicTo(22, -36, 36, -34, 46, -26)
          ..lineTo(46, -22)
          ..lineTo(16, -22)
          ..close(),
        Paint()..color = const Color(0xFFB8FFF0),
      );
    }
    canvas.restore();
  }

  void _sponge(Canvas canvas) {
    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-40, -26, 80, 52),
      const Radius.circular(18),
    );
    canvas.drawRRect(
      rect,
      shaded(rect.outerRect, const Color(0xFFFFEB82), const Color(0xFFF2B630)),
    );
    final pore = Paint()..color = const Color(0x88D99A1E);
    for (final p in const [
      Offset(-24, -10),
      Offset(-6, 6),
      Offset(14, -12),
      Offset(26, 10),
      Offset(-20, 12),
      Offset(4, -16),
    ]) {
      canvas.drawCircle(p, 4, pore);
    }
    _bubbles(canvas, const Offset(28, -30));
  }

  void _soap(Canvas canvas) {
    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-38, -20, 76, 42),
      const Radius.circular(16),
    );
    canvas.drawRRect(
      rect,
      shaded(rect.outerRect, const Color(0xFFE3C9FF), const Color(0xFFA876E0)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-24, -10, 48, 18),
        const Radius.circular(9),
      ),
      Paint()..color = const Color(0x55FFFFFF),
    );
    _bubbles(canvas, const Offset(-26, -30));
  }

  void _waterShell(Canvas canvas) {
    final cup = Path()
      ..moveTo(-40, -4)
      ..quadraticBezierTo(0, 52, 40, -4)
      ..close();
    canvas.drawPath(
      cup,
      shaded(
        const Rect.fromLTWH(-40, -4, 80, 30),
        const Color(0xFFFFD1B8),
        const Color(0xFFF08A68),
      ),
    );
    canvas.drawOval(
      const Rect.fromLTWH(-38, -12, 76, 16),
      Paint()..color = const Color(0xFF7FE0F5),
    );
    for (final p in const [Offset(-12, -26), Offset(4, -36), Offset(18, -24)]) {
      _drop(canvas, p, 7);
    }
  }

  void _mapPiece(Canvas canvas) {
    final paper = Path()
      ..moveTo(-38, -30)
      ..lineTo(30, -34)
      ..lineTo(38, 26)
      ..lineTo(8, 22)
      ..lineTo(-10, 34)
      ..lineTo(-34, 28)
      ..close();
    canvas.drawPath(
      paper,
      shaded(
        const Rect.fromLTWH(-38, -34, 76, 68),
        const Color(0xFFFFF2C9),
        const Color(0xFFE8C98A),
      ),
    );
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFFB0753E);
    canvas.drawPath(
      Path()
        ..moveTo(-26, 16)
        ..quadraticBezierTo(-12, -14, 10, -6),
      dash,
    );
    final x = Paint()
      ..color = const Color(0xFFE9473F)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(10, -14), const Offset(24, 0), x);
    canvas.drawLine(const Offset(24, -14), const Offset(10, 0), x);
  }

  void _bubbles(Canvas canvas, Offset at) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = const Color(0xCCFFFFFF);
    canvas.drawCircle(at, 8, p);
    canvas.drawCircle(at + const Offset(12, -6), 5, p);
    canvas.drawCircle(at + const Offset(-4, -14), 4, p);
  }

  void _drop(Canvas canvas, Offset c, double r) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r * 1.5)
      ..quadraticBezierTo(c.dx + r, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - r, c.dy, c.dx, c.dy - r * 1.5)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF8DE6FF));
  }

  @override
  bool shouldRepaint(covariant SeaItemPainter oldDelegate) =>
      oldDelegate.item != item || oldDelegate.glow != glow;
}

/// Yumuşak hacim veren üstten-sola ışıklı gradyan.
Paint shaded(Rect rect, Color light, Color dark) => Paint()
  ..shader = RadialGradient(
    center: const Alignment(-.45, -.55),
    radius: 1.05,
    colors: [light, dark],
  ).createShader(rect);

void _gloss(Canvas canvas, Offset c, double w, double h) {
  canvas.drawOval(
    Rect.fromCenter(center: c, width: w * 2, height: h * 2),
    Paint()..color = const Color(0x88FFFFFF),
  );
}

void _sparkle(Canvas canvas, Offset c, double r) {
  canvas.drawPath(starPath(c, r, r * .28, 4), Paint()..color = Colors.white);
}

Path starPath(Offset c, double outer, double inner, int points) {
  final path = Path();
  for (var i = 0; i < points * 2; i++) {
    final r = i.isEven ? outer : inner;
    final a = -math.pi / 2 + i * math.pi / points;
    final p = c + Offset(math.cos(a), math.sin(a)) * r;
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}

/// Parıltı yıldızı; kutlama ve temizlik efektlerinde kullanılır.
void paintSparkle(Canvas canvas, Offset c, double r, {double opacity = 1}) {
  canvas.drawPath(
    starPath(c, r, r * .3, 4),
    Paint()..color = Colors.white.withValues(alpha: opacity),
  );
}

/// Ahto ile aynı stilde, kodla çizilen deniz karakterleri.
abstract final class SeaCreatures {
  static final _ink = Paint()..color = const Color(0xFF1E2F45);

  static void _eyes(
    Canvas canvas,
    Offset left,
    Offset right,
    double r, {
    bool happy = false,
    bool blink = false,
  }) {
    for (final e in [left, right]) {
      if (happy || blink) {
        canvas.drawArc(
          Rect.fromCenter(center: e, width: r * 2, height: r * 1.4),
          math.pi + .25,
          math.pi - .5,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = r * .42
            ..color = const Color(0xFF1E2F45),
        );
        continue;
      }
      canvas.drawCircle(e, r, Paint()..color = Colors.white);
      canvas.drawCircle(e + Offset(r * .12, r * .1), r * .62, _ink);
      canvas.drawCircle(
        e + Offset(-r * .1, -r * .22),
        r * .24,
        Paint()..color = Colors.white,
      );
    }
  }

  static void _smile(Canvas canvas, Offset c, double w, {bool open = false}) {
    if (open) {
      canvas.drawArc(
        Rect.fromCenter(center: c, width: w, height: w * .9),
        0,
        math.pi,
        true,
        Paint()..color = const Color(0xFF8E2F3B),
      );
      canvas.drawArc(
        Rect.fromCenter(
          center: c + Offset(0, w * .22),
          width: w * .5,
          height: w * .3,
        ),
        0,
        math.pi,
        true,
        Paint()..color = const Color(0xFFFF8C98),
      );
      return;
    }
    canvas.drawArc(
      Rect.fromCenter(center: c, width: w, height: w * .7),
      .2,
      math.pi - .4,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(2, w * .14)
        ..color = const Color(0xFF7C2F36),
    );
  }

  static void _cheeks(Canvas canvas, Offset l, Offset r, double size) {
    final p = Paint()..color = const Color(0x55FF6F8A);
    canvas.drawOval(
      Rect.fromCenter(center: l, width: size * 1.6, height: size),
      p,
    );
    canvas.drawOval(
      Rect.fromCenter(center: r, width: size * 1.6, height: size),
      p,
    );
  }

  static void crab(
    Canvas canvas,
    Offset c,
    double r,
    Color color, {
    double t = 0,
    bool happy = false,
  }) {
    final dark = Color.lerp(color, Colors.black, .28)!;
    final legs = Paint()
      ..color = dark
      ..strokeWidth = r * .16
      ..strokeCap = StrokeCap.round;
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        final step = math.sin(t * 9 + i + side) * r * .08;
        final s = c + Offset(side * r * .7, r * (.05 + i * .22));
        canvas.drawLine(s, s + Offset(side * r * .5, r * .3 + step), legs);
      }
      final wave = math.sin(t * 4 + side) * .35;
      final arm = c + Offset(side * r * .78, -r * .2);
      final claw = arm + Offset(side * r * .55, -r * (.55 + wave * .3));
      canvas.drawLine(arm, claw, legs..strokeWidth = r * .2);
      canvas.drawCircle(
        claw,
        r * .34,
        shaded(
          Rect.fromCircle(center: claw, radius: r * .34),
          Color.lerp(color, Colors.white, .3)!,
          dark,
        ),
      );
      canvas.drawLine(
        claw,
        claw + Offset(side * r * .2, -r * .26),
        Paint()
          ..color = Color.lerp(color, Colors.white, .5)!
          ..strokeWidth = r * .08,
      );
    }
    final body = Rect.fromCenter(center: c, width: r * 1.9, height: r * 1.35);
    canvas.drawOval(
      body,
      shaded(body, Color.lerp(color, Colors.white, .35)!, dark),
    );
    for (final side in [-1.0, 1.0]) {
      final stalk = c + Offset(side * r * .32, -r * .55);
      canvas.drawLine(
        c + Offset(side * r * .26, -r * .3),
        stalk,
        Paint()
          ..color = dark
          ..strokeWidth = r * .1,
      );
    }
    _eyes(
      canvas,
      c + Offset(-r * .32, -r * .66),
      c + Offset(r * .32, -r * .66),
      r * .24,
      happy: happy,
    );
    _cheeks(
      canvas,
      c + Offset(-r * .55, r * .08),
      c + Offset(r * .55, r * .08),
      r * .2,
    );
    _smile(canvas, c + Offset(0, r * .12), r * .6, open: happy);
  }

  static void puffer(
    Canvas canvas,
    Offset c,
    double r,
    Color color, {
    double t = 0,
    double inflate = 0,
    bool happy = false,
  }) {
    final rr = r * (1 + inflate * .18);
    final dark = Color.lerp(color, const Color(0xFF8A4A00), .35)!;
    final spike = Paint()..color = dark;
    for (var i = 0; i < 14; i++) {
      final a = i / 14 * math.pi * 2 + t * .2;
      final base = c + Offset(math.cos(a), math.sin(a)) * rr * .92;
      final tip =
          c + Offset(math.cos(a), math.sin(a)) * rr * (1.18 + inflate * .2);
      final n = Offset(-math.sin(a), math.cos(a)) * rr * .1;
      canvas.drawPath(
        Path()
          ..moveTo(base.dx + n.dx, base.dy + n.dy)
          ..lineTo(tip.dx, tip.dy)
          ..lineTo(base.dx - n.dx, base.dy - n.dy)
          ..close(),
        spike,
      );
    }
    final fin = math.sin(t * 10) * rr * .12;
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(rr * .95, fin),
        width: rr * .5,
        height: rr * .7,
      ),
      Paint()..color = Color.lerp(color, Colors.white, .2)!,
    );
    final body = Rect.fromCircle(center: c, radius: rr);
    canvas.drawCircle(
      c,
      rr,
      shaded(body, Color.lerp(color, Colors.white, .45)!, dark),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(0, rr * .45),
        width: rr * 1.3,
        height: rr * .8,
      ),
      Paint()..color = Colors.white.withValues(alpha: .45),
    );
    _eyes(
      canvas,
      c + Offset(-rr * .36, -rr * .22),
      c + Offset(rr * .3, -rr * .22),
      rr * .25,
      happy: happy,
    );
    _cheeks(
      canvas,
      c + Offset(-rr * .55, rr * .15),
      c + Offset(rr * .5, rr * .15),
      rr * .2,
    );
    if (happy) {
      _smile(canvas, c + Offset(0, rr * .25), rr * .5, open: true);
    } else {
      canvas.drawOval(
        Rect.fromCenter(
          center: c + Offset(0, rr * .3),
          width: rr * .28,
          height: rr * .24,
        ),
        Paint()..color = const Color(0xFF8E2F3B),
      );
    }
  }

  static void jelly(
    Canvas canvas,
    Offset c,
    double r,
    Color color, {
    double t = 0,
    bool happy = false,
  }) {
    final pulse = 1 + math.sin(t * 4) * .06;
    final tent = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * .14
      ..color = color.withValues(alpha: .75);
    for (var i = 0; i < 5; i++) {
      final x = c.dx + (i - 2) * r * .35;
      final path = Path()..moveTo(x, c.dy + r * .2);
      for (var k = 1; k <= 4; k++) {
        path.lineTo(
          x + math.sin(t * 5 + i + k) * r * .16,
          c.dy + r * .2 + k * r * .28,
        );
      }
      canvas.drawPath(path, tent);
    }
    final dome = Path()
      ..moveTo(c.dx - r * pulse, c.dy + r * .25)
      ..quadraticBezierTo(
        c.dx - r * pulse,
        c.dy - r * 1.05,
        c.dx,
        c.dy - r * 1.05,
      )
      ..quadraticBezierTo(
        c.dx + r * pulse,
        c.dy - r * 1.05,
        c.dx + r * pulse,
        c.dy + r * .25,
      )
      ..quadraticBezierTo(
        c.dx,
        c.dy + r * .05,
        c.dx - r * pulse,
        c.dy + r * .25,
      )
      ..close();
    canvas.drawPath(
      dome,
      shaded(
        Rect.fromCircle(center: c, radius: r),
        Color.lerp(color, Colors.white, .55)!,
        color,
      ),
    );
    _gloss(canvas, c + Offset(-r * .4, -r * .6), r * .22, r * .12);
    _eyes(
      canvas,
      c + Offset(-r * .32, -r * .3),
      c + Offset(r * .32, -r * .3),
      r * .2,
      happy: happy,
    );
    _cheeks(
      canvas,
      c + Offset(-r * .58, -r * .02),
      c + Offset(r * .58, -r * .02),
      r * .18,
    );
    _smile(canvas, c + Offset(0, -r * .05), r * .4, open: happy);
  }

  static void starfish(
    Canvas canvas,
    Offset c,
    double r,
    Color color, {
    double t = 0,
    bool happy = false,
  }) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(math.sin(t * 2) * .2);
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * .48;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = Offset(math.cos(a), math.sin(a)) * rad;
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        final prevA = -math.pi / 2 + (i - .5) * math.pi / 5;
        final ctrl = Offset(math.cos(prevA), math.sin(prevA)) * (r * .7);
        path.quadraticBezierTo(ctrl.dx, ctrl.dy, p.dx, p.dy);
      }
    }
    path.close();
    final dark = Color.lerp(color, const Color(0xFF9A3B00), .35)!;
    canvas.drawPath(
      path,
      shaded(
        Rect.fromCircle(center: Offset.zero, radius: r),
        Color.lerp(color, Colors.white, .4)!,
        dark,
      ),
    );
    final dot = Paint()..color = Colors.white.withValues(alpha: .45);
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * math.pi * 2 / 5;
      canvas.drawCircle(
        Offset(math.cos(a), math.sin(a)) * r * .62,
        r * .07,
        dot,
      );
    }
    _eyes(
      canvas,
      Offset(-r * .2, -r * .08),
      Offset(r * .2, -r * .08),
      r * .15,
      happy: happy,
    );
    _smile(canvas, Offset(0, r * .18), r * .3, open: happy);
    canvas.restore();
  }

  static void fish(
    Canvas canvas,
    Offset c,
    double r,
    Color color, {
    double t = 0,
    bool facingLeft = true,
    bool happy = false,
  }) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    if (!facingLeft) canvas.scale(-1, 1);
    final dark = Color.lerp(color, Colors.black, .25)!;
    final wag = math.sin(t * 9) * r * .18;
    final tail = Path()
      ..moveTo(r * .7, 0)
      ..quadraticBezierTo(r * 1.1, -r * .1, r * 1.45, -r * .6 + wag)
      ..quadraticBezierTo(r * 1.25, 0, r * 1.45, r * .6 + wag)
      ..quadraticBezierTo(r * 1.1, r * .1, r * .7, 0)
      ..close();
    canvas.drawPath(tail, Paint()..color = dark);
    final body = Path()
      ..moveTo(-r, 0)
      ..cubicTo(-r * .9, -r * .82, r * .55, -r * .9, r * .9, 0)
      ..cubicTo(r * .55, r * .9, -r * .9, r * .82, -r, 0)
      ..close();
    canvas.drawPath(
      body,
      shaded(
        Rect.fromCircle(center: Offset.zero, radius: r),
        Color.lerp(color, Colors.white, .4)!,
        dark,
      ),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-r * .1, -r * .62)
        ..quadraticBezierTo(r * .25, -r * 1.05, r * .5, -r * .5),
      Paint()..color = dark,
    );
    canvas.drawPath(
      Path()
        ..moveTo(r * .05, -r * .66)
        ..quadraticBezierTo(r * .2, 0, r * .05, r * .66),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .14
        ..color = Colors.white.withValues(alpha: .55),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(r * .05, r * .3),
        width: r * .5,
        height: r * .26,
      ),
      Paint()..color = Color.lerp(color, Colors.white, .25)!,
    );
    _eyes(
      canvas,
      Offset(-r * .5, -r * .18),
      Offset(-r * .5, -r * .18),
      r * .26,
      happy: happy,
    );
    _cheeks(
      canvas,
      Offset(-r * .62, r * .2),
      Offset(-r * .62, r * .2),
      r * .14,
    );
    _smile(canvas, Offset(-r * .7, r * .22), r * .3, open: happy);
    canvas.restore();
  }

  static void dolphin(
    Canvas canvas,
    Offset c,
    double r,
    Color color, {
    double t = 0,
    bool facingLeft = false,
  }) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    if (facingLeft) canvas.scale(-1, 1);
    canvas.rotate(math.sin(t * 3) * .08);
    final dark = Color.lerp(color, const Color(0xFF103A66), .35)!;
    final fluke = math.sin(t * 6) * r * .15;
    final tail = Path()
      ..moveTo(-r * .95, -r * .05)
      ..quadraticBezierTo(
        -r * 1.25,
        -r * .1 + fluke,
        -r * 1.5,
        -r * .45 + fluke,
      )
      ..quadraticBezierTo(-r * 1.3, -r * .05 + fluke, -r * 1.55, r * .3 + fluke)
      ..quadraticBezierTo(-r * 1.2, r * .1, -r * .95, r * .1)
      ..close();
    canvas.drawPath(tail, Paint()..color = dark);
    final body = Path()
      ..moveTo(-r, 0)
      ..cubicTo(-r * .6, -r * .55, r * .4, -r * .62, r * .82, -r * .18)
      ..quadraticBezierTo(r * 1.32, -r * .1, r * 1.35, r * .04)
      ..quadraticBezierTo(r * 1.1, r * .16, r * .78, r * .14)
      ..cubicTo(r * .3, r * .5, -r * .6, r * .4, -r, 0)
      ..close();
    canvas.drawPath(
      body,
      shaded(
        Rect.fromCircle(center: Offset.zero, radius: r),
        Color.lerp(color, Colors.white, .35)!,
        dark,
      ),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-r * .55, r * .22)
        ..cubicTo(-r * .1, r * .4, r * .5, r * .3, r * .95, r * .1)
        ..quadraticBezierTo(r * .4, r * .1, -r * .55, r * .22)
        ..close(),
      Paint()..color = const Color(0xFFEFF9FF),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-r * .15, -r * .45)
        ..quadraticBezierTo(-r * .2, -r * .95, r * .2, -r * .98)
        ..quadraticBezierTo(r * .02, -r * .7, r * .2, -r * .42)
        ..close(),
      Paint()..color = dark,
    );
    canvas.drawPath(
      Path()
        ..moveTo(r * .05, r * .2)
        ..quadraticBezierTo(-r * .05, r * .62, -r * .32, r * .7)
        ..quadraticBezierTo(-r * .18, r * .36, -r * .15, r * .24)
        ..close(),
      Paint()..color = dark,
    );
    _gloss(canvas, Offset(r * .1, -r * .36), r * .25, r * .08);
    _eyes(
      canvas,
      Offset(r * .62, -r * .16),
      Offset(r * .62, -r * .16),
      r * .13,
    );
    _smile(canvas, Offset(r * 1.05, r * .04), r * .3);
    canvas.restore();
  }
}

enum CreatureKind { fish, crab, puffer, jelly, starfish, dolphin }

/// Kendi kendine yüzen/oynayan çizim karakter.
class SeaCreatureView extends StatefulWidget {
  const SeaCreatureView({
    super.key,
    required this.kind,
    required this.color,
    this.size = 110,
    this.happy = false,
    this.facingLeft = true,
    this.bob = true,
  });

  final CreatureKind kind;
  final Color color;
  final double size;
  final bool happy;
  final bool facingLeft;
  final bool bob;

  @override
  State<SeaCreatureView> createState() => _SeaCreatureViewState();
}

class _SeaCreatureViewState extends State<SeaCreatureView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          painter: _CreaturePainter(
            kind: widget.kind,
            color: widget.color,
            t: _c.value * 6,
            happy: widget.happy,
            facingLeft: widget.facingLeft,
            bob: widget.bob,
          ),
        ),
      ),
    );
  }
}

class _CreaturePainter extends CustomPainter {
  const _CreaturePainter({
    required this.kind,
    required this.color,
    required this.t,
    required this.happy,
    required this.facingLeft,
    required this.bob,
  });

  final CreatureKind kind;
  final Color color;
  final double t;
  final bool happy;
  final bool facingLeft;
  final bool bob;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final hop = happy ? -(math.sin(t * 7).abs()) * s * .08 : 0.0;
    final c =
        size.center(Offset.zero) +
        Offset(0, (bob ? math.sin(t * 2.2) * s * .04 : 0) + hop);
    switch (kind) {
      case CreatureKind.fish:
        SeaCreatures.fish(
          canvas,
          c,
          s * .34,
          color,
          t: t,
          facingLeft: facingLeft,
          happy: happy,
        );
      case CreatureKind.crab:
        SeaCreatures.crab(
          canvas,
          c + Offset(0, s * .06),
          s * .3,
          color,
          t: t,
          happy: happy,
        );
      case CreatureKind.puffer:
        SeaCreatures.puffer(
          canvas,
          c,
          s * .3,
          color,
          t: t,
          happy: happy,
          inflate: happy ? 1 : 0,
        );
      case CreatureKind.jelly:
        SeaCreatures.jelly(
          canvas,
          c - Offset(0, s * .08),
          s * .32,
          color,
          t: t,
          happy: happy,
        );
      case CreatureKind.starfish:
        SeaCreatures.starfish(canvas, c, s * .42, color, t: t, happy: happy);
      case CreatureKind.dolphin:
        SeaCreatures.dolphin(
          canvas,
          c,
          s * .3,
          color,
          t: t,
          facingLeft: facingLeft,
        );
    }
    if (happy) {
      for (var i = 0; i < 3; i++) {
        final phase = (t * .7 + i / 3) % 1;
        paintSparkle(
          canvas,
          c + Offset((i - 1) * s * .3, -s * (.25 + phase * .2)),
          s * .05,
          opacity: 1 - phase,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CreaturePainter oldDelegate) => true;
}
