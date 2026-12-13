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

enum _KitchenStage { ingredients, stirring, serving, done }

class OceanKitchenPage extends StatefulWidget {
  const OceanKitchenPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<OceanKitchenPage> createState() => _OceanKitchenPageState();
}

class _OceanKitchenPageState extends State<OceanKitchenPage> {
  _KitchenStage _stage = _KitchenStage.ingredients;
  final _ingredients = <int>{};
  Offset? _last;
  double _stirTravel = 0;
  bool _done = false;

  String get _hint => switch (_stage) {
    _KitchenStage.ingredients => 'Üç malzemeyi büyük kaseye sürükle',
    _KitchenStage.stirring => 'Kaşığı kasenin içinde daireler çizerek gezdir',
    _KitchenStage.serving => 'Yemeği aç deniz arkadaşına götür',
    _KitchenStage.done => 'Deniz yosunu pizzası hazır!',
  };

  void _addIngredient(int id) {
    AudioService.instance.play(Sfx.drop);
    setState(() {
      _ingredients.add(id);
      if (_ingredients.length == 3) _stage = _KitchenStage.stirring;
    });
  }

  void _stir(DragUpdateDetails details, Size size) {
    AudioService.instance.play(Sfx.foam, volume: .6, gapMs: 420);
    final p = details.localPosition;
    final previous = _last;
    _last = p;
    final bowl = Rect.fromCenter(
      center: Offset(size.width * .5, size.height * .56),
      width: size.width * .34,
      height: size.height * .48,
    );
    if (previous != null && bowl.contains(p)) {
      _stirTravel += (p - previous).distance;
      if (_stirTravel > 750) _stage = _KitchenStage.serving;
    }
    setState(() {});
  }

  Widget _guide(Size size) {
    final bowl = Offset(size.width * .51, size.height * .48);
    switch (_stage) {
      case _KitchenStage.ingredients:
        final gap = (size.height - 100 - 3 * 64) / 4;
        for (var i = 0; i < 3; i++) {
          if (_ingredients.contains(i)) continue;
          return GuideHand.drag(
            key: ValueKey(i),
            from: Offset(120, 70 + gap * (i + 1) + 64 * i + 32),
            to: bowl,
          );
        }
        return const SizedBox.shrink();
      case _KitchenStage.stirring:
        return GuideHand.rub(
          at: bowl,
          width: size.width * .2,
          visible: _last == null,
        );
      case _KitchenStage.serving:
        return GuideHand.drag(
          from: Offset(size.width * .37 + 95, size.height - 25 - 60),
          to: Offset(size.width - 55 - 90, size.height * .27 + 90),
        );
      case _KitchenStage.done:
        return const SizedBox.shrink();
    }
  }

