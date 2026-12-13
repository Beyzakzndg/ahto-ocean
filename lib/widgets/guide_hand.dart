import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Okuma bilmeyen çocuk için konuşmasız yönlendirme: hareketli bir el,
/// iz okları ve dokunma halkaları. Ekranın tamamını kaplayan bir katmana
/// konur (dokunmaları engellemez).
enum GuideGesture { tap, drag, rub }

class GuideHand extends StatefulWidget {
  const GuideHand.tap({super.key, required this.at, this.visible = true})
    : gesture = GuideGesture.tap,
      to = null,
      width = 0;

  const GuideHand.drag({
    super.key,
    required Offset from,
    required Offset this.to,
    this.visible = true,
  }) : gesture = GuideGesture.drag,
       at = from,
       width = 0;

  /// [at] çevresinde sağa sola ovalama.
  const GuideHand.rub({
    super.key,
    required this.at,
    this.width = 120,
    this.visible = true,
  }) : gesture = GuideGesture.rub,
       to = null;

  final GuideGesture gesture;
  final Offset at;
  final Offset? to;
  final double width;
  final bool visible;

  @override
  State<GuideHand> createState() => _GuideHandState();
}

class _GuideHandState extends State<GuideHand>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: widget.visible ? 1 : 0,
        duration: const Duration(milliseconds: 300),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            size: Size.infinite,
            painter: _GuidePainter(
              gesture: widget.gesture,
              at: widget.at,
              to: widget.to,
              width: widget.width,
              t: _c.value,
            ),
          ),
        ),
      ),
    );
  }
}

class _GuidePainter extends CustomPainter {
  _GuidePainter({
    required this.gesture,
    required this.at,
    required this.to,
    required this.width,
    required this.t,
  });

  final GuideGesture gesture;
  final Offset at;
  final Offset? to;
  final double width;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    switch (gesture) {
      case GuideGesture.tap:
        final press = t < .35 ? t / .35 : (t < .5 ? 1 - (t - .35) / .15 : 0.0);
        _rings(canvas, at, t);
        paintGuideHand(canvas, at, press: press);
      case GuideGesture.drag:
        final end = to!;
        // 0–.12 bas, .12–.75 taşı, .75–1 bırak ve kaybol
        final k = ((t - .12) / .63).clamp(0.0, 1.0);
        final e = Curves.easeInOut.transform(k);
        final ctrl = Offset.lerp(at, end, .5)! + const Offset(0, -60);
        final p = _bezier(at, ctrl, end, e);
        _trail(canvas, at, ctrl, end);
        _arrowHead(canvas, at, ctrl, end);
        if (t > .75) _rings(canvas, end, (t - .75) / .25);
        final fade = t > .88 ? 1 - (t - .88) / .12 : 1.0;
        _glowSpot(canvas, at, .6);
        paintGuideHand(
          canvas,
          p,
          press: t < .12 ? t / .12 : (t > .75 ? 0 : 1),
          opacity: fade,
        );
      case GuideGesture.rub:
        final x = math.sin(t * math.pi * 4) * width / 2;
        final p = at + Offset(x, math.cos(t * math.pi * 8) * 6);
        final arrow = Paint()
          ..color = Colors.white.withValues(alpha: .85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round;
        final y = at.dy + 46;
        canvas.drawLine(
          Offset(at.dx - width / 2, y),
          Offset(at.dx + width / 2, y),
          arrow,
        );
        for (final dir in [-1.0, 1.0]) {
          final tip = Offset(at.dx + dir * width / 2, y);
          canvas.drawLine(tip, tip + Offset(-dir * 14, -10), arrow);
          canvas.drawLine(tip, tip + Offset(-dir * 14, 10), arrow);
        }
        paintGuideHand(canvas, p, press: 1);
    }
  }

  Offset _bezier(Offset a, Offset c, Offset b, double t) {
    final u = 1 - t;
    return a * (u * u) + c * (2 * u * t) + b * (t * t);
  }

