import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import '../../../services/audio_service.dart';

import '../../../app/ocean_theme.dart';
import '../../../models/ocean_region.dart';
import '../../../services/game_services.dart';
import '../../../widgets/completion_card.dart';
import '../../../widgets/game_chrome.dart';
import '../../../widgets/ocean_backdrop.dart';

enum _TreasureStage { digging, clues, lantern, key, done }

class TreasureHuntPage extends StatefulWidget {
  const TreasureHuntPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<TreasureHuntPage> createState() => _TreasureHuntPageState();
}

class _TreasureHuntPageState extends State<TreasureHuntPage> {
  final _random = math.Random();
  _TreasureStage _stage = _TreasureStage.digging;
  double _digTravel = 0;
  Offset? _last;
  Offset? _lamp;
  late final Alignment _hiddenClue;
  final _clues = <String>{};
  bool _shellOpen = false;
  bool _stoneMoved = false;

  @override
  void initState() {
    super.initState();
    _hiddenClue = Alignment(
      -.55 + _random.nextDouble() * 1.1,
      -.35 + _random.nextDouble() * .7,
    );
  }

  String get _hint => switch (_stage) {
    _TreasureStage.digging => 'Kumu parmağınla sağa sola eşele',
    _TreasureStage.clues => 'Taşı sürükle ve deniz kabuğunu aç',
    _TreasureStage.lantern => 'Feneri karanlık gemide gezdir',
    _TreasureStage.key => 'Anahtarı sandığın kilidine sürükle',
    _TreasureStage.done => 'Gizemli sandık açıldı!',
  };

  void _dig(DragUpdateDetails details) {
    AudioService.instance.play(Sfx.brush, volume: .7, gapMs: 380);
    if (_stage != _TreasureStage.digging) return;
    final previous = _last;
    _last = details.localPosition;
    if (previous != null && details.localPosition.dy > 120) {
      _digTravel += (details.localPosition - previous).distance;
      if (_digTravel > 420) {
        _clues.add('kum');
        AudioService.instance.play(Sfx.sparkle);
        _stage = _TreasureStage.clues;
      }
    }
    setState(() {});
  }

  void _checkClues() {
    if (_clues.containsAll({'kum', 'taş', 'kabuk'})) {
      setState(() => _stage = _TreasureStage.lantern);
    }
  }

  void _moveLamp(DragUpdateDetails details, Size size) {
    final position = details.localPosition;
    _lamp = position;
    final target = Offset(
      size.width * (_hiddenClue.x + 1) / 2,
      size.height * (_hiddenClue.y + 1) / 2,
    );
    if ((position - target).distance < 75) {
      AudioService.instance.play(Sfx.unlock);
      _stage = _TreasureStage.key;
      _lamp = null;
    }
    setState(() {});
  }

