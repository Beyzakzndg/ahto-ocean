import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import '../../../services/audio_service.dart';

import '../../../app/ocean_theme.dart';
import '../../../models/ocean_region.dart';
import '../../../services/game_services.dart';
import '../../../widgets/completion_card.dart';
import '../../../widgets/game_chrome.dart';
import '../../../widgets/ocean_backdrop.dart';

enum _TurtleStage { weeds, soap, scrubbing, rinsing, done }

class TurtleCleaningPage extends StatefulWidget {
  const TurtleCleaningPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<TurtleCleaningPage> createState() => _TurtleCleaningPageState();
}

class _TurtleCleaningPageState extends State<TurtleCleaningPage> {
  _TurtleStage _stage = _TurtleStage.weeds;
  final _weeds = <int>{0, 1, 2, 3};
  final _foam = <Offset>[];
  Offset? _tool;
  Offset? _last;
  double _clean = 0;
  double _rinseTravel = 0;

  String get _hint => switch (_stage) {
    _TurtleStage.weeds => 'Büyük yosunları tutup çekerek çıkar',
    _TurtleStage.soap => 'Sabunu süngerin üzerine sürükle',
    _TurtleStage.scrubbing => 'Süngeri kabukta ve yüzgeçlerde gezdir',
    _TurtleStage.rinsing => 'Köpükleri suyla durula',
    _TurtleStage.done => 'Kaplumbağa pırıl pırıl oldu!',
  };

  void _removeWeed(int id) {
    AudioService.instance.play(Sfx.pickup);
    setState(() {
      _weeds.remove(id);
      if (_weeds.isEmpty) _stage = _TurtleStage.soap;
    });
  }

  void _scrub(DragUpdateDetails details, Size size) {
    AudioService.instance.play(Sfx.foam, volume: .7, gapMs: 380);
    final current = details.localPosition;
    final previous = _last;
    _last = current;
    _tool = current;
    if (previous != null) {
      final travel = (current - previous).distance;
      final shell = Rect.fromCenter(
        center: Offset(size.width * .52, size.height * .52),
        width: size.width * .42,
        height: size.height * .57,
      );
      if (shell.inflate(100).contains(current) && travel > 2) {
        _clean = (_clean + travel / 1700).clamp(0, 1);
        if (_foam.length < 95 && travel > 5) _foam.add(current);
      }
    }
    if (_clean >= .94) {
      _stage = _TurtleStage.rinsing;
      _tool = null;
    }
    setState(() {});
  }

  void _rinse(DragUpdateDetails details) {
    AudioService.instance.play(Sfx.splash, volume: .6, gapMs: 520);
    final current = details.localPosition;
    final previous = _last;
    _last = current;
    _tool = current;
    if (previous != null) {
      _rinseTravel += (current - previous).distance;
      if (_foam.isNotEmpty && _rinseTravel > 16) {
        _foam.removeRange(0, math.min(3, _foam.length));
        _rinseTravel = 0;
      }
    }
    setState(() {});
    if (_foam.isEmpty) _finish();
  }

