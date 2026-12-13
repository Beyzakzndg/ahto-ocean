import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import '../../../services/audio_service.dart';

import '../../../app/ocean_theme.dart';
import '../../../models/ocean_region.dart';
import '../../../services/game_services.dart';
import '../../../widgets/completion_card.dart';
import '../../../widgets/game_chrome.dart';
import '../../../widgets/guide_hand.dart';
import '../../../widgets/ocean_backdrop.dart';

class DolphinRacePage extends StatefulWidget {
  const DolphinRacePage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<DolphinRacePage> createState() => _DolphinRacePageState();
}

class _DolphinRacePageState extends State<DolphinRacePage>
    with SingleTickerProviderStateMixin {
  static const _ringAlignments = [
    Alignment(-.58, -.38),
    Alignment(-.2, .32),
    Alignment(.14, -.45),
    Alignment(.42, .2),
    Alignment(.72, -.28),
  ];

  late final AnimationController _currentController;
  final _passedRings = <int>{};
  Offset? _ahto;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _currentController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();
  }

  @override
  void dispose() {
    _currentController.dispose();
    super.dispose();
  }

  void _moveAhto(Offset delta, Size size) {
    final current = _ahto ?? Offset(size.width * .13, size.height * .55);
    final next = current + delta;
    _ahto = Offset(
      next.dx.clamp(55, size.width - 55),
      next.dy.clamp(75, size.height - 55),
    );
    for (var i = 0; i < _ringAlignments.length; i++) {
      final alignment = _ringAlignments[i];
      final ring = Offset(
        size.width * (alignment.x + 1) / 2,
        size.height * (alignment.y + 1) / 2,
      );
      if ((_ahto! - ring).distance < 72 && _passedRings.add(i)) {
        AudioService.instance.play(Sfx.sparkle);
      }
    }
    setState(() {});
    if (_passedRings.length == _ringAlignments.length) _finish();
  }

  Future<void> _finish() async {
    if (_done) return;
    await GameServicesScope.of(context).completeRegion(widget.region);
    if (mounted) setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanBackdrop(
        depth: 6.2,
        child: Stack(
          children: [
            Column(
              children: [
                GameTopBar(
                  title: widget.region.title,
                  subtitle:
                      'Ahto’yu sürükle, renkli halkalardan geç; hiçbir engel ceza vermez',
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .92),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Text(
                      '${_passedRings.length}/${_ringAlignments.length} halka',
                      style: const TextStyle(
                        color: OceanColors.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = constraints.biggest;
                      _ahto ??= Offset(size.width * .13, size.height * .55);
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanUpdate: (details) =>
                            _moveAhto(details.delta, size),
                        child: AnimatedBuilder(
                          animation: _currentController,
                          builder: (context, _) => Stack(
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _RacePainter(
                                    progress: _currentController.value,
                                    rings: _ringAlignments,
                                    passed: _passedRings,
                                  ),
                                ),
                              ),
                              Positioned(
                                left: _ahto!.dx - 58,
                                top: _ahto!.dy - 58,
                                child: IgnorePointer(
                                  child: Transform.rotate(
                                    angle:
                                        math.sin(
                                          _currentController.value *
                                              math.pi *
                                              2,
                                        ) *
                                        .035,
                                    child: Image.asset(
                                      'assets/characters/ahto.png',
                                      width: 116,
                                      height: 116,
                                      fit: BoxFit.contain,
                                      filterQuality: FilterQuality.medium,
                                    ),
                                  ),
                                ),
                              ),
                              if (_passedRings.isEmpty)
                                Positioned.fill(
                                  child: GuideHand.drag(
                                    from: _ahto!,
                                    to: _ringAlignments.first.alongSize(size),
                                  ),
                                ),
                              const Positioned(
                                left: 0,
                                right: 0,
                                top: 10,
                                child: Center(
                                  child: HintPill(
                                    text:
                                        'Ahto’yu büyük renkli halkalara doğru sürükle',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            if (_done)
              Positioned.fill(
                child: CompletionCard(
                  message: 'Muhteşem yarış!',
                  detail:
                      'Ahto ve yunuslar bütün halkalardan geçti; şimdi birlikte kutluyorlar.',
                  onContinue: () => Navigator.pop(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RacePainter extends CustomPainter {
  const _RacePainter({
    required this.progress,
    required this.rings,
    required this.passed,
  });

  final double progress;
  final List<Alignment> rings;
  final Set<int> passed;

  @override
  void paint(Canvas canvas, Size size) {
    final currentPaint = Paint()
      ..color = const Color(0x337FF3FF)
      ..strokeWidth = 24
      ..strokeCap = StrokeCap.round;
    for (var row = 0; row < 4; row++) {
      final y = size.height * (.18 + row * .22);
      for (var i = -1; i < 7; i++) {
        final x =
            ((i + progress * 2.2) * size.width / 5) % (size.width + 120) - 60;
        canvas.drawLine(Offset(x, y), Offset(x + 48, y), currentPaint);
      }
    }

    for (var i = 0; i < rings.length; i++) {
      final ring = rings[i];
      final center = Offset(
        size.width * (ring.x + 1) / 2,
        size.height * (ring.y + 1) / 2,
      );
      final active = !passed.contains(i);
      final colors = [
        OceanColors.yellow,
        OceanColors.coral,
        const Color(0xFFB78BE5),
      ];
      canvas.drawCircle(
        center,
        48,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = active ? 15 : 7
          ..color = active ? colors[i % colors.length] : Colors.white38,
      );
      if (active) {
        canvas.drawCircle(
          center,
          8,
          Paint()..color = Colors.white.withValues(alpha: .75),
        );
      } else {
        final check = TextPainter(
          text: const TextSpan(
            text: '✓',
            style: TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w900,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        check.paint(canvas, center - Offset(check.width / 2, check.height / 2));
      }
    }

    _drawDolphin(canvas, Offset(size.width * .22, size.height * .78), 1);
    _drawDolphin(canvas, Offset(size.width * .76, size.height * .72), -1);
  }

  void _drawDolphin(Canvas canvas, Offset center, double direction) {
    canvas.save();
    canvas.translate(
      center.dx,
      center.dy + math.sin(progress * math.pi * 2) * 8,
    );
    canvas.scale(direction, 1);
    final body = Paint()..color = const Color(0xFF80D4E8);
    canvas.drawOval(const Rect.fromLTWH(-55, -22, 110, 44), body);
    canvas.drawPath(
      Path()
        ..moveTo(-47, 0)
        ..lineTo(-78, -27)
        ..lineTo(-70, 0)
        ..lineTo(-78, 27)
        ..close(),
      body,
    );
    canvas.drawPath(
      Path()
        ..moveTo(3, -18)
        ..lineTo(-18, -46)
        ..lineTo(27, -22)
        ..close(),
      body,
    );
    canvas.drawCircle(
      const Offset(32, -7),
      4,
      Paint()..color = OceanColors.ink,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RacePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.passed.length != passed.length;
}
