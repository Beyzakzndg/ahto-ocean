import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/shop_catalog.dart';
import 'shop_item_art.dart';

/// Ahto'nun ruh hali; her biri farklı bir hareket döngüsü kullanır.
enum AhtoMood {
  /// Yavaş, sakin süzülme.
  idle,

  /// İleri geri kayarak yüzme ve hafif yatma.
  swim,

  /// Mutlu zıplama ve esneme.
  happy,

  /// Dönerek, zıplayarak, kalp ve parıltılarla kutlama.
  celebrate,
}

class AhtoCharacter extends StatefulWidget {
  const AhtoCharacter({
    super.key,
    this.size = 260,
    this.heroTag,
    this.mood = AhtoMood.idle,
    this.flip = false,
    this.outfit = const {},
  });

  final double size;
  final String? heroTag;
  final AhtoMood mood;

  /// Ahto'yu yatay çevirir (sola bakma).
  final bool flip;

  /// Giyilen kıyafetler (yer → eşya kimliği); Ahto ile birlikte hareket eder.
  final Map<ClothingSlot, String> outfit;

  static const assetPath = 'assets/characters/ahto.png';

  @override
  State<AhtoCharacter> createState() => _AhtoCharacterState();
}

class _AhtoCharacterState extends State<AhtoCharacter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  Duration get _period => switch (widget.mood) {
    AhtoMood.idle => const Duration(milliseconds: 2600),
    AhtoMood.swim => const Duration(milliseconds: 1500),
    AhtoMood.happy => const Duration(milliseconds: 900),
    AhtoMood.celebrate => const Duration(milliseconds: 1400),
  };

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _period)..repeat();
  }

  @override
  void didUpdateWidget(covariant AhtoCharacter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood) {
      _controller
        ..duration = _period
        ..repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget image = Image.asset(
      AhtoCharacter.assetPath,
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder: (context, error, stackTrace) => SizedBox(
        width: widget.size,
        height: widget.size,
        child: Center(
          child: Container(
            width: widget.size * .62,
            height: widget.size * .62,
            decoration: const BoxDecoration(
              color: Color(0xFFFF8B32),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
    if (widget.outfit.isNotEmpty) {
      image = Stack(
        clipBehavior: Clip.none,
        children: [
          image,
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _OutfitPainter(widget.outfit)),
            ),
          ),
        ],
      );
    }
    if (widget.flip) {
      image = Transform.flip(flipX: true, child: image);
    }
    final child = widget.heroTag == null
        ? image
        : Hero(tag: widget.heroTag!, child: image);
    return AnimatedBuilder(
      animation: _controller,
      child: child,
      builder: (context, child) {
        final t = _controller.value;
        final wave = math.sin(t * math.pi * 2);
        final s = widget.size;
        switch (widget.mood) {
          case AhtoMood.idle:
            return Transform.translate(
              offset: Offset(0, wave * s * .03),
              child: Transform.rotate(angle: wave * .018, child: child),
            );
          case AhtoMood.swim:
            final dir = widget.flip ? -1 : 1;
            return Transform.translate(
              offset: Offset(
                wave * s * .05,
                math.cos(t * math.pi * 4) * s * .025,
              ),
              child: Transform.rotate(
                angle: dir * (.08 + wave * .05),
                child: Transform.scale(
                  scaleX: 1 + math.sin(t * math.pi * 4) * .04,
                  scaleY: 1 - math.sin(t * math.pi * 4) * .04,
                  child: child,
                ),
              ),
            );
          case AhtoMood.happy:
            final hop = math.sin(t * math.pi).abs();
            return Transform.translate(
              offset: Offset(0, -hop * s * .09),
              child: Transform.scale(
                scaleX: 1 + (1 - hop) * .06,
                scaleY: 1 - (1 - hop) * .06 + hop * .03,
                alignment: Alignment.bottomCenter,
                child: child,
              ),
            );
          case AhtoMood.celebrate:
            final hop = math.sin(t * math.pi * 2).abs();
            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: Offset(0, -hop * s * .12),
                  child: Transform.rotate(
                    angle: math.sin(t * math.pi * 2) * .16,
                    child: Transform.scale(scale: 1 + hop * .06, child: child),
                  ),
                ),
                IgnorePointer(
                  child: CustomPaint(
                    size: Size(s, s),
                    painter: _CheerPainter(t),
                  ),
                ),
              ],
            );
        }
      },
    );
  }
}

/// Kutlarken Ahto'nun etrafında yükselen kalpler ve parıltılar.
class _CheerPainter extends CustomPainter {
  const _CheerPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    const colors = [
      Color(0xFFFF6F91),
      Color(0xFFFFD45E),
      Color(0xFF7FE3F0),
      Color(0xFFFF9F43),
    ];
    for (var i = 0; i < 8; i++) {
      final phase = (t + i / 8) % 1;
      final angle = i / 8 * math.pi * 2;
      final x = size.width / 2 + math.cos(angle) * s * (.36 + phase * .14);
      final y = size.height * .55 - phase * s * .55 + math.sin(angle) * s * .1;
      final opacity = (1 - phase).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: opacity);
      final r = s * (.03 + (i % 3) * .008);
      if (i.isEven) {
        _heart(canvas, Offset(x, y), r, paint);
      } else {
        _star(canvas, Offset(x, y), r * 1.2, paint);
      }
    }
  }

  void _heart(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path()
      ..moveTo(c.dx, c.dy + r)
      ..cubicTo(
        c.dx - r * 2,
        c.dy - r * .2,
        c.dx - r,
        c.dy - r * 1.6,
        c.dx,
        c.dy - r * .5,
      )
      ..cubicTo(
        c.dx + r,
        c.dy - r * 1.6,
        c.dx + r * 2,
        c.dy - r * .2,
        c.dx,
        c.dy + r,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  void _star(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final rad = i.isEven ? r : r * .3;
      final a = -math.pi / 2 + i * math.pi / 4;
      final p = c + Offset(math.cos(a), math.sin(a)) * rad;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path..close(), paint);
  }

  @override
  bool shouldRepaint(covariant _CheerPainter oldDelegate) => oldDelegate.t != t;
}

/// Kıyafetleri Ahto görselindeki kafa, göz ve boyun noktalarına çizer.
/// Noktalar ahto.png (1233×1155) üzerinde ölçülmüştür.
class _OutfitPainter extends CustomPainter {
  const _OutfitPainter(this.outfit);

  final Map<ClothingSlot, String> outfit;

  // (x, y, genişlik, açı) — görsele göre normalize.
  static const _anchors = {
    ClothingSlot.neck: (.47, .53, .30, 0.0),
    ClothingSlot.eyes: (.475, .35, .40, -.04),
    ClothingSlot.head: (.42, .07, .44, -.14),
  };

  @override
  void paint(Canvas canvas, Size size) {
    const aspect = 1233 / 1155;
    final w = size.width;
    final h = w / aspect;
    final top = (size.height - h) / 2;
    // Boyun → göz → kafa sırasıyla: şapka en üstte kalsın.
    for (final slot in [
      ClothingSlot.neck,
      ClothingSlot.eyes,
      ClothingSlot.head,
    ]) {
      final id = outfit[slot];
      if (id == null) continue;
      final a = _anchors[slot]!;
      final box = w * a.$3;
      canvas.save();
      canvas.translate(w * a.$1, top + h * a.$2);
      canvas.rotate(a.$4);
      canvas.translate(-box / 2, -box / 2);
      ShopItemPainter(id).paint(canvas, Size.square(box));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _OutfitPainter oldDelegate) =>
      oldDelegate.outfit != outfit;
}
