import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../app/ocean_theme.dart';

class OceanBackdrop extends StatefulWidget {
  const OceanBackdrop({
    super.key,
    this.child,
    this.depth = 0,
    this.backgroundImage,
    this.softenImage = false,
  });

  /// Okyanus resif görseli. Verildiğinde çizilen zemin yerine bu görsel
  /// kullanılır; ışık huzmeleri ve baloncuklar üstünde canlı kalır.
  static const reefImage = 'assets/backgrounds/coral_reef.jpg';

  final Widget? child;
  final double depth;
  final String? backgroundImage;

  /// Görseli bulanıklaştırıp koyulaştırır; üzerinde kart ve yazı olan
  /// ekranlarda (harita, koleksiyon) arka planın dikkati dağıtmaması için.
  final bool softenImage;

  @override
  State<OceanBackdrop> createState() => _OceanBackdropState();
}

class _OceanBackdropState extends State<OceanBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = widget.backgroundImage;
    final animated = AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => CustomPaint(
        painter: _OceanPainter(
          _controller.value,
          widget.depth,
          overlayOnly: image != null,
        ),
        child: child,
      ),
      child: widget.child,
    );
    if (image == null) return animated;
    if (widget.softenImage) {
      return Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFF087A9E)),
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
            child: Image.asset(
              image,
              fit: BoxFit.cover,
              color: const Color(0x8A0A5F8C),
              colorBlendMode: BlendMode.srcATop,
              errorBuilder: (context, error, stackTrace) =>
                  const SizedBox.shrink(),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x55034A73),
                  Color(0x22034A73),
                  Color(0x88023A5C),
                ],
              ),
            ),
          ),
          animated,
        ],
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF087A9E),
        image: DecorationImage(
          image: AssetImage(image),
          fit: BoxFit.cover,
          // Kartların ve yazıların okunması için hafif derin su tonu.
          colorFilter: const ColorFilter.mode(
            Color(0x40064B77),
            BlendMode.srcATop,
          ),
          onError: (error, stackTrace) {},
        ),
      ),
      child: animated,
    );
  }
}

class _OceanPainter extends CustomPainter {
  const _OceanPainter(this.time, this.depth, {this.overlayOnly = false});

  final double time;
  final double depth;
  final bool overlayOnly;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (overlayOnly) {
      _paintRays(canvas, size);
      _paintBubbles(canvas, size);
      return;
    }
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF22BAD0), Color(0xFF087A9E), Color(0xFF064B77)],
          stops: [0, .48, 1],
        ).createShader(rect),
    );

    _paintRays(canvas, size);
    _paintDistantReef(canvas, size);
    _paintSand(canvas, size);
    _paintPlants(canvas, size);
    _paintFish(canvas, size);
    _paintBubbles(canvas, size);
  }

  void _paintRays(Canvas canvas, Size size) {
    final rayPaint = Paint()..color = Colors.white.withValues(alpha: .065);
    for (var i = 0; i < 6; i++) {
      final start = size.width * (i / 5) - 90;
      canvas.drawPath(
        Path()
          ..moveTo(start, 0)
          ..lineTo(start + 56, 0)
          ..lineTo(
            start + 220 + math.sin(time * math.pi * 2 + i) * 35,
            size.height * .82,
          )
          ..lineTo(start + 70, size.height * .82)
          ..close(),
        rayPaint,
      );
    }
  }

  void _paintDistantReef(Canvas canvas, Size size) {
    final path = Path()..moveTo(0, size.height * .65);
    for (var x = 0.0; x <= size.width; x += 45) {
      final y = size.height * (.64 + .06 * math.sin(x * .013 + depth));
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()..color = const Color(0xFF075F78).withValues(alpha: .5),
    );
  }

  void _paintSand(Canvas canvas, Size size) {
    final path = Path()..moveTo(0, size.height * .87);
    for (var x = 0.0; x <= size.width; x += 40) {
      path.lineTo(x, size.height * .88 + math.sin(x * .018) * 8);
    }
    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFE8C77D));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..color = const Color(0xFFFFE9A8).withValues(alpha: .55),
    );
  }

  void _paintPlants(Canvas canvas, Size size) {
    for (var i = 0; i < 12; i++) {
      final x = size.width * (i + .35) / 12;
      final sway = math.sin(time * math.pi * 2 + i * .8) * 9;
      final base = Offset(x, size.height * .91);
      final height = 35.0 + (i % 4) * 13;
      final plant = Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(
          base.dx - 14,
          base.dy - height * .5,
          base.dx + sway,
          base.dy - height,
        );
      canvas.drawPath(
        plant,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 10
          ..color = i.isEven
              ? const Color(0xFF38B878)
              : const Color(0xFF9BDD65),
      );
      if (i % 3 == 0) {
        canvas.drawCircle(
          Offset(base.dx + 15, base.dy - 6),
          17,
          Paint()
            ..color = i.isEven ? OceanColors.coral : const Color(0xFFB778DA),
        );
      }
    }
  }

  void _paintFish(Canvas canvas, Size size) {
    for (var i = 0; i < 5; i++) {
      final loop = (time + i * .21) % 1;
      final x = size.width + 50 - loop * (size.width + 120);
      final y = size.height * (.18 + i * .115) + math.sin(time * 8 + i) * 9;
      final color = [
        const Color(0xFFFFD662),
        const Color(0xFFFF8C7A),
        const Color(0xFF82E3DA),
      ][i % 3];
      canvas.save();
      canvas.translate(x, y);
      canvas.drawOval(
        const Rect.fromLTWH(-16, -8, 32, 16),
        Paint()..color = color,
      );
      canvas.drawPath(
        Path()
          ..moveTo(15, 0)
          ..lineTo(27, -10)
          ..lineTo(27, 10)
          ..close(),
        Paint()..color = color.withValues(alpha: .9),
      );
      canvas.drawCircle(
        const Offset(-7, -2),
        1.8,
        Paint()..color = OceanColors.ink,
      );
      canvas.restore();
    }
  }

  void _paintBubbles(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white.withValues(alpha: .32);
    for (var i = 0; i < 18; i++) {
      final phase = (time * (1 + i % 3) * .42 + i * .137) % 1;
      final x = (i * 73.0 + math.sin(time * 7 + i) * 13) % size.width;
      final y = size.height * (1.02 - phase);
      final radius = 3.0 + (i % 5) * 1.8;
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _OceanPainter oldDelegate) =>
      oldDelegate.time != time || oldDelegate.overlayOnly != overlayOnly;
}
