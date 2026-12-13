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

class FishRescuePage extends StatefulWidget {
  const FishRescuePage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<FishRescuePage> createState() => _FishRescuePageState();
}

class _FishRescuePageState extends State<FishRescuePage> {
  static const _colors = [
    Color(0xFFFF7B77),
    Color(0xFFFFD259),
    Color(0xFF8E80E8),
  ];
  final _revealed = <int>{};
  final _rescued = <int>{};
  bool _done = false;

  Future<void> _rescue(int id) async {
    if (_rescued.contains(id)) return;
    AudioService.instance.play(Sfx.splash);
    AudioService.instance.play(Sfx.sparkle);
    setState(() => _rescued.add(id));
    if (_rescued.length == 3) {
      await GameServicesScope.of(context).completeRegion(widget.region);
      if (mounted) setState(() => _done = true);
    }
  }

  Offset _hideCenter(int i, double height) =>
      Offset(60 + i * 165 + 65, 90 + (i.isOdd ? height * .3 : 0) + 65);

  Widget _guide(Size size) {
    if (_done) return const SizedBox.shrink();
    for (var i = 0; i < 3; i++) {
      if (!_revealed.contains(i)) {
        return GuideHand.tap(
          key: ValueKey('h$i'),
          at: _hideCenter(i, size.height),
        );
      }
    }
    for (var i = 0; i < 3; i++) {
      if (!_rescued.contains(i)) {
        return GuideHand.drag(
          key: ValueKey('r$i'),
          from: _hideCenter(i, size.height),
          to: Offset(
            size.width - 40 - 125,
            50 + i * (size.height - 70) / 3 + 75,
          ),
        );
      }
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanBackdrop(
        depth: 5,
        child: Stack(
          children: [
            Column(
              children: [
                GameTopBar(
                  title: widget.region.title,
                  subtitle: _revealed.length < 3
                      ? 'Saklandıkları yerleri aç, sonra yavruları annelerine götür'
                      : 'Yavru balıkları aynı renkteki annelerine sürükle',
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final height = constraints.maxHeight;
                      return Stack(
                        children: [
                          for (var i = 0; i < 3; i++)
                            Positioned(
                              left: 60 + i * 165,
                              top: 90 + (i.isOdd ? height * .3 : 0),
                              child: _revealed.contains(i)
                                  ? (_rescued.contains(i)
                                        ? const SizedBox(
                                            width: 130,
                                            height: 130,
                                          )
                                        : Draggable<int>(
                                            data: i,
                                            feedback: _Fish(
                                              color: _colors[i],
                                              size: 110,
                                            ),
                                            childWhenDragging: const SizedBox(
                                              width: 130,
                                              height: 130,
                                            ),
                                            child: _Fish(
                                              color: _colors[i],
                                              size: 130,
                                            ),
                                          ))
                                  : GestureDetector(
                                      onTap: () {
                                        AudioService.instance.play(Sfx.pop);
                                        setState(() => _revealed.add(i));
                                      },
                                      onPanEnd: (_) {
                                        AudioService.instance.play(Sfx.pop);
                                        setState(() => _revealed.add(i));
                                      },
                                      child: _HidingPlace(index: i),
                                    ),
                            ),
                          for (var i = 0; i < 3; i++)
                            Positioned(
                              right: 40,
                              top: 50 + i * (height - 70) / 3,
                              child: DragTarget<int>(
                                onWillAcceptWithDetails: (details) =>
                                    details.data == i,
                                onAcceptWithDetails: (_) => _rescue(i),
                                builder: (context, candidates, _) =>
                                    _MotherFish(
                                      color: _colors[i],
                                      happy: _rescued.contains(i),
                                      highlighted: candidates.isNotEmpty,
                                    ),
                              ),
                            ),
                          Positioned.fill(child: _guide(constraints.biggest)),
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 10,
                            child: Center(
                              child: HintPill(
                                text: _revealed.length < 3
                                    ? 'Mercanı, yosunu ve kabuğu aç'
                                    : 'Renkleri eşleştir: ${_rescued.length}/3',
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
            if (_done)
              Positioned.fill(
                child: CompletionCard(
                  message: 'Aileler buluştu!',
                  detail: 'Bütün yavru balıklar sevinçle annelerine kavuştu.',
                  onContinue: () => Navigator.pop(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HidingPlace extends StatefulWidget {
  const _HidingPlace({required this.index});

  final int index;

  @override
  State<_HidingPlace> createState() => _HidingPlaceState();
}

class _HidingPlaceState extends State<_HidingPlace>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wiggle = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 1700 + widget.index * 300),
  )..repeat();

  @override
  void dispose() {
    _wiggle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const places = [SeaItem.coralBush, SeaItem.seaweed, SeaItem.clam];
    return AnimatedBuilder(
      animation: _wiggle,
      builder: (context, child) {
        // Saklanan yavru arada bir saklandığı yeri kıpırdatır: bir ipucu.
        final v = _wiggle.value;
        final shake = v > .8 ? math.sin(v * 60) * .07 : 0.0;
        return Transform.rotate(
          angle: shake,
          alignment: Alignment.bottomCenter,
          child: child,
        );
      },
      child: SizedBox(
        width: 130,
        height: 130,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              right: 4,
              top: 30,
              child: SeaCreatureView(
                kind: CreatureKind.fish,
                color: _FishRescuePageState._colors[widget.index],
                size: 46,
              ),
            ),
            SeaItemArt(places[widget.index], size: 130),
          ],
        ),
      ),
    );
  }
}

class _Fish extends StatelessWidget {
  const _Fish({required this.color, this.size = 100});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: SeaCreatureView(kind: CreatureKind.fish, color: color, size: size),
    );
  }
}

class _MotherFish extends StatelessWidget {
  const _MotherFish({
    required this.color,
    required this.happy,
    required this.highlighted,
  });

  final Color color;
  final bool happy;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: highlighted ? 1.12 : 1,
      duration: const Duration(milliseconds: 150),
      child: Container(
        width: 250,
        height: 150,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: highlighted ? .55 : .3),
          borderRadius: BorderRadius.circular(75),
          border: Border.all(
            color: highlighted ? OceanColors.yellow : color,
            width: 5,
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              right: 0,
              top: -10,
              child: SeaCreatureView(
                kind: CreatureKind.fish,
                color: color,
                size: 170,
                happy: happy,
              ),
            ),
            // Kurtarılan yavru annesinin yanında mutlulukla yüzer.
            if (happy)
              Positioned(
                left: 6,
                top: 40,
                child: SeaCreatureView(
                  kind: CreatureKind.fish,
                  color: color,
                  size: 78,
                  happy: true,
                ),
              )
            else
              Positioned(
                left: 22,
                top: 48,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .9),
                      width: 3,
                    ),
                  ),
                  child: Icon(Icons.add_rounded, color: color, size: 34),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
