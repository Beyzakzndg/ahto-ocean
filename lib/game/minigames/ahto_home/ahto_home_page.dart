import 'package:material_ui/material_ui.dart';

import '../../../app/ocean_theme.dart';
import '../../../models/ocean_region.dart';
import '../../../services/progress_service.dart';
import '../../../widgets/completion_card.dart';
import '../../../widgets/game_chrome.dart';

class AhtoHomePage extends StatefulWidget {
  const AhtoHomePage({
    super.key,
    required this.region,
    this.openedFromMenu = false,
  });

  final OceanRegion region;
  final bool openedFromMenu;

  @override
  State<AhtoHomePage> createState() => _AhtoHomePageState();
}

class _AhtoHomePageState extends State<AhtoHomePage> {
  static const _items = <String, (IconData, Color, String)>{
    'shell_lamp': (Icons.light_rounded, Color(0xFFFFD35E), 'Kabuk lamba'),
    'coral_chair': (Icons.chair_rounded, Color(0xFFFF7B70), 'Mercan koltuk'),
    'toy_dolphin': (Icons.toys_rounded, Color(0xFF62CDE0), 'Yunus oyuncak'),
    'pearl_clock': (Icons.watch_later_rounded, Color(0xFFB694DE), 'İnci saat'),
    'plant': (Icons.spa_rounded, Color(0xFF63BD72), 'Su bitkisi'),
  };

  final _roomKey = GlobalKey();
  Map<String, Offset>? _positions;
  Size _roomSize = Size.zero;
  bool _done = false;
  bool _completing = false;

  Map<String, Offset> _ensurePositions(ProgressService progress) {
    return _positions ??= Map<String, Offset>.of(progress.decorations);
  }

