import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'sea_art.dart';

/// Ahto Market eşyalarının çizimleri. Her eşya kimliğine özel, yumuşak
/// gölgeli ve parlamalı çizgi film stilinde çizilir.
///
/// [t] saniye cinsinden zaman; televizyon, akvaryum, vantilatör gibi
/// hareketli eşyalar için kullanılır. [active] televizyonun açık olması
/// gibi etkileşim durumlarını gösterir.
class ShopItemArt extends StatelessWidget {
  const ShopItemArt(
    this.itemId, {
    super.key,
    this.size = 80,
    this.animate = false,
    this.active = false,
  });

  final String itemId;
  final double size;
  final bool animate;
  final bool active;

  /// Hareketli parçası olan eşyalar (çizimle canlandırılır).
  static const animatedIds = {
    'kitchen_stove',
    'bathtub',
    'computer',
    'robot',
    'fan',
    'beach_ball',
    'plush_crab',
    'kite',
    'toy_submarine',
    'seahorse_rocker',
    'spinning_top',
    'rubber_duck',
    'toy_train',
    'aquarium',
    'star_garland',
    'globe',
    'palm_tree',
    'flower_bed',
    'fountain',
    'swing',
    'watering_can',
    'mushroom',
    'garden_lamp',
  };

  /// Ahto kullanırken görünümü değişen eşyalar (TV açılır, radyo çalar...).
  static const activeIds = {
    'kitchen_stove',
    'tv',
    'radio',
    'speaker',
    'record_player',
    'star_garland',
  };

  /// 3D ışıklandırılmış hazır görsel (tool/inflate_items.py).
  static String spritePath(String id) => 'assets/items/$id.png';

  @override
  Widget build(BuildContext context) {
    final moving = animate && animatedIds.contains(itemId);
    final changed = active && activeIds.contains(itemId);
    if (moving || changed) {
      return _AnimatedItem(itemId: itemId, size: size, active: active);
    }
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        spritePath(itemId),
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) =>
            CustomPaint(painter: ShopItemPainter(itemId, active: active)),
      ),
    );
  }
}

class _AnimatedItem extends StatefulWidget {
  const _AnimatedItem({
    required this.itemId,
    required this.size,
    required this.active,
  });

  final String itemId;
  final double size;
  final bool active;

  @override
  State<_AnimatedItem> createState() => _AnimatedItemState();
}

class _AnimatedItemState extends State<_AnimatedItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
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
          painter: ShopItemPainter(
            widget.itemId,
            t: _c.value * 20,
            active: widget.active,
          ),
        ),
      ),
    );
  }
}

class ShopItemPainter extends CustomPainter {
  const ShopItemPainter(this.itemId, {this.t = 0, this.active = false});

  final String itemId;
  final double t;
  final bool active;

  /// Bu kimlik için özel bir çizim var mı?
  static bool hasArt(String id) => _sea.containsKey(id) || _own.contains(id);

  static const _sea = {
    'coral_chair': SeaItem.coralChair,
    'toy_dolphin': SeaItem.toyDolphin,
    'shell_lamp': SeaItem.shellLamp,
    'pearl_clock': SeaItem.pearlClock,
    'sea_plant': SeaItem.seaPlant,
    'captain_hat': SeaItem.captainHat,
  };

  static const _own = {
    'shell_sofa', 'shell_bed', 'dining_table', 'kitchen_stove', 'fridge',
    'bathtub', 'bookshelf', 'wardrobe', 'round_rug', 'beanbag', //
    'tv', 'radio', 'computer', 'game_console', 'speaker', 'robot',
    'desk_lamp', 'fan', 'camera', 'record_player', //
    'beach_ball', 'plush_crab', 'toy_blocks', 'kite', 'toy_submarine',
    'seahorse_rocker', 'toy_drum', 'spinning_top', 'rubber_duck',
    'toy_train', //
    'fish_painting', 'aquarium', 'flower_vase', 'wall_mirror',
    'star_garland', 'trophy', 'globe', 'treasure_chest', //
    'crown', 'party_hat', 'pirate_hat', 'flower_crown', 'beanie',
    'headphones', 'sunglasses', 'round_glasses', 'heart_glasses', 'bow_tie',
    'scarf', 'pearl_necklace', //
    'palm_tree', 'flower_bed', 'garden_bench', 'fountain', 'swing',
    'mailbox', 'watering_can', 'mushroom', 'picket_fence', 'sandcastle',
    'garden_lamp',
  };

  @override
  void paint(Canvas canvas, Size size) {
    final sea = _sea[itemId];
    if (sea != null) {
      SeaItemPainter(sea).paint(canvas, size);
      return;
    }
    final s = size.shortestSide;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(s / 100);
    _Draw(canvas, t, active).item(itemId);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ShopItemPainter oldDelegate) =>
      oldDelegate.itemId != itemId ||
      oldDelegate.t != t ||
      oldDelegate.active != active;
}

/// 100×100 birimlik, merkezi (0,0) olan çizim alanı.
class _Draw {
  _Draw(this.c, this.t, this.active);

  final Canvas c;
  final double t;
  final bool active;

  // ---------- yardımcılar ----------
  Paint sh(double l, double tp, double w, double h, Color light, Color dark) =>
      shaded(Rect.fromLTWH(l, tp, w, h), light, dark);

  Paint fill(Color color) => Paint()..color = color;

