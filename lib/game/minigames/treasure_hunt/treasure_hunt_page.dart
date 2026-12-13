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
import '../../../widgets/sea_art.dart';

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

  Rect _shipBox(Size size) {
    final side = math.min(size.width * .6, size.height * 1.15);
    return Rect.fromCenter(
      center: Offset(size.width * .5, size.height * .52),
      width: side,
      height: side,
    );
  }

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

  Widget _guide(Size size) {
    switch (_stage) {
      case _TreasureStage.digging:
        return GuideHand.rub(
          at: Offset(size.width * .5, size.height * .82),
          width: 220,
          visible: _last == null,
        );
      case _TreasureStage.clues:
        if (!_stoneMoved) {
          final c = Offset(size.width * .21 + 56, size.height * .45 + 56);
          return GuideHand.drag(from: c, to: c + const Offset(0, 170));
        }
        if (!_shellOpen) {
          return GuideHand.tap(
            at: Offset(size.width * .81 - 56, size.height * .48 + 56),
          );
        }
        return const SizedBox.shrink();
      case _TreasureStage.lantern:
        final target = Offset(
          size.width * (_hiddenClue.x + 1) / 2,
          size.height * (_hiddenClue.y + 1) / 2,
        );
        return GuideHand.drag(
          from: Offset(size.width * .5, size.height * .5),
          to: target,
          visible: _lamp == null,
        );
      case _TreasureStage.key:
        return GuideHand.drag(
          from: Offset(65 + 65, size.height - 38 - 65),
          to: Offset(size.width - 60 - 105, size.height - 30 - 95),
        );
      case _TreasureStage.done:
        return const SizedBox.shrink();
    }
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
                        onPanEnd: (_) => setState(() {
                          _last = null;
                          _lamp = null;
                        }),
                        child: Stack(
                          children: [
                            Positioned.fromRect(
                              rect: _shipBox(size),
                              child: Image.asset(
                                'assets/characters/shipwreck.png',
                                key: const Key('shipwreck'),
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                            if (_stage.index >= _TreasureStage.clues.index &&
                                _stage != _TreasureStage.lantern)
                              Positioned(
                                left: size.width * .5 - 40,
                                top: size.height * .74,
                                child: const _Glimmer(
                                  child: SeaItemArt(
                                    SeaItem.goldCoins,
                                    size: 80,
                                  ),
                                ),
                              ),
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _ShipwreckPainter(
                                  digProgress: (_digTravel / 420).clamp(0, 1),
                                  dark: _stage == _TreasureStage.lantern,
                                  hidden: Offset(
                                    size.width * (_hiddenClue.x + 1) / 2,
                                    size.height * (_hiddenClue.y + 1) / 2,
                                  ),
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
                                    if (!_stoneMoved) {
                                      AudioService.instance.play(Sfx.sparkle);
                                    }
                                    setState(() {
                                      _stoneMoved = true;
                                      _clues.add('taş');
                                    });
                                    _checkClues();
                                  },
                                  feedback: const _ClueObject(
                                    item: SeaItem.stone,
                                  ),
                                  childWhenDragging: const _ClueObject(
                                    item: SeaItem.mapPiece,
                                    glow: true,
                                  ),
                                  child: _ClueObject(
                                    key: const Key('clue_stone'),
                                    item: _stoneMoved
                                        ? SeaItem.mapPiece
                                        : SeaItem.stone,
                                    glow: _stoneMoved,
                                  ),
                                ),
                              ),
                              Positioned(
                                right: size.width * .19,
                                top: size.height * .48,
                                child: GestureDetector(
                                  onTap: () {
                                    if (!_shellOpen) {
                                      AudioService.instance.play(Sfx.pop);
                                      AudioService.instance.play(Sfx.sparkle);
                                    }
                                    setState(() {
                                      _shellOpen = true;
                                      _clues.add('kabuk');
                                    });
                                    _checkClues();
                                  },
                                  child: _shellOpen
                                      ? const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _ClueObject(item: SeaItem.pearl),
                                            _ClueObject(
                                              item: SeaItem.mapPiece,
                                              glow: true,
                                            ),
                                          ],
                                        )
                                      : const _ClueObject(
                                          key: Key('clue_clam'),
                                          item: SeaItem.clam,
                                        ),
                                ),
                              ),
                            ],
                            if (_stage == _TreasureStage.key)
                              Positioned(
                                left: 65,
                                bottom: 38,
                                child: Draggable<String>(
                                  key: const Key('treasure_key'),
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
                                  onAcceptWithDetails: (_) {
                                    AudioService.instance.play(Sfx.unlock);
                                    AudioService.instance.play(Sfx.coin);
                                    _finish();
                                  },
                                  builder: (context, candidates, _) => _Chest(
                                    highlighted: candidates.isNotEmpty,
                                  ),
                                ),
                              ),
                            Positioned.fill(child: _guide(size)),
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
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: .9),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Row(
                                  key: const Key('map_slots'),
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (var i = 0; i < 3; i++)
                                      Opacity(
                                        opacity: i < _clues.length ? 1 : .25,
                                        child: const SeaItemArt(
                                          SeaItem.mapPiece,
                                          size: 44,
                                        ),
                                      ),
                                  ],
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
  const _ClueObject({super.key, required this.item, this.glow = false});

  final SeaItem item;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final art = SeaItemArt(item, size: 112, glow: glow);
    return Material(
      color: Colors.transparent,
      child: glow ? _Glimmer(child: art) : art,
    );
  }
}

