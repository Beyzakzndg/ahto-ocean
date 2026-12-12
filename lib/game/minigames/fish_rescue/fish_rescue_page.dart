import 'package:material_ui/material_ui.dart';

import '../../../app/ocean_theme.dart';
import '../../../models/ocean_region.dart';
import '../../../services/progress_service.dart';
import '../../../widgets/completion_card.dart';
import '../../../widgets/game_chrome.dart';
import '../../../widgets/ocean_backdrop.dart';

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
    setState(() => _rescued.add(id));
    if (_rescued.length == 3) {
      await ProgressScope.of(context).completeRegion(widget.region.id);
      if (mounted) setState(() => _done = true);
    }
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
                              left: 70 + i * 150,
                              top: 90 + (i.isOdd ? height * .27 : 0),
                              child: _revealed.contains(i)
                                  ? (_rescued.contains(i)
                                        ? const SizedBox(
                                            width: 115,
                                            height: 115,
                                          )
                                        : Draggable<int>(
                                            data: i,
                                            feedback: _Fish(
                                              color: _colors[i],
                                              size: 105,
                                            ),
                                            childWhenDragging: const SizedBox(
                                              width: 115,
                                              height: 115,
                                            ),
                                            child: _Fish(color: _colors[i]),
                                          ))
                                  : GestureDetector(
                                      onTap: () =>
                                          setState(() => _revealed.add(i)),
                                      onPanEnd: (_) =>
                                          setState(() => _revealed.add(i)),
                                      child: _HidingPlace(index: i),
                                    ),
                            ),
                          for (var i = 0; i < 3; i++)
                            Positioned(
                              right: 65,
                              top: 42 + i * (height - 70) / 3,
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

class _HidingPlace extends StatelessWidget {
  const _HidingPlace({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final icons = [
      Icons.filter_vintage_rounded,
      Icons.grass_rounded,
      Icons.waves_rounded,
    ];
    final colors = [
      const Color(0xFFFF7A68),
      const Color(0xFF4CAA70),
      const Color(0xFFFFAA7A),
    ];
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        color: colors[index].withValues(alpha: .88),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 4),
      ),
      child: Icon(icons[index], color: Colors.white, size: 70),
    );
  }
}

class _Fish extends StatelessWidget {
  const _Fish({required this.color, this.size = 115});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _FishPainter(color)),
      ),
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
        width: 165,
        height: 105,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .9),
          borderRadius: BorderRadius.circular(50),
          border: Border.all(color: color, width: 5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 90,
              height: 85,
              child: CustomPaint(painter: _FishPainter(color)),
            ),
            Icon(
              happy ? Icons.favorite_rounded : Icons.add_circle_outline_rounded,
              color: happy ? OceanColors.coral : color,
              size: 35,
            ),
          ],
        ),
      ),
    );
  }
}

class _FishPainter extends CustomPainter {
  const _FishPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromCenter(
      center: Offset(size.width * .48, size.height * .5),
      width: size.width * .63,
      height: size.height * .42,
    );
    canvas.drawOval(body, Paint()..color = color);
    final tail = Path()
      ..moveTo(size.width * .72, size.height * .5)
      ..lineTo(size.width * .96, size.height * .28)
      ..lineTo(size.width * .96, size.height * .72)
      ..close();
    canvas.drawPath(tail, Paint()..color = color.withValues(alpha: .9));
    canvas.drawCircle(
      Offset(size.width * .28, size.height * .43),
      size.width * .055,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(size.width * .275, size.height * .43),
      size.width * .026,
      Paint()..color = OceanColors.ink,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(size.width * .3, size.height * .55),
        width: size.width * .16,
        height: size.height * .12,
      ),
      0,
      2.7,
      false,
      Paint()
        ..color = OceanColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _FishPainter oldDelegate) => false;
}
