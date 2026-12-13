import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/guide_hand.dart';
import '../../../widgets/sea_art.dart';
import '../common/mini_game_shell.dart';

/// Deniz Yıldızı Eşleştirme: deniz yıldızı kartlarını çevir, aynı resmi
/// bul (hafıza). Yanlış eşleşmede ceza yok; kartlar nazikçe geri döner.
class StarMatchPage extends StatefulWidget {
  const StarMatchPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<StarMatchPage> createState() => _StarMatchPageState();
}

class _StarMatchPageState extends State<StarMatchPage> {
  static const _faces = [
    SeaItem.pearl,
    SeaItem.clam,
    SeaItem.goldenKey,
    SeaItem.seashell,
    SeaItem.coralJewel,
    SeaItem.berry,
  ];
  late final List<SeaItem> _cards;
  final _open = <int>{};
  final _matched = <int>{};
  bool _busy = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _cards = [..._faces, ..._faces]..shuffle(math.Random());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _flip(int i) {
    if (_busy || _open.contains(i) || _matched.contains(i)) return;
    AudioService.instance.play(Sfx.swoosh, volume: .6);
    setState(() => _open.add(i));
    if (_open.length < 2) return;
    final [a, b] = _open.toList();
    if (_cards[a] == _cards[b]) {
      _timer = Timer(const Duration(milliseconds: 380), () {
        AudioService.instance.play(Sfx.sparkle);
        AudioService.instance.play(Sfx.giggle, volume: .6);
        setState(() {
          _matched.addAll(_open);
          _open.clear();
        });
      });
    } else {
      _busy = true;
      _timer = Timer(const Duration(milliseconds: 950), () {
        AudioService.instance.play(Sfx.hmm, volume: .6);
        setState(() {
          _open.clear();
          _busy = false;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MiniGameShell(
      region: widget.region,
      done: _matched.length == _cards.length,
      progress: _matched.length / _cards.length,
      depth: 2.6,
      doneMessage: 'Hepsini buldun!',
      doneDetail: 'Ne güçlü bir hafızan var!',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 18),
        child: LayoutBuilder(
          builder: (context, c) {
            const cols = 4;
            const rows = 3;
            final cell = math.min(c.maxWidth / cols, c.maxHeight / rows);
            final gridW = cell * cols;
            final gridH = cell * rows;
            final ox = (c.maxWidth - gridW) / 2;
            final oy = (c.maxHeight - gridH) / 2;
            return Stack(
              children: [
                for (var i = 0; i < _cards.length; i++)
                  Positioned(
                    left: ox + (i % cols) * cell,
                    top: oy + (i ~/ cols) * cell,
                    width: cell,
                    height: cell,
                    child: Padding(
                      padding: EdgeInsets.all(cell * .06),
                      child: GestureDetector(
                        key: Key('card_$i'),
                        onTap: () => _flip(i),
                        child: _Card(
                          face: _cards[i],
                          open: _open.contains(i) || _matched.contains(i),
                          matched: _matched.contains(i),
                        ),
                      ),
                    ),
                  ),
                if (_matched.isEmpty && _open.isEmpty)
                  Positioned.fill(
                    child: GuideHand.tap(
                      at: Offset(ox + cell * .5, oy + cell * .5),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.face, required this.open, required this.matched});

  final SeaItem face;
  final bool open;
  final bool matched;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: open ? 1 : 0),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOut,
      builder: (context, v, _) {
        final showFace = v > .5;
        final angle = v * math.pi;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .0012)
            ..rotateY(angle),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()..rotateY(showFace ? math.pi : 0),
            child: AnimatedScale(
              scale: matched ? 1.04 : 1,
              duration: const Duration(milliseconds: 300),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: showFace
                        ? [Colors.white, const Color(0xFFE3F6FF)]
                        : [const Color(0xFFFF9F7A), const Color(0xFFE8596B)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: matched ? const Color(0xFFFFD34C) : Colors.white,
                    width: matched ? 6 : 4,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33002B40),
                      blurRadius: 10,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: showFace
                    ? Padding(
                        padding: const EdgeInsets.all(10),
                        child: FittedBox(child: SeaItemArt(face, size: 100)),
                      )
                    : const CustomPaint(painter: _StarBackPainter()),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Kart arkası: kabarık deniz yıldızı.
class _StarBackPainter extends CustomPainter {
  const _StarBackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * .36;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? r : r * .48;
      final p = c + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.3, -.4),
          colors: const [Color(0xFFFFE8A0), Color(0xFFFFB347)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFD9822B),
    );
    final dot = Paint()..color = const Color(0xFFFFF6D8);
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 5;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * r * .55, 4, dot);
    }
    canvas.drawCircle(c, 6, dot);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