/// Hafifçe zıplayan ve parlayan nesne.
class _Glimmer extends StatefulWidget {
  const _Glimmer({required this.child});

  final Widget child;

  @override
  State<_Glimmer> createState() => _GlimmerState();
}

class _GlimmerState extends State<_Glimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -6 * Curves.easeInOut.transform(_c.value)),
        child: Transform.scale(scale: 1 + .05 * _c.value, child: child),
      ),
      child: widget.child,
    );
  }
}

class _KeyBadge extends StatelessWidget {
  const _KeyBadge();

  @override
  Widget build(BuildContext context) {
    return const Material(
      color: Colors.transparent,
      child: _Glimmer(
        child: SeaItemArt(SeaItem.goldenKey, size: 130, glow: true),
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
      scale: highlighted ? 1.12 : 1,
      duration: const Duration(milliseconds: 180),
      child: Container(
        width: 210,
        height: 190,
        decoration: highlighted
            ? const BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Color(0x88FFE27A), blurRadius: 40),
                ],
              )
            : null,
        child: Image.asset(
          'assets/items/treasure_chest.png',
          key: const Key('treasure_chest'),
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Icon(
            Icons.lock_rounded,
            color: OceanColors.yellow,
            size: 80,
          ),
        ),
      ),
    );
  }
}

class _ShipwreckPainter extends CustomPainter {
  const _ShipwreckPainter({
    required this.digProgress,
    required this.dark,
    required this.hidden,
    required this.lamp,
    required this.keyFound,
  });

  final double digProgress;
  final bool dark;
  final Offset hidden;
  final Offset? lamp;
  final bool keyFound;

  @override
  void paint(Canvas canvas, Size size) {
    final sandTop = size.height * (.66 + digProgress * .12);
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
    canvas.drawPath(
      sand,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFFF7DFA2), Color(0xFFD7A965)],
        ).createShader(Rect.fromLTWH(0, sandTop - 40, size.width, 260)),
    );
    final rng = math.Random(9);
    final speck = Paint()..color = const Color(0x55A0703A);
    for (var i = 0; i < 50; i++) {
      canvas.drawCircle(
        Offset(
          rng.nextDouble() * size.width,
          sandTop + 18 + rng.nextDouble() * (size.height - sandTop),
        ),
        1.5 + rng.nextDouble() * 2.5,
        speck,
      );
    }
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
      // Gizli anahtarın karanlıktaki minik parıltısı (yönlendirme)
      final pulse =
          (math.sin(DateTime.now().millisecondsSinceEpoch / 260) + 1) / 2;
      canvas.drawCircle(
        hidden,
        10 + pulse * 10,
        Paint()
          ..color = const Color(0xFFFFE27A).withValues(alpha: .25 + pulse * .3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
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
