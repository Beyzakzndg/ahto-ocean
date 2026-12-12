import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/ocean_theme.dart';
import '../../../models/ocean_region.dart';
import '../../../services/progress_service.dart';
import '../../../widgets/completion_card.dart';
import '../../../widgets/game_chrome.dart';
import '../../../widgets/ocean_backdrop.dart';

enum _WhaleStage { toothpaste, brushing, rinsing, done }

class WhaleBrushingPage extends StatefulWidget {
  const WhaleBrushingPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<WhaleBrushingPage> createState() => _WhaleBrushingPageState();
}

class _WhaleBrushingPageState extends State<WhaleBrushingPage> {
  final _cleanliness = List<double>.filled(8, 0);
  final _foam = <Offset>[];
  _WhaleStage _stage = _WhaleStage.toothpaste;
  Offset? _brushPosition;
  Offset? _lastPosition;
  double _rinseDistance = 0;

  String get _hint => switch (_stage) {
    _WhaleStage.toothpaste => 'Diş macununu fırçanın üzerine sürükle',
    _WhaleStage.brushing => 'Fırçayı dişlerin üzerinde sağa sola hareket ettir',
    _WhaleStage.rinsing => 'Su püskürtücüyü köpüklerin üzerinde gezdir',
    _WhaleStage.done => 'Orka pırıl pırıl oldu!',
  };

  Future<void> _finish() async {
    if (_stage == _WhaleStage.done) return;
    setState(() => _stage = _WhaleStage.done);
    await ProgressScope.of(context).completeRegion(widget.region.id);
  }

  void _brush(DragUpdateDetails details, Size size) {
    final current = details.localPosition;
    final last = _lastPosition;
    _lastPosition = current;
    _brushPosition = current;
    if (last == null) {
      setState(() {});
      return;
    }
    final movement = (current - last).distance;
    final mouth = Rect.fromCenter(
      center: Offset(size.width * .52, size.height * .61),
      width: size.width * .48,
      height: size.height * .31,
    );
    if (!mouth.inflate(35).contains(current) || movement < 2) {
      setState(() {});
      return;
    }
    for (var i = 0; i < _cleanliness.length; i++) {
      final toothWidth = mouth.width / 9.5;
      final x = mouth.left + toothWidth * (i + 1.2);
      final tooth = Rect.fromCenter(
        center: Offset(x, mouth.center.dy),
        width: toothWidth * 1.1,
        height: mouth.height * .78,
      );
      if (tooth.inflate(24).contains(current)) {
        _cleanliness[i] = (_cleanliness[i] + movement / 105).clamp(0, 1);
      }
    }
    if (_foam.length < 80 && movement > 5) _foam.add(current);
    if (_cleanliness.every((value) => value >= .76)) {
      _stage = _WhaleStage.rinsing;
      _brushPosition = null;
    }
    setState(() {});
  }