  Future<void> _finish() async {
    if (_stage == _TurtleStage.done) return;
    setState(() => _stage = _TurtleStage.done);
    await GameServicesScope.of(context).completeRegion(widget.region);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanBackdrop(
        depth: 3.8,
        child: Stack(
          children: [
            Column(
              children: [
                GameTopBar(title: widget.region.title, subtitle: _hint),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = constraints.biggest;
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (details) {
                                _last = details.localPosition;
                                _tool = details.localPosition;
                              },
                              onPanUpdate: _stage == _TurtleStage.scrubbing
                                  ? (details) => _scrub(details, size)
                                  : _stage == _TurtleStage.rinsing
                                  ? _rinse
                                  : null,
                              onPanEnd: (_) {
                                _last = null;
                                _tool = null;
                                setState(() {});
                              },
                              child: CustomPaint(
                                painter: _TurtlePainter(
                                  clean: _clean,
                                  foam: _foam,
                                  tool: _tool,
                                  rinsing: _stage == _TurtleStage.rinsing,
                                  happy: _stage == _TurtleStage.done,
                                ),
                              ),
                            ),
                          ),
                          if (_stage == _TurtleStage.weeds)
                            ..._weeds.map(
                              (id) => Positioned(
                                left: size.width * (.34 + (id % 2) * .22),
                                top: size.height * (.28 + (id ~/ 2) * .27),
                                child: Draggable<int>(
                                  data: id,
                                  onDragEnd: (_) => _removeWeed(id),
                                  feedback: const _Weed(),
                                  childWhenDragging: const SizedBox(
                                    width: 70,
                                    height: 70,
                                  ),
                                  child: const _Weed(),
                                ),
                              ),
                            ),
                          if (_stage == _TurtleStage.soap)
                            Positioned(
                              left: 38,
                              right: 38,
                              bottom: 28,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Draggable<String>(
                                    data: 'soap',
                                    feedback: const _CleaningTool(
                                      icon: Icons.soap_rounded,
                                      label: 'Sabun',
                                      color: Color(0xFFB080DF),
                                    ),
                                    child: const _CleaningTool(
                                      icon: Icons.soap_rounded,
                                      label: 'Sabun',
                                      color: Color(0xFFB080DF),
                                    ),
                                  ),
                                  DragTarget<String>(
                                    onWillAcceptWithDetails: (value) =>
                                        value.data == 'soap',
                                    onAcceptWithDetails: (_) => setState(() {
                                      _stage = _TurtleStage.scrubbing;
                                    }),
                                    builder: (context, values, _) =>
                                        _CleaningTool(
                                          icon: Icons.cleaning_services_rounded,
                                          label: values.isEmpty
                                              ? 'Sünger'
                                              : 'Buraya bırak!',
                                          color: values.isEmpty
                                              ? const Color(0xFFFFC64D)
                                              : OceanColors.aqua,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          Positioned(
                            top: 9,
                            left: 0,
                            right: 0,
                            child: Center(child: HintPill(text: _hint)),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
            if (_stage == _TurtleStage.done)
              Positioned.fill(
                child: CompletionCard(
                  message: 'Tertemiz!',
                  detail:
                      'Kaplumbağanın parlak yeşil rengi yeniden ortaya çıktı.',
                  onContinue: () => Navigator.pop(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Weed extends StatelessWidget {
  const _Weed();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Transform.rotate(
        angle: -.16,
        child: const Icon(
          Icons.grass_rounded,
          size: 78,
          color: Color(0xFF3B7650),
        ),
      ),
    );
  }
}

class _CleaningTool extends StatelessWidget {
  const _CleaningTool({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 165,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(23),
          border: Border.all(color: Colors.white, width: 3),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 31),
            const SizedBox(width: 9),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TurtlePainter extends CustomPainter {
  const _TurtlePainter({
    required this.clean,
    required this.foam,
    required this.tool,
    required this.rinsing,
    required this.happy,
  });

  final double clean;
  final List<Offset> foam;
  final Offset? tool;
  final bool rinsing;
  final bool happy;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * .52, size.height * .52);
    final skin = Color.lerp(
      const Color(0xFF466954),
      const Color(0xFF62C66E),
      clean,
    )!;
    final shellColor = Color.lerp(
      const Color(0xFF4C5740),
      const Color(0xFF3EAD64),
      clean,
    )!;
    for (final angle in [-2.5, -0.65, .65, 2.5]) {
      final finCenter =
          center +
          Offset(
            math.cos(angle) * size.width * .24,
            math.sin(angle) * size.height * .25,
          );
      canvas.save();
      canvas.translate(finCenter.dx, finCenter.dy);
      canvas.rotate(angle);
      canvas.drawOval(
        const Rect.fromLTWH(-55, -22, 110, 44),
        Paint()..color = skin,
      );
      canvas.restore();
    }
    final head = center + Offset(size.width * .27, -size.height * .05);
    canvas.drawCircle(head, 55, Paint()..color = skin);
    canvas.drawCircle(
      head + const Offset(17, -12),
      10,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      head + const Offset(19, -11),
      happy ? 2 : 5,
      Paint()..color = OceanColors.ink,
    );
    final shell = Rect.fromCenter(
      center: center,
      width: size.width * .42,
      height: size.height * .57,
    );
    canvas.drawOval(shell, Paint()..color = shellColor);
    canvas.drawOval(
      shell.deflate(15),
      Paint()
        ..color = Color.lerp(
          const Color(0xFF5A6145),
          const Color(0xFF7AD173),
          clean,
        )!,
    );
    final linePaint = Paint()
      ..color = const Color(0xFF2F7C50).withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    canvas.drawOval(shell.deflate(40), linePaint);
    canvas.drawLine(
      Offset(shell.center.dx, shell.top + 20),
      Offset(shell.center.dx, shell.bottom - 20),
      linePaint,
    );
    canvas.drawLine(
      Offset(shell.left + 25, shell.center.dy),
      Offset(shell.right - 25, shell.center.dy),
      linePaint,
    );
    if (clean < .95) {
      final mud = Paint()
        ..color = const Color(0xFF6D553A).withValues(alpha: 1 - clean * .78);
      for (var i = 0; i < 11; i++) {
        final angle = i * 2.3;
        final p =
            center +
            Offset(
              math.cos(angle) * (40 + i * 7),
              math.sin(angle) * (30 + i * 4),
            );
        canvas.drawCircle(p, 9 + i % 3 * 4, mud);
      }
    }
    for (var i = 0; i < foam.length; i++) {
      canvas.drawCircle(
        foam[i],
        8 + i % 4 * 2,
        Paint()..color = Colors.white.withValues(alpha: .83),
      );
    }
    if (tool != null) {
      if (rinsing) {
        canvas.drawLine(
          tool!,
          tool! + const Offset(65, 18),
          Paint()
            ..color = const Color(0xFFA4F3FF)
            ..strokeWidth = 13
            ..strokeCap = StrokeCap.round,
        );
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: tool!, width: 72, height: 50),
            const Radius.circular(16),
          ),
          Paint()..color = const Color(0xFFFFD85B),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TurtlePainter oldDelegate) => true;
}