  Future<void> _finish() async {
    setState(() => _stage = _TreasureStage.done);
    await GameServicesScope.of(context).completeRegion(widget.region);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanBackdrop(
        depth: 4.2,
        child: Stack(
          children: [
            Column(
              children: [
                GameTopBar(title: widget.region.title, subtitle: _hint),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = constraints.biggest;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (details) => _last = details.localPosition,
                        onPanUpdate: _stage == _TreasureStage.digging
                            ? _dig
                            : _stage == _TreasureStage.lantern
                            ? (details) => _moveLamp(details, size)
                            : null,
                        onPanEnd: (_) => _last = null,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _ShipwreckPainter(
                                  digProgress: (_digTravel / 420).clamp(0, 1),
                                  dark: _stage == _TreasureStage.lantern,
                                  lamp: _lamp,
                                  keyFound:
                                      _stage.index >= _TreasureStage.key.index,
                                ),
                              ),
                            ),
                            if (_stage == _TreasureStage.clues) ...[
                              Positioned(
                                left: size.width * .21,
                                top: size.height * .45,
                                child: Draggable<String>(
                                  data: 'stone',
                                  onDragEnd: (_) {
                                    setState(() {
                                      _stoneMoved = true;
                                      _clues.add('taş');
                                    });
                                    _checkClues();
                                  },
                                  feedback: const _ClueObject(
                                    icon: Icons.landscape_rounded,
                                    color: Color(0xFF788B91),
                                  ),
                                  childWhenDragging: const SizedBox(
                                    width: 95,
                                    height: 95,
                                  ),
                                  child: _ClueObject(
                                    icon: _stoneMoved
                                        ? Icons.description_rounded
                                        : Icons.landscape_rounded,
                                    color: _stoneMoved
                                        ? OceanColors.yellow
                                        : const Color(0xFF788B91),
                                  ),
                                ),
                              ),
                              Positioned(
                                right: size.width * .19,
                                top: size.height * .48,
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _shellOpen = true;
                                      _clues.add('kabuk');
                                    });
                                    _checkClues();
                                  },
                                  child: _ClueObject(
                                    icon: _shellOpen
                                        ? Icons.description_rounded
                                        : Icons.filter_vintage_rounded,
                                    color: _shellOpen
                                        ? OceanColors.yellow
                                        : const Color(0xFFFFA27E),
                                  ),
                                ),
                              ),
                            ],
                            if (_stage == _TreasureStage.key)
                              Positioned(
                                left: 65,
                                bottom: 38,
                                child: Draggable<String>(
                                  data: 'key',
                                  feedback: const _KeyBadge(),
                                  childWhenDragging: const Opacity(
                                    opacity: .25,
                                    child: _KeyBadge(),
                                  ),
                                  child: const _KeyBadge(),
                                ),
                              ),
                            if (_stage == _TreasureStage.key)
                              Positioned(
                                right: 60,
                                bottom: 30,
                                child: DragTarget<String>(
                                  onWillAcceptWithDetails: (details) =>
                                      details.data == 'key',
                                  onAcceptWithDetails: (_) => _finish(),
                                  builder: (context, candidates, _) => _Chest(
                                    highlighted: candidates.isNotEmpty,
                                  ),
                                ),
                              ),
                            Positioned(
                              top: 10,
                              left: 0,
                              right: 0,
                              child: Center(child: HintPill(text: _hint)),
                            ),
                            Positioned(
                              right: 24,
                              top: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: .9),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Text(
                                  'Harita ${_clues.length.clamp(0, 3)}/3',
                                  style: const TextStyle(
                                    color: OceanColors.ink,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            if (_stage == _TreasureStage.done)
              Positioned.fill(
                child: CompletionCard(
                  message: 'Hazine bulundu!',
                  detail: 'Altınlar, inciler ve Ahto için yepyeni bir şapka!',
                  onContinue: () => Navigator.pop(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ClueObject extends StatelessWidget {
  const _ClueObject({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
          boxShadow: const [
            BoxShadow(color: Color(0x33002B40), blurRadius: 10),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 53),
      ),
    );
  }
}

class _KeyBadge extends StatelessWidget {
  const _KeyBadge();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: OceanColors.yellow,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
        ),
        child: const Icon(
          Icons.key_rounded,
          color: Color(0xFF8C5A22),
          size: 55,
        ),
      ),
    );
  }
}

class _Chest extends StatelessWidget {
  const _Chest({required this.highlighted});

  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: highlighted ? 1.1 : 1,
      duration: const Duration(milliseconds: 180),
      child: Container(
        width: 190,
        height: 130,
        decoration: BoxDecoration(
          color: const Color(0xFF9C5E33),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: highlighted ? OceanColors.yellow : const Color(0xFFFFC85C),
            width: 8,
          ),
        ),
        child: const Icon(
          Icons.lock_rounded,
          color: OceanColors.yellow,
          size: 50,
        ),
      ),
    );
  }
}

class _ShipwreckPainter extends CustomPainter {
  const _ShipwreckPainter({
    required this.digProgress,
    required this.dark,
    required this.lamp,
    required this.keyFound,
  });

  final double digProgress;
  final bool dark;
  final Offset? lamp;
  final bool keyFound;

  @override
  void paint(Canvas canvas, Size size) {
    final hull = Path()
      ..moveTo(size.width * .25, size.height * .55)
      ..lineTo(size.width * .77, size.height * .48)
      ..lineTo(size.width * .69, size.height * .73)
      ..lineTo(size.width * .34, size.height * .76)
      ..close();
    canvas.drawPath(hull, Paint()..color = const Color(0xFF704B3A));
    for (var i = 0; i < 6; i++) {
      final y = size.height * (.55 + i * .034);
      canvas.drawLine(
        Offset(size.width * .29, y),
        Offset(size.width * .72, y - 18),
        Paint()
          ..color = const Color(0xFFA67953)
          ..strokeWidth = 8,
      );
    }
    canvas.drawLine(
      Offset(size.width * .54, size.height * .53),
      Offset(size.width * .5, size.height * .12),
      Paint()
        ..color = const Color(0xFF593C31)
        ..strokeWidth = 15,
    );
    final sandTop = size.height * (.72 - digProgress * .08);
    final sand = Path()
      ..moveTo(0, sandTop)
      ..quadraticBezierTo(
        size.width * .25,
        sandTop - 20,
        size.width * .5,
        sandTop + 13,
      )
      ..quadraticBezierTo(
        size.width * .78,
        sandTop + 40,
        size.width,
        sandTop - 5,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(sand, Paint()..color = const Color(0xFFE6C176));
    if (dark) {
      canvas.saveLayer(Offset.zero & size, Paint());
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color(0xCC032C49),
      );
      if (lamp != null) {
        canvas.drawCircle(lamp!, 105, Paint()..blendMode = BlendMode.clear);
        canvas.drawCircle(
          lamp!,
          110,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 10
            ..color = const Color(0x66FFE783),
        );
      }
      canvas.restore();
    }
    if (keyFound) {
      canvas.drawCircle(
        Offset(size.width * .48, size.height * .52),
        18,
        Paint()..color = OceanColors.yellow.withValues(alpha: .5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ShipwreckPainter oldDelegate) => true;
}