  void _rinse(DragUpdateDetails details) {
    final current = details.localPosition;
    final last = _lastPosition;
    _lastPosition = current;
    _brushPosition = current;
    if (last != null) {
      _rinseDistance += (current - last).distance;
      if (_foam.isNotEmpty) {
        final removeCount = math.min(_foam.length, 1 + (_rinseDistance ~/ 40));
        _foam.removeRange(0, removeCount);
        _rinseDistance %= 40;
      }
    }
    setState(() {});
    if (_foam.isEmpty) _finish();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanBackdrop(
        depth: 3,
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
                                _lastPosition = details.localPosition;
                                _brushPosition = details.localPosition;
                                setState(() {});
                              },
                              onPanUpdate: _stage == _WhaleStage.brushing
                                  ? (details) => _brush(details, size)
                                  : _stage == _WhaleStage.rinsing
                                  ? _rinse
                                  : null,
                              onPanEnd: (_) {
                                _lastPosition = null;
                                _brushPosition = null;
                                setState(() {});
                              },
                              child: CustomPaint(
                                painter: _WhalePainter(
                                  cleanliness: _cleanliness,
                                  foam: _foam,
                                  toolPosition: _brushPosition,
                                  rinsing: _stage == _WhaleStage.rinsing,
                                  happy: _stage == _WhaleStage.done,
                                ),
                              ),
                            ),
                          ),
                          if (_stage == _WhaleStage.toothpaste)
                            Positioned(
                              left: 38,
                              bottom: 28,
                              right: 38,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Draggable<String>(
                                    data: 'paste',
                                    feedback: const _ToolTile(
                                      icon: Icons.colorize_rounded,
                                      label: 'Diş macunu',
                                      color: Color(0xFFEF6C91),
                                    ),
                                    childWhenDragging: const Opacity(
                                      opacity: .3,
                                      child: _ToolTile(
                                        icon: Icons.colorize_rounded,
                                        label: 'Diş macunu',
                                        color: Color(0xFFEF6C91),
                                      ),
                                    ),
                                    child: const _ToolTile(
                                      icon: Icons.colorize_rounded,
                                      label: 'Diş macunu',
                                      color: Color(0xFFEF6C91),
                                    ),
                                  ),
                                  DragTarget<String>(
                                    onWillAcceptWithDetails: (details) =>
                                        details.data == 'paste',
                                    onAcceptWithDetails: (_) => setState(() {
                                      _stage = _WhaleStage.brushing;
                                    }),
                                    builder: (context, candidates, _) =>
                                        _ToolTile(
                                          icon: Icons.brush_rounded,
                                          label: candidates.isEmpty
                                              ? 'Diş fırçası'
                                              : 'Buraya bırak!',
                                          color: candidates.isEmpty
                                              ? const Color(0xFF60B8EB)
                                              : OceanColors.aqua,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 10,
                            child: Center(child: HintPill(text: _hint)),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
            if (_stage == _WhaleStage.done)
              Positioned.fill(
                child: CompletionCard(
                  message: 'Pırıl pırıl!',
                  detail: 'Orka gülümsüyor ve sana teşekkür ediyor.',
                  onContinue: () => Navigator.pop(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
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
        width: 175,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white, width: 3),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 31),
            const SizedBox(width: 8),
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

class _WhalePainter extends CustomPainter {
  const _WhalePainter({
    required this.cleanliness,
    required this.foam,
    required this.toolPosition,
    required this.rinsing,
    required this.happy,
  });

  final List<double> cleanliness;
  final List<Offset> foam;
  final Offset? toolPosition;
  final bool rinsing;
  final bool happy;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * .52, size.height * .51);
    final bodyRect = Rect.fromCenter(
      center: center,
      width: size.width * .7,
      height: size.height * .78,
    );
    canvas.drawOval(bodyRect, Paint()..color = const Color(0xFF172B3A));
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(0, size.height * .12),
        width: bodyRect.width * .72,
        height: bodyRect.height * .52,
      ),
      Paint()..color = const Color(0xFFF4F7F5),
    );
    for (final side in [-1.0, 1.0]) {
      final eye = center + Offset(side * size.width * .13, -size.height * .19);
      canvas.drawOval(
        Rect.fromCenter(center: eye, width: 50, height: happy ? 9 : 37),
        Paint()..color = Colors.white,
      );
      if (!happy) canvas.drawCircle(eye, 9, Paint()..color = OceanColors.ink);
    }
    final mouth = Rect.fromCenter(
      center: Offset(size.width * .52, size.height * .61),
      width: size.width * .48,
      height: size.height * .31,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(mouth, const Radius.circular(75)),
      Paint()..color = const Color(0xFF7D3E54),
    );
    final toothWidth = mouth.width / 9.5;
    for (var i = 0; i < cleanliness.length; i++) {
      final x = mouth.left + toothWidth * (i + 1.2);
      final clean = cleanliness[i];
      final toothColor = Color.lerp(
        const Color(0xFFC7A85E),
        Colors.white,
        clean,
      )!;
      final tooth = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x, mouth.center.dy),
          width: toothWidth * .78,
          height: mouth.height * .68,
        ),
        const Radius.circular(16),
      );
      canvas.drawRRect(tooth, Paint()..color = toothColor);
      if (clean < .85) {
        canvas.drawCircle(
          Offset(x + (i.isEven ? -6 : 7), mouth.center.dy + (i % 3 - 1) * 18),
          5 * (1 - clean),
          Paint()..color = const Color(0xFF7A673D),
        );
      }
      if (clean > .85) {
        canvas.drawCircle(
          Offset(x - 7, mouth.center.dy - 25),
          3,
          Paint()..color = Colors.white,
        );
      }
    }
    for (var i = 0; i < foam.length; i++) {
      final p = foam[i];
      canvas.drawCircle(
        p,
        7 + (i % 4) * 2,
        Paint()..color = Colors.white.withValues(alpha: .82),
      );
    }
    if (toolPosition != null) {
      final p = toolPosition!;
      if (rinsing) {
        canvas.drawLine(
          p,
          p + const Offset(55, 18),
          Paint()
            ..color = const Color(0xFF8FEAFF)
            ..strokeWidth = 13
            ..strokeCap = StrokeCap.round,
        );
        for (var i = 0; i < 5; i++) {
          canvas.drawCircle(
            p + Offset(63 + i * 12, 10 + (i % 2) * 13),
            4,
            Paint()..color = const Color(0xFFB6F5FF),
          );
        }
      } else {
        canvas.drawLine(
          p - const Offset(60, 0),
          p + const Offset(25, 0),
          Paint()
            ..color = const Color(0xFF61B8E7)
            ..strokeWidth = 18
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawRect(
          Rect.fromCenter(
            center: p + const Offset(30, 0),
            width: 38,
            height: 22,
          ),
          Paint()..color = Colors.white,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WhalePainter oldDelegate) => true;
}
