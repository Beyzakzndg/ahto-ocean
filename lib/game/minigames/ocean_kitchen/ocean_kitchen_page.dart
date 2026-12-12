import 'package:material_ui/material_ui.dart';

import '../../../app/ocean_theme.dart';
import '../../../models/ocean_region.dart';
import '../../../services/progress_service.dart';
import '../../../widgets/completion_card.dart';
import '../../../widgets/game_chrome.dart';
import '../../../widgets/ocean_backdrop.dart';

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
    setState(() {
      _ingredients.add(id);
      if (_ingredients.length == 3) _stage = _KitchenStage.stirring;
    });
  }

  void _stir(DragUpdateDetails details, Size size) {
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

  Future<void> _serve() async {
    if (_done) return;
    await ProgressScope.of(context).completeRegion(widget.region.id);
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
      (Icons.grass_rounded, 'Yosun', Color(0xFF5BBE70)),
      (Icons.circle, 'Meyve', Color(0xFFFF6D7D)),
      (Icons.star_rounded, 'Peynir', Color(0xFFFFD153)),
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
                        onPanEnd: (_) => _last = null,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _KitchenPainter(_stirTravel),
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
                            if (_stage == _KitchenStage.serving)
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
                                      ),
                                ),
                              ),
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

  final (IconData, String, Color) data;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 160,
        height: 64,
        decoration: BoxDecoration(
          color: data.$3,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: Colors.white, width: 3),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(data.$1, color: Colors.white, size: 32),
            const SizedBox(width: 8),
            Text(
              data.$2,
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

class _Dish extends StatelessWidget {
  const _Dish();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 190,
        height: 110,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(55),
          border: Border.all(color: const Color(0xFF70BDD6), width: 6),
        ),
        child: const Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.circle, color: Color(0xFFE9B74F), size: 82),
            Icon(Icons.grass_rounded, color: Color(0xFF4FAF64), size: 52),
            Positioned(
              right: 50,
              top: 28,
              child: Icon(Icons.circle, color: Color(0xFFFF6C76), size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

class _HungryFriend extends StatelessWidget {
  const _HungryFriend({required this.highlighted});

  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: highlighted ? 1.12 : 1,
      duration: const Duration(milliseconds: 150),
      child: Container(
        width: 170,
        height: 170,
        decoration: BoxDecoration(
          color: const Color(0xFF87DCE5),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 5),
        ),
        child: const Icon(
          Icons.sentiment_very_satisfied_rounded,
          color: OceanColors.ink,
          size: 105,
        ),
      ),
    );
  }
}

class _KitchenPainter extends CustomPainter {
  const _KitchenPainter(this.stirTravel);

  final double stirTravel;

  @override
  void paint(Canvas canvas, Size size) {
    final table = Rect.fromLTWH(
      0,
      size.height * .72,
      size.width,
      size.height * .28,
    );
    canvas.drawRect(table, Paint()..color = const Color(0xFFD9A76D));
    final bowl = Rect.fromCenter(
      center: Offset(size.width * .5, size.height * .56),
      width: size.width * .34,
      height: size.height * .48,
    );
    canvas.drawOval(bowl, Paint()..color = const Color(0xFFEFFAFF));
    canvas.drawOval(bowl.deflate(20), Paint()..color = const Color(0xFFFFD462));
    if (stirTravel > 0) {
      final angle = stirTravel * .03;
      final center =
          bowl.center +
          Offset(
            mathCos(angle) * bowl.width * .18,
            mathSin(angle) * bowl.height * .14,
          );
      canvas.drawLine(
        center,
        center - const Offset(65, 120),
        Paint()
          ..color = const Color(0xFF9B6C4C)
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  double mathCos(double value) => _trig(value, true);
  double mathSin(double value) => _trig(value, false);
  double _trig(double value, bool cosine) {
    // Small local approximation keeps this painter dependency-free.
    final wrapped = value % 6.283185307179586;
    final shifted = cosine ? wrapped + 1.5707963267948966 : wrapped;
    final x =
        ((shifted + 3.141592653589793) % 6.283185307179586) - 3.141592653589793;
    return 1.27323954 * x - .405284735 * x.abs() * x;
  }

  @override
  bool shouldRepaint(covariant _KitchenPainter oldDelegate) =>
      oldDelegate.stirTravel != stirTravel;
}