  Paint line(Color color, double w) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void box(double l, double tp, double w, double h, double r, Paint p) =>
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(l, tp, w, h), Radius.circular(r)),
        p,
      );

  void oval(double cx, double cy, double w, double h, Paint p) => c.drawOval(
    Rect.fromCenter(center: Offset(cx, cy), width: w, height: h),
    p,
  );

  void dot(double cx, double cy, double r, Paint p) =>
      c.drawCircle(Offset(cx, cy), r, p);

  void gloss(double cx, double cy, double w, double h) =>
      oval(cx, cy, w, h, fill(const Color(0x8CFFFFFF)));

  void shadow([double y = 44, double w = 70]) => oval(
    0,
    y,
    w,
    10,
    Paint()
      ..color = const Color(0x33002840)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );

  void path(List<Offset> pts, Paint p) {
    final pa = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final o in pts.skip(1)) {
      pa.lineTo(o.dx, o.dy);
    }
    c.drawPath(pa..close(), p);
  }

  void eyes(double cx, double cy, double gap, double r) {
    for (final x in [cx - gap, cx + gap]) {
      dot(x, cy, r, fill(Colors.white));
      dot(x + r * .15, cy + r * .1, r * .6, fill(const Color(0xFF1E2F45)));
      dot(x - r * .15, cy - r * .25, r * .22, fill(Colors.white));
    }
  }

  void smile(double cx, double cy, double w) => c.drawArc(
    Rect.fromCenter(center: Offset(cx, cy), width: w, height: w * .7),
    .2,
    math.pi - .4,
    false,
    line(const Color(0xFF7C2F36), math.max(2, w * .14)),
  );

  void item(String id) {
    switch (id) {
      // ---------- mobilyalar ----------
      case 'shell_sofa':
        shadow(44, 90);
        final back = Path()
          ..moveTo(-46, 10)
          ..cubicTo(-48, -40, 48, -40, 46, 10)
          ..close();
        c.drawPath(
          back,
          sh(
            -48,
            -40,
            96,
            50,
            const Color(0xFFFFB7C9),
            const Color(0xFFE5688C),
          ),
        );
        for (var i = -3; i <= 3; i++) {
          c.drawLine(
            Offset(i * 4.0, 8),
            Offset(i * 13.0, -28 + i.abs() * 2.0),
            line(const Color(0x55B83A63), 3),
          );
        }
        box(
          -48,
          4,
          96,
          26,
          13,
          sh(-48, 4, 96, 26, const Color(0xFFFFD0DC), const Color(0xFFF07D9E)),
        );
        box(-30, -2, 26, 14, 7, fill(const Color(0xFFFFF0F4)));
        box(4, -2, 26, 14, 7, fill(const Color(0xFFFFF0F4)));
        for (final x in [-40.0, 34.0]) {
          box(x, 28, 7, 12, 3, fill(const Color(0xFF9C3B5B)));
        }
        gloss(-24, -22, 20, 8);
      case 'shell_bed':
        shadow(44, 96);
        final head = Path()
          ..moveTo(-48, 4)
          ..cubicTo(-50, -44, -10, -46, -6, 4)
          ..close();
        c.drawPath(
          head,
          sh(
            -50,
            -44,
            46,
            48,
            const Color(0xFFC9B4FF),
            const Color(0xFF8A68D6),
          ),
        );
        box(
          -48,
          0,
          96,
          30,
          12,
          sh(-48, 0, 96, 30, const Color(0xFFB7A0F0), const Color(0xFF7A58C4)),
        );
        box(-46, -6, 92, 18, 9, fill(Colors.white));
        box(
          -10,
          -10,
          58,
          26,
          12,
          sh(
            -10,
            -10,
            58,
            26,
            const Color(0xFF9FE3FF),
            const Color(0xFF4FA8DE),
          ),
        );
        for (var i = 0; i < 4; i++) {
          dot(-2 + i * 14.0, 4, 3, fill(Colors.white70));
        }
        box(-40, -16, 26, 14, 7, fill(const Color(0xFFFFF7E8)));
        box(-46, 28, 8, 12, 3, fill(const Color(0xFF5B3E8E)));
        box(38, 28, 8, 12, 3, fill(const Color(0xFF5B3E8E)));
      case 'dining_table':
        shadow(44, 84);
        box(
          -6,
          -4,
          12,
          44,
          4,
          sh(-6, -4, 12, 44, const Color(0xFFE2A86E), const Color(0xFFA8683A)),
        );
        oval(0, 40, 40, 10, fill(const Color(0xFFA8683A)));
        oval(
          0,
          -8,
          96,
          32,
          sh(
            -48,
            -24,
            96,
            32,
            const Color(0xFFF7C68E),
            const Color(0xFFC98446),
          ),
        );
        oval(0, -10, 84, 22, fill(const Color(0xFFFFE7C4)));
        oval(-18, -12, 22, 10, fill(Colors.white));
        dot(-18, -13, 6, fill(const Color(0xFFE8455F)));
        oval(16, -10, 18, 9, fill(Colors.white));
        dot(16, -11, 5, fill(const Color(0xFF7BD86B)));
      case 'kitchen_stove':
        shadow(44, 84);
        box(
          -40,
          -24,
          80,
          66,
          12,
          sh(
            -40,
            -24,
            80,
            66,
            const Color(0xFFFF9F8A),
            const Color(0xFFE0594A),
          ),
        );
        box(-30, 2, 60, 32, 8, fill(const Color(0xFF3B2A35)));
        box(-24, 8, 48, 18, 5, fill(Color(active ? 0xFFFFB347 : 0xFF5A4655)));
        box(-40, -30, 80, 10, 5, fill(const Color(0xFFF2F2F2)));
        for (final x in [-18.0, 18.0]) {
          oval(x, -30, 26, 8, fill(const Color(0xFF4A4A55)));
        }
        box(
          -30,
          -46,
          26,
          16,
          5,
          sh(
            -30,
            -46,
            26,
            16,
            const Color(0xFFB8DDEB),
            const Color(0xFF6FA9C0),
          ),
        );
        for (var i = 0; i < 3; i++) {
          final ph = (t * .8 + i / 3) % 1;
          dot(
            -17 + math.sin(ph * 6) * 4,
            -50 - ph * 18,
            3 + ph * 3,
            fill(Colors.white.withValues(alpha: .7 * (1 - ph))),
          );
        }
        for (final x in [-26.0, -14.0]) {
          dot(x, -16, 4, fill(Colors.white));
        }
      case 'fridge':
        shadow(46, 64);
        box(
          -28,
          -48,
          56,
          92,
          12,
          sh(
            -28,
            -48,
            56,
            92,
            const Color(0xFFEAF8FF),
            const Color(0xFFA9CFE0),
          ),
        );
        c.drawLine(
          const Offset(-28, -14),
          const Offset(28, -14),
          line(const Color(0xFF9CC4D6), 3),
        );
        box(18, -40, 5, 18, 3, fill(const Color(0xFF7FA9BC)));
        box(18, -6, 5, 26, 3, fill(const Color(0xFF7FA9BC)));
        SeaCreatures.starfish(
          c,
          const Offset(-10, 8),
          9,
          const Color(0xFFFF9F43),
        );
        dot(-12, -30, 5, fill(const Color(0xFFFF6F91)));
        dot(0, -28, 4, fill(const Color(0xFF7FE3F0)));
        gloss(-16, -38, 10, 5);
      case 'bathtub':
        shadow(44, 96);
        final tub = Path()
          ..moveTo(-48, -6)
          ..lineTo(48, -6)
          ..quadraticBezierTo(46, 36, 0, 36)
          ..quadraticBezierTo(-46, 36, -48, -6)
          ..close();
        c.drawPath(
          tub,
          sh(-48, -6, 96, 42, Colors.white, const Color(0xFFB4D9E8)),
        );
        box(-50, -12, 100, 10, 5, fill(const Color(0xFF8FD3F2)));
        for (final x in [-36.0, 30.0]) {
          box(x, 32, 7, 10, 3, fill(const Color(0xFFFFC23D)));
        }
        for (var i = 0; i < 7; i++) {
          final bob = math.sin(t * 2 + i) * 2;
          dot(-36 + i * 12.0, -14 + bob, 7 + (i % 3) * 2.0, fill(Colors.white));
        }
        box(30, -40, 5, 30, 2, fill(const Color(0xFFB4C4CE)));
        box(18, -42, 20, 6, 3, fill(const Color(0xFFB4C4CE)));
      case 'bookshelf':
        shadow(46, 80);
        box(
          -36,
          -48,
          72,
          92,
          8,
          sh(
            -36,
            -48,
            72,
            92,
            const Color(0xFFD9A06A),
            const Color(0xFF9A6236),
          ),
        );
        const colors = [
          Color(0xFFFF7B70),
          Color(0xFF5C9DFF),
          Color(0xFFFFC23D),
          Color(0xFF5DC46E),
          Color(0xFFB98CF0),
        ];
        for (var row = 0; row < 3; row++) {
          final y = -42 + row * 30.0;
          box(-30, y, 60, 26, 4, fill(const Color(0xFF7A4A28)));
          var x = -27.0;
          for (var k = 0; k < 5; k++) {
            final w = 8.0 + (k + row) % 3 * 2;
            final h = 18.0 + (k * 3 + row) % 3 * 2;
            box(x, y + 24 - h, w, h, 2, fill(colors[(k + row) % 5]));
            x += w + 2;
          }
        }
      case 'wardrobe':
        shadow(46, 84);
        box(
          -38,
          -48,
          76,
          92,
          10,
          sh(
            -38,
            -48,
            76,
            92,
            const Color(0xFFFFC9A8),
            const Color(0xFFE08A5E),
          ),
        );
        c.drawLine(
          const Offset(0, -44),
          const Offset(0, 40),
          line(const Color(0xFFB86A42), 3),
        );
        for (final x in [-6.0, 6.0]) {
          dot(x, -2, 3.5, fill(const Color(0xFFFFE27A)));
        }
        c.drawPath(
          starPath(const Offset(-19, -24), 8, 3.5, 5),
          fill(const Color(0xFFFFF1C2)),
        );
        c.drawPath(
          starPath(const Offset(19, -24), 8, 3.5, 5),
          fill(const Color(0xFFFFF1C2)),
        );
        box(-42, -54, 84, 10, 5, fill(const Color(0xFFE08A5E)));
      case 'round_rug':
        oval(
          0,
          10,
          96,
          50,
          sh(
            -48,
            -15,
            96,
            50,
            const Color(0xFF8FE3F0),
            const Color(0xFF3FA9C9),
          ),
        );
        oval(0, 10, 74, 36, fill(const Color(0xFFFFE7A3)));
        oval(0, 10, 50, 22, fill(const Color(0xFFFF9F8A)));
        final wave = Path()..moveTo(-30, 10);
        for (var i = 0; i < 6; i++) {
          wave.quadraticBezierTo(
            -25 + i * 10.0,
            i.isEven ? 4 : 16,
            -20 + i * 10.0,
            10,
          );
        }
        c.drawPath(wave, line(Colors.white, 3));
      case 'beanbag':
        shadow(42, 80);
        final bag = Path()
          ..moveTo(-40, 38)
          ..cubicTo(-56, 10, -30, -40, 4, -36)
          ..cubicTo(40, -32, 54, 12, 40, 38)
          ..close();
        c.drawPath(
          bag,
          sh(
            -50,
            -40,
            100,
            78,
            const Color(0xFF9FF0C8),
            const Color(0xFF34B27A),
          ),
        );
        c.drawPath(
          Path()
            ..moveTo(-26, 10)
            ..quadraticBezierTo(0, 22, 26, 8),
          line(const Color(0x5520855A), 4),
        );
        gloss(-14, -20, 22, 10);
      // ---------- elektronik ----------
      case 'tv':
        shadow(46, 70);
        c.drawLine(
          const Offset(-10, -38),
          const Offset(-22, -52),
          line(const Color(0xFF6B6B78), 3),
        );
        c.drawLine(
          const Offset(10, -38),
          const Offset(22, -52),
          line(const Color(0xFF6B6B78), 3),
        );
        box(
          -46,
          -38,
          92,
          66,
          12,
          sh(
            -46,
            -38,
            92,
            66,
            const Color(0xFF8C7BE8),
            const Color(0xFF5641B8),
          ),
        );
        box(-38, -31, 76, 50, 8, fill(const Color(0xFF1C2440)));
        if (active) {
          _tvShow();
        } else {
          gloss(-22, -22, 22, 8);
        }
        box(-12, 28, 24, 8, 3, fill(const Color(0xFF4A3A9A)));
        box(-26, 36, 52, 7, 3, fill(const Color(0xFF4A3A9A)));
      case 'radio':
        shadow(44, 84);
        c.drawLine(
          const Offset(24, -24),
          const Offset(40, -50),
          line(const Color(0xFF8A8A96), 3),
        );
        box(
          -44,
          -26,
          88,
          60,
          14,
          sh(
            -44,
            -26,
            88,
            60,
            const Color(0xFFFFB27F),
            const Color(0xFFE07A4E),
          ),
        );
        dot(-18, 4, 20, fill(const Color(0xFF6B3E2E)));
        for (var i = 0; i < 4; i++) {
          c.drawCircle(
            const Offset(-18, 4),
            5.0 + i * 4,
            line(const Color(0xFF8C5A44), 1.5),
          );
        }
        box(8, -16, 28, 12, 4, fill(const Color(0xFFFFF1C2)));
        dot(14, 14, 6, fill(const Color(0xFFFFD45E)));
        dot(30, 14, 6, fill(const Color(0xFF7FE3F0)));
        if (active) _notes();
      case 'computer':
        shadow(46, 80);
        box(
          -40,
          -42,
          80,
          56,
          8,
          sh(
            -40,
            -42,
            80,
            56,
            const Color(0xFFDCE7EE),
            const Color(0xFF9FB3C0),
          ),
        );
        box(-34, -36, 68, 44, 5, fill(const Color(0xFF2A8FC0)));
        SeaCreatures.fish(
          c,
          Offset(-8 + math.sin(t) * 10, -14),
          9,
          const Color(0xFFFFB347),
          t: t,
          facingLeft: math.cos(t) < 0,
        );
        dot(18, -26, 3, fill(Colors.white70));
        box(-8, 14, 16, 12, 2, fill(const Color(0xFF9FB3C0)));
        box(
          -44,
          26,
          88,
          14,
          5,
          sh(-44, 26, 88, 14, const Color(0xFFEFF5F8), const Color(0xFFB4C6D2)),
        );
        for (var i = 0; i < 8; i++) {
          box(-38 + i * 10.0, 30, 7, 5, 1.5, fill(const Color(0xFF8FA4B2)));
        }
      case 'game_console':
        shadow(40, 84);
        final pad = Path()
          ..moveTo(-44, 0)
          ..cubicTo(-46, -26, -20, -24, 0, -22)
          ..cubicTo(20, -24, 46, -26, 44, 0)
          ..cubicTo(46, 28, 26, 34, 18, 18)
          ..lineTo(-18, 18)
          ..cubicTo(-26, 34, -46, 28, -44, 0)
          ..close();
        c.drawPath(
          pad,
          sh(
            -46,
            -26,
            92,
            58,
            const Color(0xFF7FE3F0),
            const Color(0xFF2E9FC0),
          ),
        );
        box(-32, -6, 20, 6, 2, fill(const Color(0xFF1E4A5E)));
        box(-25, -13, 6, 20, 2, fill(const Color(0xFF1E4A5E)));
        dot(22, -10, 5, fill(const Color(0xFFFF6F91)));
        dot(32, -2, 5, fill(const Color(0xFFFFD45E)));
        dot(22, 6, 5, fill(const Color(0xFF8BE07A)));
        dot(12, -2, 5, fill(const Color(0xFFB98CF0)));
      case 'speaker':
        shadow(46, 60);
        box(
          -26,
          -46,
          52,
          88,
          10,
          sh(
            -26,
            -46,
            52,
            88,
            const Color(0xFF6C7C8C),
            const Color(0xFF2E3A46),
          ),
        );
        final double pulse = active ? math.sin(t * 12).abs() * 3 : 0;
        dot(0, -22, 12, fill(const Color(0xFF1C242C)));
        dot(0, -22, 6, fill(const Color(0xFF5C6C7C)));
        dot(0, 14, 18 + pulse, fill(const Color(0xFF1C242C)));
        dot(0, 14, 9 + pulse * .5, fill(const Color(0xFF5C6C7C)));
        dot(0, 14, 3, fill(const Color(0xFF7FE3F0)));
        if (active) _notes();
      case 'robot':
        shadow(46, 64);
        c.drawLine(
          const Offset(0, -38),
          const Offset(0, -48),
          line(const Color(0xFF9FB3C0), 3),
        );
        dot(
          0,
          -50,
          5,
          fill(
            Color.lerp(
              const Color(0xFFFF6F91),
              const Color(0xFFFFD45E),
              (math.sin(t * 5) + 1) / 2,
            )!,
          ),
        );
        box(
          -26,
          -38,
          52,
          36,
          12,
          sh(
            -26,
            -38,
            52,
            36,
            const Color(0xFFDDF0F7),
            const Color(0xFF8FB4C4),
          ),
        );
        box(-20, -32, 40, 22, 8, fill(const Color(0xFF1E3A52)));
        for (final x in [-9.0, 9.0]) {
          dot(x, -22, 4.5, fill(const Color(0xFF7FE3F0)));
        }
        c.drawArc(
          const Rect.fromLTWH(-7, -20, 14, 8),
          .2,
          math.pi - .4,
          false,
          line(const Color(0xFF7FE3F0), 2),
        );
        box(
          -22,
          0,
          44,
          36,
          10,
          sh(-22, 0, 44, 36, const Color(0xFFDDF0F7), const Color(0xFF8FB4C4)),
        );
        dot(0, 16, 7, fill(const Color(0xFFFFC23D)));
        final wave = math.sin(t * 3) * 8;
        c.drawLine(
          const Offset(-22, 8),
          Offset(-36, -2 + wave),
          line(const Color(0xFF8FB4C4), 6),
        );
        c.drawLine(
          const Offset(22, 8),
          const Offset(36, 20),
          line(const Color(0xFF8FB4C4), 6),
        );
        box(-16, 36, 10, 8, 3, fill(const Color(0xFF5C7C8C)));
        box(6, 36, 10, 8, 3, fill(const Color(0xFF5C7C8C)));
      case 'desk_lamp':
        shadow(44, 50);
        oval(
          0,
          38,
          40,
          12,
          sh(-20, 32, 40, 12, const Color(0xFF7FE3F0), const Color(0xFF2E9FC0)),
        );
        c.drawLine(
          const Offset(0, 36),
          const Offset(-12, 0),
          line(const Color(0xFF2E9FC0), 6),
        );
        c.drawLine(
          const Offset(-12, 0),
          const Offset(10, -28),
          line(const Color(0xFF2E9FC0), 6),
        );
        c.save();
        c.translate(14, -30);
        c.rotate(.7);
        final shade = Path()
          ..moveTo(-16, 10)
          ..lineTo(-8, -10)
          ..lineTo(8, -10)
          ..lineTo(16, 10)
          ..close();
        c.drawPath(
          shade,
          sh(
            -16,
            -10,
            32,
            20,
            const Color(0xFFFFC2D6),
            const Color(0xFFE0457E),
          ),
        );
        c.restore();
        oval(26, -14, 28, 18, fill(const Color(0x66FFF1A8)));
      case 'fan':
        shadow(46, 50);
        box(-4, 0, 8, 40, 3, fill(const Color(0xFF7FA9BC)));
        oval(0, 40, 40, 10, fill(const Color(0xFF5C8CA0)));
        c.drawCircle(
          const Offset(0, -14),
          34,
          line(const Color(0xFFB4D2DE), 3),
        );
        c.save();
        c.translate(0, -14);
        c.rotate(t * 6);
        for (var i = 0; i < 4; i++) {
          c.rotate(math.pi / 2);
          oval(0, -15, 14, 28, fill(const Color(0xFF7FE3F0)));
        }
        c.restore();
        dot(0, -14, 6, fill(const Color(0xFFFFC23D)));
      case 'camera':
        shadow(40, 80);
        box(
          -42,
          -20,
          84,
          56,
          12,
          sh(
            -42,
            -20,
            84,
            56,
            const Color(0xFFFF9F8A),
            const Color(0xFFD9534A),
          ),
        );
        box(-30, -28, 22, 10, 4, fill(const Color(0xFF9C3B3B)));
        dot(4, 8, 22, fill(const Color(0xFF2E3A46)));
        dot(4, 8, 15, fill(const Color(0xFF4F7C9C)));
        dot(-2, 2, 5, fill(Colors.white70));
        box(24, -14, 12, 8, 3, fill(const Color(0xFFFFF1C2)));
      case 'record_player':
        shadow(42, 90);
        box(
          -46,
          -10,
          92,
          46,
          10,
          sh(
            -46,
            -10,
            92,
            46,
            const Color(0xFFD9A06A),
            const Color(0xFF9A6236),
          ),
        );
        c.save();
        c.translate(-6, 6);
        c.scale(1, .42);
        dot(0, 0, 34, fill(const Color(0xFF1C1C24)));
        for (var i = 1; i < 4; i++) {
          c.drawCircle(
            Offset.zero,
            8.0 + i * 7,
            line(const Color(0xFF3C3C48), 1.5),
          );
        }
        dot(0, 0, 9, fill(const Color(0xFFFF6F91)));
        c.restore();
        c.drawLine(
          const Offset(36, -4),
          const Offset(14, 8),
          line(const Color(0xFFDCE7EE), 3),
        );
        if (active) _notes();
      // ---------- oyuncaklar ----------
      case 'beach_ball':
        shadow(44, 70);
        c.save();
        c.rotate(t * .8);
        const cols = [
          Color(0xFFFF6F91),
          Color(0xFFFFD45E),
          Color(0xFF5C9DFF),
          Color(0xFF8BE07A),
          Color(0xFFFFFFFF),
          Color(0xFFFF9F43),
        ];
        for (var i = 0; i < 6; i++) {
          c.drawArc(
            const Rect.fromLTWH(-38, -38, 76, 76),
            i * math.pi / 3,
            math.pi / 3,
            true,
            fill(cols[i]),
          );
        }
        dot(0, 0, 8, fill(Colors.white));
        c.restore();
        gloss(-14, -20, 18, 10);
      case 'plush_crab':
        shadow(44, 80);
        SeaCreatures.crab(
          c,
          const Offset(0, 6),
          30,
          const Color(0xFFFF7B70),
          t: t,
        );
      case 'toy_blocks':
        shadow(44, 90);
        void block(double x, double y, Color col, String letter) {
          box(
            x,
            y,
            30,
            30,
            6,
            sh(x, y, 30, 30, Color.lerp(col, Colors.white, .35)!, col),
          );
          final tp = TextPainter(
            text: TextSpan(
              text: letter,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(c, Offset(x + 15 - tp.width / 2, y + 15 - tp.height / 2));
        }
        block(-40, 10, const Color(0xFFFF6F91), 'A');
        block(-8, 10, const Color(0xFF5C9DFF), 'H');
        block(-24, -22, const Color(0xFFFFC23D), 'T');
        block(22, 10, const Color(0xFF5DC46E), 'O');
      case 'kite':
        final sway = math.sin(t * 2) * .12;
        c.save();
        c.rotate(sway);
        path(
          const [
            Offset(0, -46),
            Offset(32, -8),
            Offset(0, 28),
            Offset(-32, -8),
          ],
          sh(
            -32,
            -46,
            64,
            74,
            const Color(0xFFFFE27A),
            const Color(0xFFFF9F43),
          ),
        );
        c.drawLine(
          const Offset(0, -46),
          const Offset(0, 28),
          line(const Color(0x66B0700F), 2),
        );
        c.drawLine(
          const Offset(-32, -8),
          const Offset(32, -8),
          line(const Color(0x66B0700F), 2),
        );
        eyes(0, -14, 8, 5);
        smile(0, -4, 10);
        final tail = Path()..moveTo(0, 28);
        for (var i = 1; i <= 4; i++) {
          tail.quadraticBezierTo(
            i.isEven ? 8 : -8,
            28 + i * 5.0 - 2,
            0,
            28 + i * 5.0,
          );
        }
        c.drawPath(tail, line(const Color(0xFFFF6F91), 2.5));
        for (var i = 0; i < 3; i++) {
          path([
            Offset(-5, 34 + i * 6.0),
            Offset(5, 30 + i * 6.0),
            Offset(5, 38 + i * 6.0),
          ], fill(const Color(0xFF5C9DFF)));
        }
        c.restore();
      case 'toy_submarine':
        shadow(42, 84);
        box(
          -6,
          -34,
          20,
          18,
          5,
          sh(-6, -34, 20, 18, const Color(0xFFFFE27A), const Color(0xFFF2B630)),
        );
        c.drawLine(
          const Offset(8, -34),
          const Offset(8, -44),
          line(const Color(0xFF8A8A96), 3),
        );
        c.drawLine(
          const Offset(8, -44),
          const Offset(16, -44),
          line(const Color(0xFF8A8A96), 3),
        );
        oval(
          0,
          0,
          90,
          48,
          sh(
            -45,
            -24,
            90,
            48,
            const Color(0xFFFFE27A),
            const Color(0xFFF2A630),
          ),
        );
        for (final x in [-18.0, 4.0, 26.0]) {
          dot(x, -2, 8, fill(const Color(0xFF5C9DFF)));
          dot(x, -2, 8, line(Colors.white, 2.5));
        }
        c.save();
        c.translate(-46, 0);
        c.rotate(t * 8);
        oval(0, -7, 5, 12, fill(const Color(0xFFFF6F91)));
        oval(0, 7, 5, 12, fill(const Color(0xFFFF6F91)));
        c.restore();
        gloss(-14, -14, 24, 7);
      case 'seahorse_rocker':
        shadow(44, 90);
        final rock = math.sin(t * 2) * .12;
        c.save();
        c.translate(0, 20);
        c.rotate(rock);
        c.drawArc(
          const Rect.fromLTWH(-46, -10, 92, 40),
          .15,
          math.pi - .3,
          false,
          line(const Color(0xFFC98446), 7),
        );
        c.translate(0, -20);
        final body = Path()
          ..moveTo(-8, 22)
          ..cubicTo(-28, 4, -10, -24, 4, -30)
          ..cubicTo(22, -38, 30, -22, 18, -18)
          ..lineTo(28, -12)
          ..lineTo(16, -10)
          ..cubicTo(8, 0, 20, 10, 12, 22)
          ..close();
        c.drawPath(
          body,
          sh(
            -28,
            -38,
            58,
            60,
            const Color(0xFFFFB27F),
            const Color(0xFFE07A4E),
          ),
        );
        dot(12, -24, 3.5, fill(const Color(0xFF1E2F45)));
        for (var i = 0; i < 4; i++) {
          path([
            Offset(-6 - i * 2.0, -24 + i * 9.0),
            Offset(-16 - i * 2.0, -20 + i * 9.0),
            Offset(-8 - i * 2.0, -16 + i * 9.0),
          ], fill(const Color(0xFFFFD45E)));
        }
        c.restore();
      case 'toy_drum':
        shadow(44, 80);
        box(
          -36,
          -14,
          72,
          46,
          6,
          sh(
            -36,
            -14,
            72,
            46,
            const Color(0xFFFF8A65),
            const Color(0xFFD9534A),
          ),
        );
        for (var i = 0; i < 4; i++) {
          final x = -36 + i * 24.0;
          c.drawLine(
            Offset(x, -12),
            Offset(x + 24, 30),
            line(const Color(0xFFFFE27A), 3),
          );
          c.drawLine(
            Offset(x + 24, -12),
            Offset(x, 30),
            line(const Color(0xFFFFE27A), 3),
          );
        }
        oval(0, -14, 74, 20, fill(const Color(0xFFFFF7E8)));
        oval(0, -14, 74, 20, line(const Color(0xFFE0A86A), 3));
        final double hit = active ? math.sin(t * 14) * 8 : 0;
        c.drawLine(
          Offset(-30, -44 + hit),
          const Offset(-8, -18),
          line(const Color(0xFFC98446), 4),
        );
        dot(-30, -44 + hit, 5, fill(const Color(0xFFFFF1C2)));
        c.drawLine(
          Offset(30, -44 - hit),
          const Offset(8, -18),
          line(const Color(0xFFC98446), 4),
        );
        dot(30, -44 - hit, 5, fill(const Color(0xFFFFF1C2)));
      case 'spinning_top':
        shadow(44, 50);
        c.save();
        c.translate(0, 8);
        c.rotate(math.sin(t * 3) * .1);
        final top = Path()
          ..moveTo(0, 34)
          ..lineTo(-36, -6)
          ..quadraticBezierTo(0, -30, 36, -6)
          ..close();
        c.drawPath(
          top,
          sh(
            -36,
            -30,
            72,
            64,
            const Color(0xFFC9B4FF),
            const Color(0xFF8A68D6),
          ),
        );
        final stripe = (t * 4) % 1;
        for (var i = 0; i < 3; i++) {
          final y = -6 + ((i + stripe) % 3) * 12.0;
          final w = 36 * (1 - (y + 6) / 40);
          c.drawLine(
            Offset(-w, y),
            Offset(w, y),
            line(const Color(0xFFFFE27A), 3),
          );
        }
        box(-4, -40, 8, 18, 3, fill(const Color(0xFFFF6F91)));
        c.restore();
      case 'rubber_duck':
        shadow(44, 80);
        final bob = math.sin(t * 2.5) * 3;
        c.save();
        c.translate(0, bob);
        oval(
          4,
          14,
          84,
          44,
          sh(-38, -8, 84, 44, const Color(0xFFFFF1A0), const Color(0xFFF2C230)),
        );
        dot(
          -14,
          -16,
          24,
          sh(
            -38,
            -40,
            48,
            48,
            const Color(0xFFFFF1A0),
            const Color(0xFFF2C230),
          ),
        );
        path(const [
          Offset(-36, -12),
          Offset(-50, -6),
          Offset(-36, -2),
        ], fill(const Color(0xFFFF8A3D)));
        dot(-20, -22, 4.5, fill(const Color(0xFF1E2F45)));
        dot(-21.5, -23.5, 1.5, fill(Colors.white));
        oval(18, 6, 34, 18, fill(const Color(0xFFF7D04A)));
        gloss(-6, -28, 12, 6);
        c.restore();
      case 'toy_train':
        shadow(44, 96);
        box(
          -46,
          -10,
          42,
          34,
          6,
          sh(
            -46,
            -10,
            42,
            34,
            const Color(0xFFFF9F8A),
            const Color(0xFFD9534A),
          ),
        );
        box(
          -44,
          -34,
          26,
          26,
          5,
          sh(
            -44,
            -34,
            26,
            26,
            const Color(0xFFFF9F8A),
            const Color(0xFFD9534A),
          ),
        );
        box(-40, -30, 18, 14, 3, fill(const Color(0xFF9FE3FF)));
        box(-14, -26, 8, 16, 2, fill(const Color(0xFF3B3B48)));
        box(
          2,
          -6,
          42,
          30,
          6,
          sh(2, -6, 42, 30, const Color(0xFF9FE3FF), const Color(0xFF3F9FD6)),
        );
        c.drawLine(
          const Offset(-4, 12),
          const Offset(2, 12),
          line(const Color(0xFF6B6B78), 3),
        );
        for (final x in [-36.0, -14.0, 12.0, 34.0]) {
          dot(x, 26, 9, fill(const Color(0xFF3B3B48)));
          dot(x, 26, 3.5, fill(const Color(0xFFFFD45E)));
        }
        for (var i = 0; i < 3; i++) {
          final ph = (t * .9 + i / 3) % 1;
          dot(
            -10 - ph * 10,
            -32 - ph * 18,
            4 + ph * 4,
            fill(Colors.white.withValues(alpha: .8 * (1 - ph))),
          );
        }
      // ---------- dekorasyon ----------
      case 'fish_painting':
        box(
          -44,
          -36,
          88,
          72,
          6,
          sh(
            -44,
            -36,
            88,
            72,
            const Color(0xFFFFE27A),
            const Color(0xFFD9A030),
          ),
        );
        box(
          -36,
          -28,
          72,
          56,
          3,
          sh(
            -36,
            -28,
            72,
            56,
            const Color(0xFF8FE3F0),
            const Color(0xFF2E8FB8),
          ),
        );
        SeaCreatures.fish(
          c,
          const Offset(-4, -4),
          14,
          const Color(0xFFFF7B70),
          t: 0,
        );
        SeaCreatures.fish(
          c,
          const Offset(20, 12),
          8,
          const Color(0xFFFFD45E),
          t: 1,
        );
        oval(0, 26, 72, 8, fill(const Color(0xFFE8C77E)));
        c.drawPath(
          Path()
            ..moveTo(-28, 26)
            ..quadraticBezierTo(-34, 10, -26, 0),
          line(const Color(0xFF3FAE66), 3),
        );
      case 'aquarium':
        shadow(46, 90);
        box(-46, -36, 92, 70, 8, fill(const Color(0xFF5C8CA0)));
        box(
          -42,
          -32,
          84,
          62,
          5,
          sh(
            -42,
            -32,
            84,
            62,
            const Color(0xFFB8F1FF),
            const Color(0xFF3FA9C9),
          ),
        );
        oval(0, 28, 84, 10, fill(const Color(0xFFE8C77E)));
        c.drawPath(
          Path()
            ..moveTo(-30, 28)
            ..quadraticBezierTo(-38 + math.sin(t * 2) * 4, 6, -28, -10),
          line(const Color(0xFF3FAE66), 4),
        );
        final fx = math.sin(t * .9) * 24;
        SeaCreatures.fish(
          c,
          Offset(fx, -6),
          9,
          const Color(0xFFFF9F43),
          t: t,
          facingLeft: math.cos(t * .9) < 0,
        );
        final fx2 = math.sin(t * .7 + 2) * 20;
        SeaCreatures.fish(
          c,
          Offset(fx2, 12),
          6,
          const Color(0xFFB98CF0),
          t: t,
          facingLeft: math.cos(t * .7 + 2) < 0,
        );
        for (var i = 0; i < 3; i++) {
          final ph = (t * .5 + i / 3) % 1;
          dot(28, 24 - ph * 54, 2.5 + i * .5, line(Colors.white, 1.5));
        }
        gloss(-28, -22, 16, 6);
      case 'flower_vase':
        shadow(44, 50);
        final vase = Path()
          ..moveTo(-12, -4)
          ..lineTo(12, -4)
          ..cubicTo(30, 10, 26, 40, 0, 42)
          ..cubicTo(-26, 40, -30, 10, -12, -4)
          ..close();
        for (final (dx, col) in const [
          (-22.0, Color(0xFFFF6F91)),
          (0.0, Color(0xFFFFD45E)),
          (22.0, Color(0xFFB98CF0)),
        ]) {
          c.drawLine(
            Offset(dx * .3, -2),
            Offset(dx, -28),
            line(const Color(0xFF3FAE66), 3),
          );
          for (var k = 0; k < 5; k++) {
            final a = k / 5 * math.pi * 2;
            dot(dx + math.cos(a) * 7, -32 + math.sin(a) * 7, 6, fill(col));
          }
          dot(dx, -32, 4, fill(const Color(0xFFFFF1C2)));
        }
        c.drawPath(
          vase,
          sh(-28, -4, 56, 46, const Color(0xFF9FE3FF), const Color(0xFF3F9FD6)),
        );
        gloss(-8, 10, 8, 12);
      case 'wall_mirror':
        c.drawPath(
          starPath(Offset.zero, 46, 30, 8),
          sh(
            -46,
            -46,
            92,
            92,
            const Color(0xFFFFE27A),
            const Color(0xFFE09A1F),
          ),
        );
        dot(
          0,
          0,
          28,
          sh(
            -28,
            -28,
            56,
            56,
            const Color(0xFFE6FBFF),
            const Color(0xFF8FC9DE),
          ),
        );
        c.drawLine(
          const Offset(-14, -4),
          const Offset(-4, -16),
          line(Colors.white, 4),
        );
        c.drawLine(
          const Offset(-8, 8),
          const Offset(8, -10),
          line(Colors.white70, 3),
        );
      case 'star_garland':
        final rope = Path()
          ..moveTo(-48, -30)
          ..quadraticBezierTo(0, 10, 48, -30);
        c.drawPath(rope, line(const Color(0xFF8C6A4A), 2.5));
        const cols = [
          Color(0xFFFFD45E),
          Color(0xFFFF6F91),
          Color(0xFF7FE3F0),
          Color(0xFF8BE07A),
          Color(0xFFB98CF0),
        ];
        for (var i = 0; i < 5; i++) {
          final x = -36 + i * 18.0;
          final y = -30 + 40 * (1 - math.pow((x / 48), 2)) * .5 + 6;
          final glow = active || (math.sin(t * 3 + i) > 0);
          if (glow) dot(x, y + 8, 12, fill(cols[i].withValues(alpha: .3)));
          c.drawPath(starPath(Offset(x, y + 8), 10, 4.5, 5), fill(cols[i]));
        }
      case 'trophy':
        shadow(44, 50);
        final gold = sh(
          -30,
          -44,
          60,
          88,
          const Color(0xFFFFF09A),
          const Color(0xFFE09A1F),
        );
        c.drawArc(
          const Rect.fromLTWH(-40, -36, 24, 26),
          math.pi / 2,
          math.pi,
          false,
          line(const Color(0xFFE5A623), 5),
        );
        c.drawArc(
          const Rect.fromLTWH(16, -36, 24, 26),
          -math.pi / 2,
          math.pi,
          false,
          line(const Color(0xFFE5A623), 5),
        );
        final cup = Path()
          ..moveTo(-26, -42)
          ..lineTo(26, -42)
          ..cubicTo(26, -6, 10, 4, 0, 4)
          ..cubicTo(-10, 4, -26, -6, -26, -42)
          ..close();
        c.drawPath(cup, gold);
        box(-5, 2, 10, 18, 2, gold);
        box(-20, 20, 40, 10, 3, gold);
        box(-26, 30, 52, 12, 4, fill(const Color(0xFF8C5A44)));
        c.drawPath(
          starPath(const Offset(0, -22), 10, 4.5, 5),
          fill(const Color(0xFFFFF6C4)),
        );
        paintSparkle(c, const Offset(22, -46), 6);
      case 'globe':
        shadow(44, 50);
        box(-4, 22, 8, 12, 2, fill(const Color(0xFFC98446)));
        oval(0, 38, 40, 10, fill(const Color(0xFFC98446)));
        c.drawArc(
          const Rect.fromLTWH(-38, -42, 76, 76),
          -1.2,
          3.6,
          false,
          line(const Color(0xFFE5A623), 4),
        );
        dot(
          0,
          -4,
          32,
          sh(
            -32,
            -36,
            64,
            64,
            const Color(0xFF8FE3F0),
            const Color(0xFF2E8FB8),
          ),
        );
        c.save();
        c.clipPath(
          Path()
            ..addOval(Rect.fromCircle(center: const Offset(0, -4), radius: 32)),
        );
        final shift = (t * 6) % 64 - 32;
        for (final dx in [shift - 64, shift, shift + 64]) {
          oval(dx - 8, -14, 24, 18, fill(const Color(0xFF6CC46E)));
          oval(dx + 12, 8, 18, 22, fill(const Color(0xFF6CC46E)));
        }
        c.restore();
        gloss(-12, -20, 14, 8);
      case 'treasure_chest':
        shadow(44, 90);
        box(
          -44,
          -4,
          88,
          44,
          6,
          sh(-44, -4, 88, 44, const Color(0xFFC98A52), const Color(0xFF8A5230)),
        );
        final lid = Path()
          ..moveTo(-44, -4)
          ..quadraticBezierTo(0, -50, 44, -4)
          ..close();
        c.drawPath(
          lid,
          sh(
            -44,
            -30,
            88,
            26,
            const Color(0xFFD99A62),
            const Color(0xFF9A6236),
          ),
        );
        for (final x in [-30.0, 24.0]) {
          box(x, -26, 6, 66, 2, fill(const Color(0xFFFFC23D)));
        }
        box(-9, -10, 18, 20, 4, fill(const Color(0xFFFFD45E)));
        dot(0, -2, 3, fill(const Color(0xFF8A5230)));
        for (final (x, y) in const [(-18.0, -14.0), (14.0, -18.0)]) {
          dot(x, y, 4, fill(const Color(0xFFFFF09A)));
        }
        paintSparkle(c, const Offset(30, -30), 7);
      // ---------- kıyafetler ----------
      case 'crown':
        final crown = Path()
          ..moveTo(-40, 24)
          ..lineTo(-44, -20)
          ..lineTo(-22, 0)
          ..lineTo(0, -34)
          ..lineTo(22, 0)
          ..lineTo(44, -20)
          ..lineTo(40, 24)
          ..close();
        c.drawPath(
          crown,
          sh(
            -44,
            -34,
            88,
            58,
            const Color(0xFFFFF09A),
            const Color(0xFFE09A1F),
          ),
        );
        box(-42, 14, 84, 12, 4, fill(const Color(0xFFE5A623)));
        for (final (x, col) in const [
          (-24.0, Color(0xFFFF6F91)),
          (0.0, Color(0xFF7FE3F0)),
          (24.0, Color(0xFF8BE07A)),
        ]) {
          dot(x, 20, 5, fill(col));
        }
        for (final (x, y) in const [
          (-44.0, -22.0),
          (0.0, -36.0),
          (44.0, -22.0),
        ]) {
          dot(x, y, 5.5, fill(const Color(0xFFFF8FA8)));
        }
        gloss(-14, -2, 10, 5);
      case 'party_hat':
        path(
          const [Offset(0, -46), Offset(30, 30), Offset(-30, 30)],
          sh(
            -30,
            -46,
            60,
            76,
            const Color(0xFF9FE3FF),
            const Color(0xFF3F9FD6),
          ),
        );
        c.save();
        c.clipPath(
          Path()
            ..moveTo(0, -46)
            ..lineTo(30, 30)
            ..lineTo(-30, 30)
            ..close(),
        );
        for (var i = 0; i < 4; i++) {
          c.drawLine(
            Offset(-40, -20 + i * 16.0),
            Offset(40, -40 + i * 16.0),
            line(const Color(0xFFFFD45E), 5),
          );
        }
        c.restore();
        dot(0, -46, 8, fill(const Color(0xFFFF6F91)));
        oval(0, 30, 64, 10, fill(const Color(0xFFFF6F91)));
      case 'pirate_hat':
        final hat = Path()
          ..moveTo(-46, 18)
          ..quadraticBezierTo(-36, -36, 0, -34)
          ..quadraticBezierTo(36, -36, 46, 18)
          ..quadraticBezierTo(0, 2, -46, 18)
          ..close();
        c.drawPath(
          hat,
          sh(
            -46,
            -36,
            92,
            54,
            const Color(0xFF4A4A58),
            const Color(0xFF1E1E28),
          ),
        );
        c.drawPath(
          Path()
            ..moveTo(-46, 18)
            ..quadraticBezierTo(0, 2, 46, 18),
          line(const Color(0xFFFFC23D), 4),
        );
        dot(0, -12, 10, fill(Colors.white));
        for (final x in [-4.0, 4.0]) {
          dot(x, -14, 2.5, fill(const Color(0xFF1E1E28)));
        }
        c.drawLine(
          const Offset(-10, 2),
          const Offset(10, -4),
          line(Colors.white, 3),
        );
        c.drawLine(
          const Offset(-10, -4),
          const Offset(10, 2),
          line(Colors.white, 3),
        );
      case 'flower_crown':
        c.drawArc(
          const Rect.fromLTWH(-44, -20, 88, 50),
          math.pi,
          math.pi,
          false,
          line(const Color(0xFF3FAE66), 5),
        );
        const cols = [
          Color(0xFFFF6F91),
          Color(0xFFFFD45E),
          Color(0xFFB98CF0),
          Color(0xFFFF9F43),
          Color(0xFF7FE3F0),
        ];
        for (var i = 0; i < 5; i++) {
          final a = math.pi + (i + .5) / 5 * math.pi;
          final p = Offset(math.cos(a) * 44, 5 + math.sin(a) * 25);
          for (var k = 0; k < 5; k++) {
            final b = k / 5 * math.pi * 2;
            dot(
              p.dx + math.cos(b) * 6,
              p.dy + math.sin(b) * 6,
              5.5,
              fill(cols[i]),
            );
          }
          dot(p.dx, p.dy, 4, fill(const Color(0xFFFFF1C2)));
        }
      case 'beanie':
        final cap = Path()
          ..moveTo(-40, 16)
          ..cubicTo(-42, -40, 42, -40, 40, 16)
          ..close();
        c.drawPath(
          cap,
          sh(
            -42,
            -40,
            84,
            56,
            const Color(0xFFFF9F8A),
            const Color(0xFFD9534A),
          ),
        );
        for (var i = -3; i <= 3; i++) {
          c.drawLine(
            Offset(i * 10.0, 12),
            Offset(i * 9.0, -22 + i.abs() * 3.0),
            line(const Color(0x33000000), 2),
          );
        }
        box(
          -44,
          10,
          88,
          18,
          8,
          sh(-44, 10, 88, 18, const Color(0xFFFFF1C2), const Color(0xFFE8C77E)),
        );
        dot(
          0,
          -36,
          12,
          sh(-12, -48, 24, 24, Colors.white, const Color(0xFFD8E6EE)),
        );
      case 'headphones':
        c.drawArc(
          const Rect.fromLTWH(-40, -44, 80, 80),
          math.pi,
          math.pi,
          false,
          line(const Color(0xFF5C6C7C), 8),
        );
        for (final x in [-40.0, 40.0]) {
          box(
            x - 12,
            -8,
            24,
            34,
            10,
            sh(
              x - 12,
              -8,
              24,
              34,
              const Color(0xFFFF8FA8),
              const Color(0xFFE0457E),
            ),
          );
          box(x - 7, -2, 14, 22, 6, fill(const Color(0xFFFFC2D6)));
        }
      case 'sunglasses':
        c.drawLine(
          const Offset(-10, -6),
          const Offset(10, -6),
          line(const Color(0xFF1E1E28), 4),
        );
        for (final x in [-26.0, 26.0]) {
          box(
            x - 20,
            -16,
            40,
            28,
            12,
            sh(
              x - 20,
              -16,
              40,
              28,
              const Color(0xFF4A5A70),
              const Color(0xFF151A24),
            ),
          );
          c.drawLine(
            Offset(x - 10, -8),
            Offset(x - 2, -12),
            line(Colors.white54, 3),
          );
        }
        c.drawLine(
          const Offset(-46, -8),
          const Offset(-50, -12),
          line(const Color(0xFF1E1E28), 4),
        );
        c.drawLine(
          const Offset(46, -8),
          const Offset(50, -12),
          line(const Color(0xFF1E1E28), 4),
        );
      case 'round_glasses':
        c.drawArc(
          const Rect.fromLTWH(-8, -12, 16, 12),
          math.pi,
          math.pi,
          false,
          line(const Color(0xFFE09A1F), 3.5),
        );
        for (final x in [-24.0, 24.0]) {
          dot(x, -2, 18, fill(const Color(0x339FE3FF)));
          dot(x, -2, 18, line(const Color(0xFFE09A1F), 4));
          c.drawLine(
            Offset(x - 8, -10),
            Offset(x - 2, -14),
            line(Colors.white70, 2.5),
          );
        }
      case 'heart_glasses':
        c.drawLine(
          const Offset(-8, -8),
          const Offset(8, -8),
          line(const Color(0xFFE0457E), 4),
        );
        for (final x in [-26.0, 26.0]) {
          final heart = Path()
            ..moveTo(x, 14)
            ..cubicTo(x - 30, -4, x - 16, -26, x, -12)
            ..cubicTo(x + 16, -26, x + 30, -4, x, 14)
            ..close();
          c.drawPath(
            heart,
            sh(
              x - 22,
              -24,
              44,
              38,
              const Color(0xFFFFA8C8),
              const Color(0xFFE0457E),
            ),
          );
          gloss(x - 8, -10, 8, 4);
        }
      case 'bow_tie':
        path(
          const [Offset(-40, -18), Offset(-4, -2), Offset(-40, 18)],
          sh(
            -40,
            -18,
            36,
            36,
            const Color(0xFFFF8FA8),
            const Color(0xFFD9345E),
          ),
        );
        path(
          const [Offset(40, -18), Offset(4, -2), Offset(40, 18)],
          sh(4, -18, 36, 36, const Color(0xFFFF8FA8), const Color(0xFFD9345E)),
        );
        box(-8, -10, 16, 18, 5, fill(const Color(0xFFB82A50)));
        for (final (x, y) in const [
          (-26.0, -6.0),
          (-24.0, 8.0),
          (26.0, -6.0),
          (24.0, 8.0),
        ]) {
          dot(x, y, 3, fill(Colors.white70));
        }
      case 'scarf':
        final band = Path()
          ..moveTo(-44, -12)
          ..quadraticBezierTo(0, 10, 44, -12)
          ..lineTo(44, 4)
          ..quadraticBezierTo(0, 26, -44, 4)
          ..close();
        c.drawPath(
          band,
          sh(
            -44,
            -12,
            88,
            38,
            const Color(0xFF9FE3FF),
            const Color(0xFF3F9FD6),
          ),
        );
        box(
          14,
          6,
          18,
          38,
          5,
          sh(14, 6, 18, 38, const Color(0xFF9FE3FF), const Color(0xFF3F9FD6)),
        );
        for (var i = 0; i < 3; i++) {
          c.drawLine(
            Offset(14, 14 + i * 10.0),
            Offset(32, 14 + i * 10.0),
            line(const Color(0xFFFF6F91), 4),
          );
        }
        for (final x in [-30.0, -6.0, 18.0]) {
          c.drawLine(
            Offset(x, -8 + (x * x) / 400),
            Offset(x, 8 + (x * x) / 400),
            line(const Color(0xFFFF6F91), 4),
          );
        }
      case 'pearl_necklace':
        for (var i = 0; i < 13; i++) {
          final a = math.pi * .05 + i / 12 * math.pi * .9;
          final p = Offset(math.cos(a) * 40, -14 + math.sin(a) * 30);
          dot(
            p.dx,
            p.dy,
            6,
            sh(
              p.dx - 6,
              p.dy - 6,
              12,
              12,
              Colors.white,
              const Color(0xFFC9BEE6),
            ),
          );
        }
        dot(
          0,
          26,
          10,
          sh(-10, 16, 20, 20, const Color(0xFFFFC2D6), const Color(0xFFE0457E)),
        );
        paintSparkle(c, const Offset(14, 18), 5);
      // ---------- bahçe ----------
      case 'palm_tree':
        shadow(46, 60);
        final trunk = Path()
          ..moveTo(-6, 44)
          ..quadraticBezierTo(-2, 0, 8, -26)
          ..lineTo(16, -24)
          ..quadraticBezierTo(8, 4, 8, 44)
          ..close();
        c.drawPath(
          trunk,
          sh(-6, -26, 22, 70, const Color(0xFFD9A06A), const Color(0xFF9A6236)),
        );
        for (var i = 0; i < 5; i++) {
          c.drawLine(
            Offset(-2 + i * .8, 34 - i * 14.0),
            Offset(10 + i * 1.6, 32 - i * 14.0),
            line(const Color(0x558A5230), 2),
          );
        }
        final sway = math.sin(t * 1.5) * .08;
        c.save();
        c.translate(12, -26);
        c.rotate(sway);
        for (var i = 0; i < 6; i++) {
          final a = -math.pi / 2 + (i - 2.5) * .55;
          final tip = Offset(math.cos(a) * 42, math.sin(a) * 30 + 14);
          final leaf = Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(tip.dx * .5, tip.dy * .5 - 14, tip.dx, tip.dy)
            ..quadraticBezierTo(tip.dx * .5, tip.dy * .5 + 2, 0, 0)
            ..close();
          c.drawPath(
            leaf,
            fill(i.isEven ? const Color(0xFF3FAE66) : const Color(0xFF6CC46E)),
          );
        }
        dot(-4, 4, 5, fill(const Color(0xFF8A5230)));
        dot(5, 6, 5, fill(const Color(0xFF8A5230)));
        c.restore();
      case 'flower_bed':
        shadow(40, 96);
        box(
          -46,
          10,
          92,
          30,
          10,
          sh(-46, 10, 92, 30, const Color(0xFFC98A52), const Color(0xFF8A5230)),
        );
        oval(0, 12, 88, 14, fill(const Color(0xFF6B4A2A)));
        const cols = [
          Color(0xFFFF6F91),
          Color(0xFFFFD45E),
          Color(0xFFB98CF0),
          Color(0xFFFF9F43),
          Color(0xFF7FE3F0),
        ];
        for (var i = 0; i < 5; i++) {
          final x = -36 + i * 18.0;
          final h = 22.0 + (i % 2) * 10;
          final sway = math.sin(t * 2 + i) * 3;
          c.drawLine(
            Offset(x, 12),
            Offset(x + sway, 12 - h),
            line(const Color(0xFF3FAE66), 3),
          );
          oval(x - 5, 4, 10, 5, fill(const Color(0xFF6CC46E)));
          for (var k = 0; k < 5; k++) {
            final b = k / 5 * math.pi * 2;
            dot(
              x + sway + math.cos(b) * 6,
              12 - h + math.sin(b) * 6,
              5,
              fill(cols[i]),
            );
          }
          dot(x + sway, 12 - h, 3.5, fill(const Color(0xFFFFF1C2)));
        }
      case 'garden_bench':
        shadow(44, 96);
        for (var i = 0; i < 3; i++) {
          box(
            -46,
            -30 + i * 11.0,
            92,
            8,
            4,
            sh(
              -46,
              -30,
              92,
              8,
              const Color(0xFF8FE3C8),
              const Color(0xFF3FAE86),
            ),
          );
        }
        box(
          -48,
          4,
          96,
          12,
          5,
          sh(-48, 4, 96, 12, const Color(0xFF8FE3C8), const Color(0xFF3FAE86)),
        );
        for (final x in [-40.0, 34.0]) {
          box(x, -32, 6, 76, 3, fill(const Color(0xFF4A5A6A)));
        }
      case 'fountain':
        shadow(46, 96);
        oval(
          0,
          30,
          96,
          26,
          sh(-48, 17, 96, 26, const Color(0xFFDCE7EE), const Color(0xFF9FB3C0)),
        );
        oval(0, 26, 82, 16, fill(const Color(0xFF7FD6F0)));
        box(-6, -8, 12, 34, 4, fill(const Color(0xFFB4C6D2)));
        oval(
          0,
          -10,
          44,
          12,
          sh(
            -22,
            -16,
            44,
            12,
            const Color(0xFFDCE7EE),
            const Color(0xFF9FB3C0),
          ),
        );
        for (var i = 0; i < 10; i++) {
          final ph = (t * .9 + i / 10) % 1;
          final side = i.isEven ? 1 : -1;
          final x = side * ph * 34;
          final y = -16 - math.sin(ph * math.pi) * 30 + ph * 36;
          dot(
            x,
            y,
            3.5,
            fill(const Color(0xFF9BE7FF).withValues(alpha: 1 - ph * .5)),
          );
        }
        dot(0, -22, 5, fill(const Color(0xFF9BE7FF)));
      case 'swing':
        shadow(46, 96);
        final frame = line(const Color(0xFFC98446), 6);
        c.drawLine(const Offset(-44, 44), const Offset(-34, -42), frame);
        c.drawLine(const Offset(44, 44), const Offset(34, -42), frame);
        c.drawLine(const Offset(-40, -42), const Offset(40, -42), frame);
        final a = math.sin(t * 2) * .35;
        c.save();
        c.translate(0, -42);
        c.rotate(a);
        c.drawLine(
          const Offset(-14, 0),
          const Offset(-14, 54),
          line(const Color(0xFF8A8A96), 2.5),
        );
        c.drawLine(
          const Offset(14, 0),
          const Offset(14, 54),
          line(const Color(0xFF8A8A96), 2.5),
        );
        box(-20, 52, 40, 8, 3, fill(const Color(0xFFFF6F91)));
        c.restore();
      case 'mailbox':
        shadow(46, 50);
        box(-4, 0, 8, 44, 2, fill(const Color(0xFFC98446)));
        final mb = Path()
          ..moveTo(-30, 2)
          ..lineTo(-30, -18)
          ..quadraticBezierTo(-30, -38, -10, -38)
          ..lineTo(10, -38)
          ..quadraticBezierTo(30, -38, 30, -18)
          ..lineTo(30, 2)
          ..close();
        c.drawPath(
          mb,
          sh(
            -30,
            -38,
            60,
            40,
            const Color(0xFF9FE3FF),
            const Color(0xFF3F9FD6),
          ),
        );
        box(-22, -14, 20, 4, 2, fill(const Color(0xFF2E6F9E)));
        c.drawLine(
          const Offset(26, -22),
          const Offset(26, -46),
          line(const Color(0xFF8A8A96), 3),
        );
        path(const [
          Offset(26, -46),
          Offset(42, -40),
          Offset(26, -34),
        ], fill(const Color(0xFFFF6F91)));
        box(-18, -46, 22, 12, 2, fill(Colors.white));
      case 'watering_can':
        shadow(42, 84);
        box(
          -30,
          -14,
          50,
          46,
          12,
          sh(
            -30,
            -14,
            50,
            46,
            const Color(0xFF8BE07A),
            const Color(0xFF3FAE66),
          ),
        );
        c.drawArc(
          const Rect.fromLTWH(-22, -36, 34, 36),
          math.pi,
          math.pi,
          false,
          line(const Color(0xFF3FAE66), 6),
        );
        c.drawLine(
          const Offset(18, 18),
          const Offset(44, -10),
          line(const Color(0xFF3FAE66), 7),
        );
        oval(46, -12, 12, 16, fill(const Color(0xFF2E8F55)));
        for (var i = 0; i < 4; i++) {
          final ph = (t + i / 4) % 1;
          dot(
            50 + ph * 4,
            -6 + ph * 30,
            2.5,
            fill(const Color(0xFF9BE7FF).withValues(alpha: 1 - ph)),
          );
        }
        SeaCreatures.starfish(
          c,
          const Offset(-6, 10),
          9,
          const Color(0xFFFFD45E),
        );
      case 'mushroom':
        shadow(44, 60);
        box(
          -12,
          0,
          24,
          40,
          8,
          sh(-12, 0, 24, 40, const Color(0xFFFFF7E8), const Color(0xFFE8D8C0)),
        );
        final glow = .3 + (math.sin(t * 2) + 1) * .15;
        oval(0, -10, 96, 60, fill(Color.fromRGBO(255, 230, 140, glow)));
        final cap = Path()
          ..moveTo(-42, 4)
          ..cubicTo(-46, -46, 46, -46, 42, 4)
          ..close();
        c.drawPath(
          cap,
          sh(
            -46,
            -40,
            92,
            44,
            const Color(0xFFFF9F8A),
            const Color(0xFFD9345E),
          ),
        );
        for (final (x, y, r) in const [
          (-20.0, -16.0, 7.0),
          (6.0, -26.0, 6.0),
          (24.0, -8.0, 5.0),
          (-4.0, -6.0, 4.0),
        ]) {
          dot(x, y, r, fill(Colors.white));
        }
        box(-6, 16, 12, 14, 6, fill(const Color(0xFFFFE27A)));
      case 'picket_fence':
        shadow(44, 96);
        box(-48, -4, 96, 8, 3, fill(const Color(0xFFE8D8C0)));
        box(-48, 20, 96, 8, 3, fill(const Color(0xFFE8D8C0)));
        for (var i = 0; i < 5; i++) {
          final x = -44 + i * 20.0;
          path([
            Offset(x, 40),
            Offset(x, -24),
            Offset(x + 7, -34),
            Offset(x + 14, -24),
            Offset(x + 14, 40),
          ], sh(x, -34, 14, 74, Colors.white, const Color(0xFFD8CCB8)));
        }
      case 'sandcastle':
        shadow(44, 96);
        final sand = sh(
          -46,
          -40,
          92,
          84,
          const Color(0xFFFFE7A3),
          const Color(0xFFD9A85A),
        );
        box(-46, 6, 92, 36, 4, sand);
        box(-40, -24, 24, 34, 3, sand);
        box(16, -24, 24, 34, 3, sand);
        box(-14, -36, 28, 44, 3, sand);
        for (final (x, w) in const [
          (-40.0, 24.0),
          (16.0, 24.0),
          (-14.0, 28.0),
        ]) {
          final top = x == -14.0 ? -36.0 : -24.0;
          for (var k = 0; k < 3; k++) {
            box(x + k * w / 3 + 1, top - 6, w / 3 - 2, 7, 1, sand);
          }
        }
        box(-7, 20, 14, 22, 7, fill(const Color(0xFF9A6236)));
        c.drawLine(
          const Offset(0, -42),
          const Offset(0, -56),
          line(const Color(0xFF8C6A4A), 2),
        );
        path(const [
          Offset(0, -56),
          Offset(14, -52),
          Offset(0, -48),
        ], fill(const Color(0xFFFF6F91)));
        SeaCreatures.starfish(
          c,
          const Offset(30, 28),
          8,
          const Color(0xFFFF9F43),
        );
      case 'garden_lamp':
        shadow(46, 40);
        box(-3, -10, 6, 54, 2, fill(const Color(0xFF4A5A6A)));
        oval(0, 42, 26, 8, fill(const Color(0xFF4A5A6A)));
        final glow = .35 + (math.sin(t * 2.5) + 1) * .12;
        dot(0, -26, 30, fill(Color.fromRGBO(255, 236, 150, glow)));
        box(-14, -40, 28, 30, 6, fill(const Color(0xFF4A5A6A)));
        box(-10, -36, 20, 22, 4, fill(const Color(0xFFFFF1A8)));
        path(const [
          Offset(-18, -40),
          Offset(0, -54),
          Offset(18, -40),
        ], fill(const Color(0xFF2E3A46)));
      default:
        // Bilinmeyen kimlik: nötr bir hediye kutusu.
        box(
          -34,
          -20,
          68,
          56,
          8,
          sh(
            -34,
            -20,
            68,
            56,
            const Color(0xFFFFC2D6),
            const Color(0xFFE0457E),
          ),
        );
        box(-6, -20, 12, 56, 2, fill(const Color(0xFFFFE27A)));
        box(-38, -30, 76, 14, 5, fill(const Color(0xFFFF8FA8)));
    }
  }

  void _notes() {
    for (var i = 0; i < 3; i++) {
      final ph = (t * .6 + i / 3) % 1;
      final p = Offset(30 + math.sin(ph * 6 + i) * 8, -30 - ph * 30);
      final col = [
        const Color(0xFFFF6F91),
        const Color(0xFF5C9DFF),
        const Color(0xFFFFC23D),
      ][i].withValues(alpha: 1 - ph);
      oval(p.dx, p.dy, 9, 7, fill(col));
      c.drawLine(
        p + const Offset(4, 0),
        p + const Offset(4, -14),
        line(col, 2),
      );
    }
  }

  /// Televizyonda oynayan çevrimdışı, özgün kısa çizgi film: Ahto'nun
  /// arkadaşları sırayla ekranda yüzer, el sallar ve baloncuk üfler.
  void _tvShow() {
    c.save();
    c.clipRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-38, -31, 76, 50),
        const Radius.circular(8),
      ),
    );
    final scene = (t / 4).floor() % 3;
    final local = t % 4;
    final bg = [
      const Color(0xFF6FD3F0),
      const Color(0xFFFFC8A0),
      const Color(0xFFB9A8F5),
    ][scene];
    c.drawRect(
      const Rect.fromLTWH(-38, -31, 76, 50),
      shaded(
        const Rect.fromLTWH(-38, -31, 76, 50),
        Color.lerp(bg, Colors.white, .4)!,
        bg,
      ),
    );
    oval(0, 20, 90, 16, fill(const Color(0xFFFFE7A3)));
    final x = -50 + local / 4 * 100;
    switch (scene) {
      case 0:
        SeaCreatures.fish(
          c,
          Offset(x, -6 + math.sin(t * 3) * 4),
          10,
          const Color(0xFFFF9F43),
          t: t,
          facingLeft: false,
        );
        SeaCreatures.fish(
          c,
          Offset(x - 22, 4),
          6,
          const Color(0xFFFF6F91),
          t: t + 1,
          facingLeft: false,
        );
      case 1:
        SeaCreatures.crab(
          c,
          Offset(x * .6, 6),
          10,
          const Color(0xFFFF7B70),
          t: t,
          happy: true,
        );
      default:
        SeaCreatures.jelly(
          c,
          Offset(-10 + math.sin(t) * 16, -4 - math.sin(t * 2).abs() * 6),
          11,
          const Color(0xFFB98CF0),
          t: t,
          happy: true,
        );
    }
    for (var i = 0; i < 4; i++) {
      final ph = (t * .5 + i / 4) % 1;
      dot(-30 + i * 18.0, 14 - ph * 46, 2.5, line(Colors.white, 1.2));
    }
    c.restore();
  }
}