  void _trail(Canvas canvas, Offset a, Offset c, Offset b) {
    final dot = Paint()..color = const Color(0xFFFFD34C);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = Colors.white;
    for (var i = 1; i < 14; i++) {
      final k = i / 14;
      final phase = (k - t) % 1;
      final p = _bezier(a, c, b, k);
      final r = 4.5 + phase * 3.5;
      canvas.drawCircle(p, r, dot);
      canvas.drawCircle(p, r, ring);
    }
  }

  void _arrowHead(Canvas canvas, Offset a, Offset c, Offset b) {
    final dir = b - _bezier(a, c, b, .88);
    final d = dir / (dir.distance == 0 ? 1 : dir.distance);
    final n = Offset(-d.dy, d.dx);
    final tip = b - d * 26;
    final path = Path()
      ..moveTo(tip.dx + d.dx * 22, tip.dy + d.dy * 22)
      ..lineTo(tip.dx + n.dx * 14, tip.dy + n.dy * 14)
      ..lineTo(tip.dx - n.dx * 14, tip.dy - n.dy * 14)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFD34C));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white,
    );
  }

  void _rings(Canvas canvas, Offset c, double k) {
    for (var i = 0; i < 2; i++) {
      final ph = (k + i * .5) % 1;
      canvas.drawCircle(
        c,
        18 + ph * 42,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * (1 - ph)
          ..color = const Color(0xFFFFF3A6).withValues(alpha: 1 - ph),
      );
    }
  }

  void _glowSpot(Canvas canvas, Offset c, double a) {
    canvas.drawCircle(
      c,
      40,
      Paint()
        ..color = const Color(0xFFFFF3A6).withValues(alpha: .35 * a)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
  }

  @override
  bool shouldRepaint(covariant _GuidePainter old) => true;
}

/// İşaret parmağıyla gösteren sevimli el. [tip] parmak ucunun konumudur.
void paintGuideHand(
  Canvas canvas,
  Offset tip, {
  double press = 0,
  double opacity = 1,
  double scale = 1.25,
}) {
  canvas.save();
  canvas.translate(tip.dx, tip.dy);
  canvas.scale(scale * (1 - press * .08));
  canvas.rotate(-.35);
  final skin = const Color(0xFFFFD2A8).withValues(alpha: opacity);
  final shade = const Color(0xFFE9A97C).withValues(alpha: opacity);
  final line = const Color(0xFF7A4A2E).withValues(alpha: opacity);
  // Gölge
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(-20, 36, 58, 56),
      const Radius.circular(22),
    ).shift(const Offset(6, 8)),
    Paint()..color = Color.fromRGBO(0, 30, 60, .25 * opacity),
  );
  final hand = Path()
    // işaret parmağı
    ..addRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-9, 0, 20, 56),
        const Radius.circular(10),
      ),
    )
    // avuç
    ..addRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-20, 36, 58, 56),
        const Radius.circular(22),
      ),
    );
  // kıvrık parmaklar
  for (var i = 0; i < 3; i++) {
    hand.addOval(Rect.fromLTWH(10 + i * 9.5, 30 + i * 2.0, 17, 24));
  }
  // başparmak
  hand.addRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(-30, 50, 22, 15),
      const Radius.circular(8),
    ),
  );
  canvas.drawPath(
    hand,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [skin, shade],
      ).createShader(const Rect.fromLTWH(-30, 0, 70, 92)),
  );
  canvas.drawPath(
    hand,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = line,
  );
  // tırnak parlaması
  canvas.drawOval(
    const Rect.fromLTWH(-4, 4, 10, 9),
    Paint()..color = Color.fromRGBO(255, 255, 255, .7 * opacity),
  );
  // kol bandı
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(-16, 86, 50, 16),
      const Radius.circular(6),
    ),
    Paint()..color = const Color(0xFF4FB6E8).withValues(alpha: opacity),
  );
  canvas.restore();
}

/// Bulunduğu kutunun içinde (varsayılan ortada) dokunan el.
class GuideTapOverlay extends StatelessWidget {
  const GuideTapOverlay({
    super.key,
    this.alignment = Alignment.center,
    this.visible = true,
  });

  final Alignment alignment;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) =>
          GuideHand.tap(at: alignment.alongSize(c.biggest), visible: visible),
    );
  }
}