  Future<void> _serve() async {
    if (_done) return;
    await GameServicesScope.of(context).completeRegion(widget.region);
    if (mounted) {
      setState(() {
        _done = true;
        _stage = _KitchenStage.done;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const ingredientData = [
      (SeaItem.seaweedLeaf, 'Yosun', Color(0xFF5BBE70)),
      (SeaItem.berry, 'Meyve', Color(0xFFFF6D7D)),
      (SeaItem.cheese, 'Peynir', Color(0xFFFFC23D)),
    ];
    return Scaffold(
      body: OceanBackdrop(
        depth: 5.7,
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
                        onPanUpdate: _stage == _KitchenStage.stirring
                            ? (details) => _stir(details, size)
                            : null,
                        onPanEnd: (_) => setState(() => _last = null),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _KitchenPainter(
                                  _stirTravel,
                                  _ingredients.toSet(),
                                ),
                              ),
                            ),
                            if (_stage == _KitchenStage.ingredients)
                              Positioned(
                                left: 40,
                                top: 70,
                                bottom: 30,
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    for (
                                      var i = 0;
                                      i < ingredientData.length;
                                      i++
                                    )
                                      if (!_ingredients.contains(i))
                                        Draggable<int>(
                                          data: i,
                                          feedback: _IngredientChip(
                                            data: ingredientData[i],
                                          ),
                                          childWhenDragging: const SizedBox(
                                            width: 160,
                                            height: 64,
                                          ),
                                          child: _IngredientChip(
                                            data: ingredientData[i],
                                          ),
                                        )
                                      else
                                        const SizedBox(width: 160, height: 64),
                                  ],
                                ),
                              ),
                            if (_stage == _KitchenStage.ingredients)
                              Positioned(
                                left: size.width * .34,
                                top: size.height * .23,
                                child: DragTarget<int>(
                                  onWillAcceptWithDetails: (details) =>
                                      !_ingredients.contains(details.data),
                                  onAcceptWithDetails: (details) =>
                                      _addIngredient(details.data),
                                  builder: (context, candidates, _) =>
                                      Container(
                                        width: size.width * .34,
                                        height: size.height * .5,
                                        decoration: BoxDecoration(
                                          color: candidates.isEmpty
                                              ? Colors.transparent
                                              : OceanColors.yellow.withValues(
                                                  alpha: .25,
                                                ),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                ),
                              ),
                            if (_stage == _KitchenStage.serving)
                              Positioned(
                                left: size.width * .37,
                                bottom: 25,
                                child: Draggable<String>(
                                  data: 'dish',
                                  feedback: const _Dish(),
                                  childWhenDragging: const SizedBox(
                                    width: 190,
                                    height: 110,
                                  ),
                                  child: const _Dish(),
                                ),
                              ),
                            if (_stage == _KitchenStage.serving ||
                                _stage == _KitchenStage.done)
                              Positioned(
                                right: 55,
                                top: size.height * .27,
                                child: DragTarget<String>(
                                  onWillAcceptWithDetails: (details) =>
                                      details.data == 'dish',
                                  onAcceptWithDetails: (_) => _serve(),
                                  builder: (context, candidates, _) =>
                                      _HungryFriend(
                                        highlighted: candidates.isNotEmpty,
                                        fed: _done,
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
                          ],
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
                  message: 'Nefis oldu!',
                  detail:
                      'Deniz arkadaşın yemeği çok sevdi ve mutlulukla dans ediyor.',
                  onContinue: () => Navigator.pop(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _IngredientChip extends StatelessWidget {
  const _IngredientChip({required this.data});

  final (SeaItem, String, Color) data;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 170,
        height: 78,
        padding: const EdgeInsets.only(left: 6, right: 14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .92),
          borderRadius: BorderRadius.circular(39),
          border: Border.all(color: data.$3, width: 4),
          boxShadow: const [BoxShadow(color: Color(0x33002D43), blurRadius: 8)],
        ),
        child: Row(
          children: [
            SeaItemArt(data.$1, size: 66),
            const SizedBox(width: 6),
            Text(
              data.$2,
              style: const TextStyle(
                color: OceanColors.ink,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dish extends StatelessWidget {
  const _Dish();

  @override
  Widget build(BuildContext context) {
    return const Material(
      color: Colors.transparent,
      child: SizedBox(
        width: 190,
        height: 130,
        child: CustomPaint(painter: _PizzaPainter()),
      ),
    );
  }
}

/// Deniz yosunu pizzası: tabağın üstünde peynir, yosun ve meyve.
class _PizzaPainter extends CustomPainter {
  const _PizzaPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.drawOval(
      Rect.fromCenter(center: c + const Offset(0, 8), width: 186, height: 108),
      Paint()..color = const Color(0x33002D43),
    );
    canvas.drawOval(
      Rect.fromCenter(center: c, width: 186, height: 108),
      Paint()..color = Colors.white,
    );
    canvas.drawOval(
      Rect.fromCenter(center: c, width: 186, height: 108),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = const Color(0xFF70BDD6),
    );
    final crust = Rect.fromCenter(center: c, width: 140, height: 78);
    canvas.drawOval(
      crust,
      shaded(crust, const Color(0xFFF7C977), const Color(0xFFD4913E)),
    );
    canvas.drawOval(
      crust.deflate(9),
      shaded(crust, const Color(0xFFFFEA8A), const Color(0xFFF5B83A)),
    );
    final leaf = Paint()..color = const Color(0xFF3FAE66);
    for (final o in const [Offset(-34, -8), Offset(18, -18), Offset(30, 10)]) {
      canvas.drawOval(
        Rect.fromCenter(center: c + o, width: 22, height: 11),
        leaf,
      );
    }
    final berry = Paint()..color = const Color(0xFFE8455F);
    for (final o in const [Offset(-12, 12), Offset(6, -4), Offset(-24, -22)]) {
      canvas.drawCircle(c + o, 7, berry);
      canvas.drawCircle(
        c + o + const Offset(-2, -2),
        2,
        Paint()..color = Colors.white70,
      );
    }
    paintSparkle(canvas, c + const Offset(56, -40), 10);
  }

  @override
  bool shouldRepaint(covariant _PizzaPainter oldDelegate) => false;
}

class _HungryFriend extends StatelessWidget {
  const _HungryFriend({required this.highlighted, required this.fed});

  final bool highlighted;
  final bool fed;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: highlighted ? 1.12 : 1,
      duration: const Duration(milliseconds: 150),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: highlighted ? .5 : .25),
              shape: BoxShape.circle,
              border: Border.all(
                color: highlighted ? OceanColors.yellow : Colors.white,
                width: 5,
              ),
            ),
          ),
          SeaCreatureView(
            kind: CreatureKind.puffer,
            color: const Color(0xFFFFB347),
            size: 200,
            happy: fed || highlighted,
          ),
          if (fed)
            const Positioned(
              bottom: -10,
              child: _SpeechBubble(text: 'Mmm, nefis!'),
            ),
        ],
      ),
    );
  }
}

class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: OceanColors.coral, width: 3),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: OceanColors.coral,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _KitchenPainter extends CustomPainter {
  const _KitchenPainter(this.stirTravel, this.ingredients);

  final double stirTravel;
  final Set<int> ingredients;

  static const _goal = 750.0;

  @override
  void paint(Canvas canvas, Size size) {
    final table = Rect.fromLTWH(
      0,
      size.height * .72,
      size.width,
      size.height * .28,
    );
    canvas.drawRect(
      table,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE4B57A), Color(0xFFC48E55)],
        ).createShader(table),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, table.top, size.width, 8),
      Paint()..color = const Color(0xFFF2CF9A),
    );
    final bowl = Rect.fromCenter(
      center: Offset(size.width * .5, size.height * .56),
      width: size.width * .34,
      height: size.height * .48,
    );
    canvas.drawOval(
      bowl.shift(const Offset(0, 12)),
      Paint()..color = const Color(0x33002D43),
    );
    canvas.drawOval(
      bowl,
      shaded(bowl, const Color(0xFFFFFFFF), const Color(0xFFB8DDEB)),
    );
    final inner = bowl.deflate(20);
    final mix = (stirTravel / _goal).clamp(0.0, 1.0);
    canvas.drawOval(
      inner,
      Paint()
        ..color = Color.lerp(
          const Color(0xFFE5F4F8),
          const Color(0xFFFFD462),
          ingredients.isEmpty ? 0 : .45 + mix * .55,
        )!,
    );
    // Kasedeki malzemeler karıştırdıkça dönerek birbirine karışır.
    final angle = stirTravel * .012;
    final rnd = math.Random(4);
    for (final id in ingredients) {
      for (var k = 0; k < 6; k++) {
        final a = angle + k * math.pi / 3 + id * .7 + rnd.nextDouble() * .4;
        final rad = .18 + ((k + id) % 3) * .1;
        final p =
            inner.center +
            Offset(
              math.cos(a) * inner.width * rad,
              math.sin(a) * inner.height * rad,
            );
        switch (id) {
          case 0:
            canvas.drawOval(
              Rect.fromCenter(center: p, width: 26, height: 12),
              Paint()..color = const Color(0xFF3FAE66),
            );
          case 1:
            canvas.drawCircle(p, 8, Paint()..color = const Color(0xFFE8455F));
          default:
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromCenter(center: p, width: 16, height: 14),
                const Radius.circular(3),
              ),
              Paint()..color = const Color(0xFFFFE27A),
            );
        }
      }
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: bowl.topCenter + Offset(-bowl.width * .18, bowl.height * .12),
        width: bowl.width * .2,
        height: bowl.height * .06,
      ),
      Paint()..color = Colors.white70,
    );
    if (stirTravel > 0 && mix < 1) {
      final spoon =
          inner.center +
          Offset(
            math.cos(angle * 2.4) * inner.width * .25,
            math.sin(angle * 2.4) * inner.height * .2,
          );
      canvas.drawLine(
        spoon,
        spoon - const Offset(65, 120),
        Paint()
          ..color = const Color(0xFF9B6C4C)
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawOval(
        Rect.fromCenter(center: spoon, width: 34, height: 22),
        Paint()..color = const Color(0xFFB07D58),
      );
    }
    if (ingredients.length == 3) {
      // Karıştırma ilerlemesi: kasenin etrafında dolan yıldızlı halka.
      final ring = bowl.inflate(14);
      canvas.drawArc(
        ring,
        -math.pi / 2,
        math.pi * 2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..color = Colors.white.withValues(alpha: .35),
      );
      canvas.drawArc(
        ring,
        -math.pi / 2,
        math.pi * 2 * mix,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round
          ..color = OceanColors.yellow,
      );
      if (mix >= 1) {
        for (var i = 0; i < 6; i++) {
          final a = i / 6 * math.pi * 2;
          paintSparkle(
            canvas,
            inner.center +
                Offset(
                  math.cos(a) * inner.width * .4,
                  math.sin(a) * inner.height * .4,
                ),
            12,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _KitchenPainter oldDelegate) =>
      oldDelegate.stirTravel != stirTravel ||
      oldDelegate.ingredients.length != ingredients.length;
}