  void _placeFromShelf(
    String id,
    Offset globalOffset,
    ProgressService progress,
  ) {
    final box = _roomKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || _roomSize.isEmpty) return;
    final local = box.globalToLocal(globalOffset);
    final normalized = Offset(
      (local.dx / _roomSize.width).clamp(.08, .92),
      (local.dy / _roomSize.height).clamp(.12, .82),
    );
    setState(() => _ensurePositions(progress)[id] = normalized);
    progress.moveDecoration(id, normalized);
    _checkCompletion(progress);
  }

  void _movePlaced(String id, Offset delta, ProgressService progress) {
    if (_roomSize.isEmpty) return;
    final current = _ensurePositions(progress)[id] ?? const Offset(.5, .5);
    final next = Offset(
      (current.dx + delta.dx / _roomSize.width).clamp(.08, .92),
      (current.dy + delta.dy / _roomSize.height).clamp(.12, .82),
    );
    setState(() => _positions![id] = next);
  }

  void _savePlaced(String id, ProgressService progress) {
    final position = _ensurePositions(progress)[id];
    if (position != null) progress.moveDecoration(id, position);
    _checkCompletion(progress);
  }

  Future<void> _checkCompletion(ProgressService progress) async {
    if (_completing ||
        widget.openedFromMenu ||
        !progress.isUnlocked(widget.region.id) ||
        _ensurePositions(progress).length < 3) {
      return;
    }
    _completing = true;
    await progress.completeRegion(widget.region.id);
    if (mounted) setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) {
    final progress = ProgressScope.of(context);
    final positions = _ensurePositions(progress);
    final availableCount = (3 + progress.completedRegions.length ~/ 2).clamp(
      3,
      _items.length,
    );
    final available = _items.entries.take(availableCount).toList();

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _HomePainter())),
          Column(
            children: [
              GameTopBar(
                title: widget.region.title,
                subtitle: widget.openedFromMenu
                    ? 'Eşyaları sürükleyip yerleştir; düzenin otomatik kaydedilir'
                    : 'En az üç eşyayı odana yerleştir',
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    _roomSize = Size(
                      constraints.maxWidth,
                      constraints.maxHeight - 105,
                    );
                    return Column(
                      children: [
                        Expanded(
                          child: DragTarget<String>(
                            key: _roomKey,
                            onWillAcceptWithDetails: (details) =>
                                _items.containsKey(details.data),
                            onAcceptWithDetails: (details) => _placeFromShelf(
                              details.data,
                              details.offset,
                              progress,
                            ),
                            builder: (context, candidates, _) => Stack(
                              children: [
                                Positioned(
                                  left: constraints.maxWidth * .09,
                                  bottom: 5,
                                  child: Image.asset(
                                    'assets/characters/ahto.png',
                                    width: 180,
                                    height: 180,
                                    fit: BoxFit.contain,
                                    filterQuality: FilterQuality.medium,
                                  ),
                                ),
                                for (final entry in positions.entries)
                                  Positioned(
                                    left:
                                        entry.value.dx * constraints.maxWidth -
                                        42,
                                    top: entry.value.dy * _roomSize.height - 42,
                                    child: GestureDetector(
                                      onPanUpdate: (details) => _movePlaced(
                                        entry.key,
                                        details.delta,
                                        progress,
                                      ),
                                      onPanEnd: (_) =>
                                          _savePlaced(entry.key, progress),
                                      child: _DecorationTile(
                                        item: _items[entry.key]!,
                                        placed: true,
                                      ),
                                    ),
                                  ),
                                if (candidates.isNotEmpty)
                                  Positioned.fill(
                                    child: IgnorePointer(
                                      child: Container(
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: OceanColors.yellow,
                                            width: 7,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            30,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  top: 8,
                                  child: Center(
                                    child: HintPill(
                                      text: positions.isEmpty
                                          ? 'Aşağıdaki eşyalardan birini eve sürükle'
                                          : '${positions.length} eşya yerleştirildi • Taşımak için eşyayı sürükle',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          height: 105,
                          margin: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFFF1D6A0,
                            ).withValues(alpha: .95),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: Colors.white, width: 4),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              const Text(
                                'EŞYA RAFI',
                                style: TextStyle(
                                  color: OceanColors.ink,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              for (final entry in available)
                                Draggable<String>(
                                  data: entry.key,
                                  feedback: _DecorationTile(
                                    item: entry.value,
                                    placed: true,
                                  ),
                                  childWhenDragging: Opacity(
                                    opacity: .28,
                                    child: _DecorationTile(item: entry.value),
                                  ),
                                  child: _DecorationTile(item: entry.value),
                                ),
                            ],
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
                message: 'Yuvan çok güzel!',
                detail:
                    'Büyük Okyanus Macerası tamamlandı; düzenin güvenle kaydedildi.',
                onContinue: () => Navigator.pop(context),
              ),
            ),
        ],
      ),
    );
  }
}

class _DecorationTile extends StatelessWidget {
  const _DecorationTile({required this.item, this.placed = false});

  final (IconData, Color, String) item;
  final bool placed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Semantics(
        label: item.$3,
        child: Container(
          width: placed ? 85 : 72,
          height: placed ? 85 : 72,
          decoration: BoxDecoration(
            color: item.$2,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [
              BoxShadow(color: Color(0x33002D43), blurRadius: 8),
            ],
          ),
          child: Icon(item.$1, color: Colors.white, size: placed ? 50 : 42),
        ),
      ),
    );
  }
}

class _HomePainter extends CustomPainter {
  const _HomePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF65D6D3), Color(0xFF1683A3)],
        ).createShader(rect),
    );
    final room = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * .05,
        size.height * .14,
        size.width * .9,
        size.height * .7,
      ),
      const Radius.circular(90),
    );
    canvas.drawRRect(
      room,
      Paint()..color = const Color(0xFFFFE9C1).withValues(alpha: .92),
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(size.width * .55, size.height * .78),
        width: size.width * .78,
        height: size.height * .2,
      ),
      0,
      3.14,
      true,
      Paint()..color = const Color(0xFFD7A96C),
    );
    for (var i = 0; i < 3; i++) {
      final center = Offset(size.width * (.3 + i * .2), size.height * .34);
      canvas.drawCircle(center, 44, Paint()..color = const Color(0xFF3EAEC2));
      canvas.drawCircle(center, 34, Paint()..color = const Color(0xFF89E8E3));
      canvas.drawCircle(
        center - const Offset(12, 12),
        7,
        Paint()..color = Colors.white38,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HomePainter oldDelegate) => false;
}
