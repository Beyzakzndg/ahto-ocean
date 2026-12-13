import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/ocean_theme.dart';
import '../services/audio_service.dart';
import '../models/home_room.dart';
import '../models/sea_friend.dart';
import '../widgets/sea_friend_sprite.dart';
import '../models/shop_catalog.dart';
import '../services/game_services.dart';
import '../widgets/ahto_character.dart';
import '../widgets/coin_widgets.dart';
import '../widgets/dressed_ahto.dart';
import '../widgets/game_chrome.dart';
import '../widgets/sea_art.dart';
import '../widgets/shop_item_art.dart';
import 'market_screen.dart';

/// Ahto'nun evi: odalar, eşya yerleştirme ve Ahto ile etkileşim.
class HouseScreen extends StatefulWidget {
  const HouseScreen({super.key, this.initialRoom = HomeRoom.salon});

  final HomeRoom initialRoom;

  /// Yeni alınan bir eşyanın en çok yakışacağı oda.
  static HomeRoom suggestedRoom(ShopItem item) {
    if (item.category == ShopCategory.garden) return HomeRoom.garden;
    return switch (item.action) {
      HomeAction.sleep => HomeRoom.bedroom,
      HomeAction.eat => HomeRoom.kitchen,
      HomeAction.bath => HomeRoom.bathroom,
      HomeAction.play || HomeAction.music => HomeRoom.playroom,
      HomeAction.watch || HomeAction.none => HomeRoom.salon,
    };
  }

  @override
  State<HouseScreen> createState() => _HouseScreenState();
}

class _HouseScreenState extends State<HouseScreen> {
  late HomeRoom _room = widget.initialRoom;

  @override
  Widget build(BuildContext context) {
    final dressing = _room == HomeRoom.dressing;
    return SectionAudio(
      track: MusicTrack.home,
      child: Scaffold(
        backgroundColor: OceanColors.deep,
        body: Column(
          children: [
            GameTopBar(
              title: "Ahto'nun Evi",
              subtitle: dressing
                  ? 'Kıyafete dokun: Ahto giysin ya da çıkarsın'
                  : 'Eşyaları sürükle, Ahto\'ya veya eşyalara dokun',
              trailing: const CoinCounter(compact: true),
            ),
            const SizedBox(height: 8),
            _RoomTabs(room: _room, onSelect: (r) => setState(() => _room = r)),
            const SizedBox(height: 8),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: dressing
                    ? const _DressingRoom(key: ValueKey('dressing'))
                    : _RoomView(key: ValueKey(_room), room: _room),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomTabs extends StatelessWidget {
  const _RoomTabs({required this.room, required this.onSelect});

  final HomeRoom room;
  final ValueChanged<HomeRoom> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        children: [
          for (final r in HomeRoom.values)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: GestureDetector(
                key: Key('room_${r.name}'),
                onTap: () => onSelect(r),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: r == room ? r.floor : Colors.white,
                    borderRadius: BorderRadius.circular(27),
                    border: Border.all(
                      color: r == room ? Colors.white : r.floor,
                      width: 4,
                    ),
                  ),
                  child: Text(
                    r.title,
                    style: TextStyle(
                      color: r == room ? Colors.white : OceanColors.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Eşyaların konulduğu oda.
class _RoomView extends StatefulWidget {
  const _RoomView({super.key, required this.room});

  final HomeRoom room;

  @override
  State<_RoomView> createState() => _RoomViewState();
}

class _RoomViewState extends State<_RoomView> {
  static const _trayHeight = 128.0;
  static const _trayMargin = EdgeInsets.fromLTRB(16, 8, 16, 10);
  final _roomKey = GlobalKey();
  Offset _ahto = const Offset(.22, .7);
  bool _facingLeft = false;
  HomeAction? _activity;
  String? _activeItem;
  Timer? _timer;
  final _dragging = <String, Offset>{};
  bool _overTray = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _swimTo(Offset target) {
    final t = Offset(target.dx.clamp(.08, .92), target.dy.clamp(.35, .85));
    setState(() {
      _facingLeft = t.dx < _ahto.dx;
      _ahto = t;
      _activity = null;
      _activeItem = null;
    });
    AudioService.instance.play(Sfx.swoosh, volume: .5);
  }

  void _useItem(ShopItem item, Offset pos) {
    _timer?.cancel();
    final side = pos.dx > .5 ? -.16 : .16;
    _swimTo(Offset(pos.dx + side, pos.dy + .04));
    _timer = Timer(const Duration(milliseconds: 950), () {
      if (!mounted) return;
      setState(() {
        _facingLeft = side > 0;
        _activity = item.action;
        _activeItem = item.id;
      });
      AudioService.instance.play(switch (item.action) {
        HomeAction.sleep => Sfx.zzz,
        HomeAction.eat => Sfx.munch,
        HomeAction.bath => Sfx.splash,
        HomeAction.play || HomeAction.music => Sfx.sparkle,
        HomeAction.watch || HomeAction.none => Sfx.pop,
      });
      _timer = Timer(const Duration(seconds: 6), () {
        if (mounted) {
          setState(() {
            _activity = null;
            _activeItem = null;
          });
        }
      });
    });
  }

  Offset _toNormalized(Offset global, Size size) {
    final box = _roomKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return const Offset(.5, .6);
    final local = box.globalToLocal(global);
    return Offset(local.dx / size.width, local.dy / size.height);
  }

  @override
  Widget build(BuildContext context) {
    final inventory = GameServicesScope.of(context).inventory;
    final placements = inventory.placementsIn(widget.room);
    final stored = inventory.storedPlaceables;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(
          constraints.maxWidth,
          constraints.maxHeight - _trayHeight - _trayMargin.vertical,
        );
        final itemBase = size.height * .3;
        final entries = placements.entries.toList()
          ..sort((a, b) {
            final pa = _dragging[a.key] ?? a.value.position;
            final pb = _dragging[b.key] ?? b.value.position;
            return pa.dy.compareTo(pb.dy);
          });
        final ahtoSize = size.height * .42;
        return Column(
          children: [
            SizedBox(
              width: size.width,
              height: size.height,
              child: DragTarget<String>(
                key: _roomKey,
                onWillAcceptWithDetails: (d) =>
                    ShopCatalog.byId(d.data)?.placeable ?? false,
                onAcceptWithDetails: (d) {
                  AudioService.instance.play(Sfx.drop);
                  final center = d.offset + const Offset(55, 55);
                  inventory.place(
                    d.data,
                    widget.room,
                    _toNormalized(center, size),
                  );
                },
                builder: (context, candidates, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapUp: (d) => _swimTo(
                            Offset(
                              d.localPosition.dx / size.width,
                              d.localPosition.dy / size.height,
                            ),
                          ),
                          child: CustomPaint(painter: RoomPainter(widget.room)),
                        ),
                      ),
                      for (final e in entries)
                        _buildPlaced(e.key, e.value.position, size, itemBase),
                      for (final (i, f)
                          in inventory.guestsIn(widget.room).indexed)
                        _GuestSwimmer(
                          key: Key('guest_${f.name}'),
                          friend: f,
                          index: i,
                          roomSize: size,
                        ),
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeInOutCubic,
                        left: _ahto.dx * size.width - ahtoSize / 2,
                        top: _ahto.dy * size.height - ahtoSize * .62,
                        child: GestureDetector(
                          onTap: () {
                            AudioService.instance.play(Sfx.sparkle);
                            setState(() {
                              _activity = HomeAction.play;
                              _activeItem = null;
                            });
                          },
                          child: _AhtoWithActivity(
                            size: ahtoSize,
                            activity: _activity,
                            facingLeft: _facingLeft,
                          ),
                        ),
                      ),
                      if (candidates.isNotEmpty)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: OceanColors.yellow,
                                  width: 7,
                                ),
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        right: 12,
                        top: 12,
                        child: _GuestPanel(room: widget.room),
                      ),
                      if (placements.isEmpty)
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 14,
                          child: Center(
                            child: HintPill(
                              text: stored.isEmpty
                                  ? 'Ahto Market\'ten eşya alıp buraya koyabilirsin'
                                  : 'Aşağıdaki eşyaları odaya sürükle',
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            _Tray(
              height: _trayHeight,
              margin: _trayMargin,
              items: stored,
              highlight: _overTray,
            ),
          ],
        );
      },
    );
  }

  Widget _buildPlaced(String id, Offset saved, Size size, double base) {
    final item = ShopCatalog.byId(id)!;
    final pos = _dragging[id] ?? saved;
    final s = base * item.scale;
    final active = _activeItem == id;
    final animated =
        const {
          'tv',
          'aquarium',
          'fan',
          'fountain',
          'robot',
          'globe',
          'swing',
          'palm_tree',
          'mushroom',
          'garden_lamp',
          'star_garland',
          'bathtub',
          'kitchen_stove',
          'toy_train',
          'flower_bed',
          'computer',
          'rubber_duck',
        }.contains(id) ||
        active;
    return Positioned(
      left: pos.dx * size.width - s / 2,
      top: pos.dy * size.height - s / 2,
      child: GestureDetector(
        key: Key('placed_$id'),
        onTap: () => _useItem(item, pos),
        onPanStart: (_) {
          AudioService.instance.play(Sfx.pickup);
          setState(() => _dragging[id] = pos);
        },
        onPanUpdate: (d) => setState(() {
          final p =
              _dragging[id]! +
              Offset(d.delta.dx / size.width, d.delta.dy / size.height);
          _dragging[id] = Offset(p.dx.clamp(.04, .96), p.dy.clamp(.1, 1.3));
          _overTray = _dragging[id]!.dy > 1.02;
        }),
        onPanEnd: (_) {
          final p = _dragging.remove(id)!;
          final inventory = GameServicesScope.of(context).inventory;
          setState(() => _overTray = false);
          AudioService.instance.play(Sfx.drop);
          if (p.dy > 1.02) {
            inventory.returnToInventory(id);
          } else {
            inventory.place(
              id,
              widget.room,
              Offset(p.dx, p.dy.clamp(.15, .95)),
            );
          }
        },
        child: AnimatedScale(
          scale: _dragging.containsKey(id) ? 1.1 : 1,
          duration: const Duration(milliseconds: 120),
          child: ShopItemArt(id, size: s, animate: animated, active: active),
        ),
      ),
    );
  }
}

/// Envanter tepsisi: yerleştirilmemiş eşyalar.
class _Tray extends StatelessWidget {
  const _Tray({
    required this.height,
    required this.margin,
    required this.items,
    required this.highlight,
  });

  final double height;
  final EdgeInsets margin;
  final List<ShopItem> items;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      height: height,
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: highlight
            ? const Color(0xFFFFF1C2)
            : const Color(0xFFF1D6A0).withValues(alpha: .96),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: highlight ? OceanColors.yellow : Colors.white,
          width: 4,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              highlight
                  ? 'Bırak, geri koyalım'
                  : 'ENVANTER\n${items.length} eşya',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: OceanColors.ink,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Text(
                      'Bütün eşyalar yerinde! Yeni eşyalar için markete uğra.',
                      style: TextStyle(
                        color: OceanColors.ocean,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  )
                : ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final item in items)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 10,
                          ),
                          child: Draggable<String>(
                            key: Key('stored_${item.id}'),
                            data: item.id,
                            onDragStarted: () =>
                                AudioService.instance.play(Sfx.pickup),
                            feedback: Material(
                              color: Colors.transparent,
                              child: ShopItemArt(item.id, size: 110),
                            ),
                            childWhenDragging: const SizedBox(width: 90),
                            child: Container(
                              width: 90,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .8),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: item.category.color,
                                  width: 3,
                                ),
                              ),
                              child: ShopItemArt(item.id, size: 84),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(width: 8),
          _MarketShortcut(),
        ],
      ),
    );
  }
}

class _MarketShortcut extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MarketScreen()),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 16, 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFF6F61),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white, width: 3),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.storefront_rounded, color: Colors.white, size: 30),
            SizedBox(width: 6),
            Text(
              'Market',
              style: TextStyle(
                color: Colors.white,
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

/// Ahto ve yaptığı etkinliğin görsel ipuçları.
class _AhtoWithActivity extends StatelessWidget {
  const _AhtoWithActivity({
    required this.size,
    required this.activity,
    required this.facingLeft,
  });

  final double size;
  final HomeAction? activity;
  final bool facingLeft;

  @override
  Widget build(BuildContext context) {
    final mood = switch (activity) {
      null => AhtoMood.swim,
      HomeAction.sleep || HomeAction.watch => AhtoMood.idle,
      HomeAction.play => AhtoMood.celebrate,
      _ => AhtoMood.happy,
    };
    Widget ahto = DressedAhto(size: size, mood: mood, flip: facingLeft);
    if (activity == HomeAction.sleep) {
      ahto = Transform.rotate(angle: -.35, child: ahto);
    }
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ahto,
          if (activity != null)
            Positioned.fill(
              child: IgnorePointer(child: _ActivityEffect(activity!)),
            ),
        ],
      ),
    );
  }
}

class _ActivityEffect extends StatefulWidget {
  const _ActivityEffect(this.action);

  final HomeAction action;

  @override
  State<_ActivityEffect> createState() => _ActivityEffectState();
}

class _ActivityEffectState extends State<_ActivityEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              painter: _EffectPainter(widget.action, _c.value * 10),
            ),
          ),
        ),
        if (widget.action == HomeAction.eat)
          const Positioned(
            left: -40,
            right: -40,
            top: -34,
            child: Center(child: _Speech(icon: Icons.favorite_rounded)),
          ),
        if (widget.action == HomeAction.bath)
          const Positioned(
            left: -40,
            right: -40,
            top: -34,
            child: Center(child: _Speech(icon: Icons.bubble_chart_rounded)),
          ),
        if (widget.action == HomeAction.watch)
          const Positioned(
            left: -40,
            right: -40,
            top: -34,
            child: Center(child: _Speech(icon: Icons.star_rounded)),
          ),
        if (widget.action == HomeAction.none)
          const Positioned(
            left: -40,
            right: -40,
            top: -34,
            child: Center(child: _Speech(icon: Icons.favorite_rounded)),
          ),
      ],
    );
  }
}

/// Konuşmasız sevinç balonu (kalp, nota, yıldız...).
class _Speech extends StatelessWidget {
  const _Speech({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: .4, end: 1),
    duration: const Duration(milliseconds: 420),
    curve: Curves.elasticOut,
    builder: (context, v, child) => Transform.scale(scale: v, child: child),
    child: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: OceanColors.coral, width: 3),
      ),
      child: Icon(icon, color: OceanColors.coral, size: 30),
    ),
  );
}

class _EffectPainter extends CustomPainter {
  const _EffectPainter(this.action, this.t);

  final HomeAction action;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    switch (action) {
      case HomeAction.sleep:
        for (var i = 0; i < 3; i++) {
          final ph = (t * .4 + i / 3) % 1;
          final tp = TextPainter(
            text: TextSpan(
              text: 'Z',
              style: TextStyle(
                color: const Color(0xFF6A5AC8).withValues(alpha: 1 - ph),
                fontSize: s * (.1 + ph * .08),
                fontWeight: FontWeight.w900,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, Offset(s * (.62 + ph * .2), s * (.2 - ph * .3)));
        }
      case HomeAction.eat:
        // Ahto'nun ağzına doğru küçük lokmalar
        final bite = (t * .8) % 1;
        canvas.save();
        canvas.translate(s * (.62 - bite * .12), s * (.5 - bite * .06));
        SeaItemPainter(
          bite < .5 ? SeaItem.berry : SeaItem.cheese,
        ).paint(canvas, Size.square(s * .16 * (1 - bite * .5)));
        canvas.restore();
      case HomeAction.bath:
        for (var i = 0; i < 14; i++) {
          final ph = (t * .3 + i / 14) % 1;
          final x = s * (.15 + (i * 37 % 70) / 100) + math.sin(t + i) * 6;
          final y = s * (.85 - ph * .9);
          final r = s * (.025 + (i % 3) * .012);
          canvas.drawCircle(
            Offset(x, y),
            r,
            Paint()..color = Colors.white.withValues(alpha: .85 * (1 - ph)),
          );
          canvas.drawCircle(
            Offset(x, y),
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = const Color(0xFF7FD6F0).withValues(alpha: 1 - ph),
          );
        }
      case HomeAction.music || HomeAction.play:
        const cols = [Color(0xFFFF6F91), Color(0xFF5C9DFF), Color(0xFFFFC23D)];
        for (var i = 0; i < 4; i++) {
          final ph = (t * .5 + i / 4) % 1;
          final p = Offset(
            s * (.2 + i * .2) + math.sin(ph * 6 + i) * 10,
            s * (.3 - ph * .35),
          );
          final col = cols[i % 3].withValues(alpha: 1 - ph);
          if (action == HomeAction.music) {
            canvas.drawOval(
              Rect.fromCenter(center: p, width: s * .06, height: s * .045),
              Paint()..color = col,
            );
            canvas.drawLine(
              p + Offset(s * .028, 0),
              p + Offset(s * .028, -s * .09),
              Paint()
                ..color = col
                ..strokeWidth = 3,
            );
          } else {
            paintSparkle(canvas, p, s * .04, opacity: 1 - ph);
          }
        }
      case HomeAction.watch || HomeAction.none:
        for (var i = 0; i < 3; i++) {
          final ph = (t * .6 + i / 3) % 1;
          paintSparkle(
            canvas,
            Offset(s * (.25 + i * .25), s * (.15 - ph * .15)),
            s * .035,
            opacity: 1 - ph,
          );
        }
    }
  }

  @override
  bool shouldRepaint(covariant _EffectPainter oldDelegate) => true;
}

/// Oda duvarı, zemini ve odaya özel süslemeler.
class RoomPainter extends CustomPainter {
  const RoomPainter(this.room);

  final HomeRoom room;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final floorTop = h * .62;
    if (room == HomeRoom.garden) {
      _garden(canvas, size);
      return;
    }
    final wall = Rect.fromLTWH(0, 0, w, floorTop);
    canvas.drawRect(
      wall,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(room.wall, Colors.white, .25)!, room.wall],
        ).createShader(wall),
    );
    _wallpaper(canvas, size, floorTop);
    if (room != HomeRoom.dressing) _window(canvas, size);
    _floor(canvas, size, floorTop);
  }

  void _window(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // Su manzaralı yuvarlak pencere
    final win = Offset(w * .78, h * .26);
    final r = h * .14;
    canvas.drawCircle(win, r + 12, Paint()..color = const Color(0xFFB07D58));
    canvas.drawCircle(
      win,
      r,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF9BE7FF), Color(0xFF2A93C9)],
        ).createShader(Rect.fromCircle(center: win, radius: r)),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: win, radius: r)));
    SeaCreatures.fish(
      canvas,
      win + Offset(-r * .2, -r * .1),
      r * .22,
      const Color(0xFFFFB347),
    );
    canvas.drawPath(
      Path()
        ..moveTo(win.dx - r, win.dy + r)
        ..quadraticBezierTo(
          win.dx - r * .6,
          win.dy,
          win.dx - r * .4,
          win.dy + r,
        ),
      Paint()..color = const Color(0xFF3FAE66),
    );
    canvas.restore();
    for (final o in [Offset(r * .35, -r * .4), Offset(-r * .1, r * .3)]) {
      canvas.drawCircle(
        win + o,
        r * .07,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white70,
      );
    }
  }

  void _floor(Canvas canvas, Size size, double floorTop) {
    final w = size.width, h = size.height;
    final floor = Rect.fromLTWH(0, floorTop, w, h - floorTop);
    canvas.drawRect(
      floor,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(room.floor, Colors.white, .2)!, room.floor],
        ).createShader(floor),
    );
    final plank = Paint()
      ..color = Color.lerp(room.floor, Colors.black, .12)!
      ..strokeWidth = 2;
    for (var i = 1; i < 4; i++) {
      final y = floorTop + (h - floorTop) * i / 4;
      canvas.drawLine(Offset(0, y), Offset(w, y), plank);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, floorTop - 10, w, 12),
      Paint()..color = Color.lerp(room.floor, Colors.white, .45)!,
    );
  }

  void _wallpaper(Canvas canvas, Size size, double floorTop) {
    final w = size.width;
    switch (room) {
      case HomeRoom.salon:
        for (var x = 0.0; x < w; x += 70) {
          canvas.drawRect(
            Rect.fromLTWH(x, 0, 30, floorTop),
            Paint()..color = Colors.white.withValues(alpha: .18),
          );
        }
      case HomeRoom.bedroom:
        for (var i = 0; i < 26; i++) {
          final p = Offset(
            (i * 97 % 100) / 100 * w,
            (i * 53 % 100) / 100 * floorTop * .9,
          );
          paintSparkle(canvas, p, 6 + (i % 3) * 2, opacity: .7);
        }
        canvas.drawCircle(
          Offset(w * .12, floorTop * .22),
          26,
          Paint()..color = const Color(0xFFFFF1A8),
        );
        canvas.drawCircle(
          Offset(w * .12 + 12, floorTop * .22 - 6),
          22,
          Paint()..color = room.wall,
        );
      case HomeRoom.kitchen || HomeRoom.bathroom:
        final tile = room == HomeRoom.kitchen ? 46.0 : 40.0;
        final top = room == HomeRoom.kitchen ? floorTop * .45 : 0.0;
        final p = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: .6);
        for (var x = 0.0; x < w; x += tile) {
          canvas.drawLine(Offset(x, top), Offset(x, floorTop), p);
        }
        for (var y = top; y < floorTop; y += tile) {
          canvas.drawLine(Offset(0, y), Offset(w, y), p);
        }
      case HomeRoom.playroom:
        const cols = [
          Color(0x66FFD45E),
          Color(0x667FE3F0),
          Color(0x66B98CF0),
          Color(0x668BE07A),
        ];
        for (var i = 0; i < 30; i++) {
          canvas.drawCircle(
            Offset((i * 61 % 100) / 100 * w, (i * 37 % 100) / 100 * floorTop),
            10 + (i % 3) * 4,
            Paint()..color = cols[i % 4],
          );
        }
      case HomeRoom.garden || HomeRoom.dressing:
        break;
    }
  }

  void _garden(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF9EE3F0), Color(0xFF45B4D6)],
        ).createShader(rect),
    );
    for (var i = 0; i < 4; i++) {
      final x = w * (.1 + i * .25);
      canvas.drawPath(
        Path()
          ..moveTo(x - 30, 0)
          ..lineTo(x + 20, 0)
          ..lineTo(x + 110, h * .6)
          ..lineTo(x + 40, h * .6)
          ..close(),
        Paint()..color = Colors.white.withValues(alpha: .1),
      );
    }
    final hills = Path()..moveTo(0, h * .6);
    for (var i = 0; i < 5; i++) {
      hills.quadraticBezierTo(
        w * (i + .5) / 5,
        h * .44,
        w * (i + 1) / 5,
        h * .6,
      );
    }
    hills
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hills, Paint()..color = const Color(0x553A9FC0));
    final sand = Path()
      ..moveTo(0, h * .62)
      ..quadraticBezierTo(w * .5, h * .54, w, h * .64)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      sand,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE7A3), Color(0xFFE8C77E)],
        ).createShader(Rect.fromLTWH(0, h * .55, w, h * .45)),
    );
    for (var i = 0; i < 12; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
            (i * 83 % 100) / 100 * w,
            h * (.7 + (i * 29 % 25) / 100),
          ),
          width: 14,
          height: 6,
        ),
        Paint()..color = const Color(0x55C99A4A),
      );
    }
  }

  @override
  bool shouldRepaint(covariant RoomPainter oldDelegate) =>
      oldDelegate.room != room;
}

/// Giyinme odası: aynanın önünde Ahto ve sahip olunan kıyafetler.
class _DressingRoom extends StatefulWidget {
  const _DressingRoom({super.key});

  @override
  State<_DressingRoom> createState() => _DressingRoomState();
}

class _DressingRoomState extends State<_DressingRoom> {
  bool _cheer = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _toggle(ShopItem item) async {
    final inventory = GameServicesScope.of(context).inventory;
    if (inventory.equipped[item.slot] == item.id) {
      AudioService.instance.play(Sfx.swoosh);
      await inventory.unequip(item.slot!);
    } else {
      AudioService.instance.play(Sfx.sparkle);
      await inventory.equip(item);
    }
    if (!mounted) return;
    setState(() => _cheer = true);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _cheer = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final inventory = GameServicesScope.of(context).inventory;
    final clothes = inventory.ownedItems.where((i) => i.wearable).toList();
    final equipped = inventory.equipped;
    return LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight;
        return Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(painter: RoomPainter(HomeRoom.dressing)),
            ),
            Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: h * .7,
                          height: h * .86,
                          decoration: BoxDecoration(
                            gradient: const RadialGradient(
                              colors: [Color(0xFFFFFFFF), Color(0xFFD6F2FA)],
                            ),
                            borderRadius: BorderRadius.circular(h * .35),
                            border: Border.all(
                              color: const Color(0xFFFFC23D),
                              width: 12,
                            ),
                          ),
                        ),
                        DressedAhto(
                          size: h * .62,
                          mood: _cheer ? AhtoMood.celebrate : AhtoMood.happy,
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 6,
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(0, 10, 20, 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .93),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: clothes.isEmpty
                        ? _NoClothes()
                        : ListView(
                            children: [
                              for (final slot in ClothingSlot.values)
                                _SlotSection(
                                  slot: slot,
                                  items: clothes
                                      .where((i) => i.slot == slot)
                                      .toList(),
                                  equipped: equipped[slot],
                                  onTap: _toggle,
                                ),
                              const SizedBox(height: 8),
                              Center(
                                child: TextButton.icon(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const MarketScreen(
                                        initialCategory: ShopCategory.clothes,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.storefront_rounded),
                                  label: const Text(
                                    'Daha fazla kıyafet: Ahto Market',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _SlotSection extends StatelessWidget {
  const _SlotSection({
    required this.slot,
    required this.items,
    required this.equipped,
    required this.onTap,
  });

  final ClothingSlot slot;
  final List<ShopItem> items;
  final String? equipped;
  final ValueChanged<ShopItem> onTap;

  static const _titles = {
    ClothingSlot.head: 'Şapkalar ve taçlar',
    ClothingSlot.eyes: 'Gözlükler',
    ClothingSlot.neck: 'Boyun süsleri',
  };

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _titles[slot]!,
            style: const TextStyle(
              color: OceanColors.ink,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final item in items)
                GestureDetector(
                  key: Key('wear_${item.id}'),
                  onTap: () => onTap(item),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      color: equipped == item.id
                          ? const Color(0xFFFFF1C2)
                          : const Color(0xFFF4F7FA),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: equipped == item.id
                            ? OceanColors.yellow
                            : const Color(0xFFDCE7EE),
                        width: 5,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Center(child: ShopItemArt(item.id, size: 86)),
                        if (equipped == item.id)
                          const Positioned(
                            right: 4,
                            top: 4,
                            child: Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFF42B96A),
                              size: 26,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NoClothes extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const ShopItemArt('party_hat', size: 120),
        const SizedBox(height: 12),
        const Text(
          'Henüz kıyafetin yok.\nAhto Market\'te şapkalar, gözlükler ve atkılar seni bekliyor!',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: OceanColors.ink,
            fontSize: 19,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  const MarketScreen(initialCategory: ShopCategory.clothes),
            ),
          ),
          icon: const Icon(Icons.storefront_rounded),
          label: const Text(
            'Markete git',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }
}

/// Misafir davet paneli: arkadaşın yüzüne dokununca bu odaya gelir,
/// tekrar dokununca evine döner.
class _GuestPanel extends StatelessWidget {
  const _GuestPanel({required this.room});

  final HomeRoom room;

  @override
  Widget build(BuildContext context) {
    final inventory = GameServicesScope.of(context).inventory;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .82),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.waving_hand_rounded,
            color: Color(0xFFFFA63D),
            size: 28,
          ),
          const SizedBox(width: 4),
          for (final f in SeaFriend.guests)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: GestureDetector(
                key: Key('invite_${f.name}'),
                onTap: () async {
                  final here = inventory.guestRoom(f) == room;
                  AudioService.instance.play(here ? Sfx.swoosh : Sfx.whale);
                  if (!here) AudioService.instance.play(Sfx.giggle);
                  await inventory.toggleGuest(f, room);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: inventory.guestRoom(f) == room
                        ? Color.lerp(f.color, Colors.white, .55)
                        : const Color(0xFFE6EEF3),
                    border: Border.all(
                      color: inventory.guestRoom(f) == room
                          ? f.color
                          : Colors.white,
                      width: 4,
                    ),
                  ),
                  child: ClipOval(
                    child: OverflowBox(
                      maxWidth: 130,
                      maxHeight: 130,
                      alignment: const Alignment(.62, -.05),
                      child: Image.asset(
                        '${f.assetBase}.png',
                        width: 130,
                        height: 130,
                        filterQuality: FilterQuality.medium,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Odada kendi kendine dolaşan misafir. Dokununca sevinir ve selam verir.
class _GuestSwimmer extends StatefulWidget {
  const _GuestSwimmer({
    super.key,
    required this.friend,
    required this.index,
    required this.roomSize,
  });

  final SeaFriend friend;
  final int index;
  final Size roomSize;

  @override
  State<_GuestSwimmer> createState() => _GuestSwimmerState();
}

class _GuestSwimmerState extends State<_GuestSwimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  )..repeat();
  bool _happy = false;
  Timer? _timer;

  /// Konuşma yok: misafirler kalp, nota ve yıldızla sevincini gösterir.
  static const _greetings = [
    Icons.favorite_rounded,
    Icons.music_note_rounded,
    Icons.star_rounded,
    Icons.celebration_rounded,
  ];
  int _greeting = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _clock.dispose();
    super.dispose();
  }

  void _tap() {
    AudioService.instance.play(
      widget.friend == SeaFriend.dolphin ? Sfx.sparkle : Sfx.whale,
    );
    _timer?.cancel();
    setState(() {
      _happy = true;
      _greeting = (_greeting + 1) % _greetings.length;
    });
    AudioService.instance.play(
      const [Sfx.giggle, Sfx.chirp, Sfx.boing][_greeting % 3],
    );
    _timer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _happy = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.roomSize;
    final s = size.height * .34;
    return AnimatedBuilder(
      animation: _clock,
      builder: (context, _) {
        final t = _clock.value * 40 + widget.index * 9;
        // Odanın üst yarısında yavaş, sekiz çizen bir yol.
        final speed = _happy ? 0 : .16;
        final a = t * speed;
        final x = .5 + math.sin(a + widget.index * 2) * .32;
        final y = .3 + widget.index * .08 + math.sin(a * 2) * .06;
        final dx = math.cos(a + widget.index * 2);
        return Positioned(
          left: x * size.width - s / 2,
          top: y * size.height - s / 2,
          child: GestureDetector(
            onTap: _tap,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                SeaFriendSprite(
                  friend: widget.friend,
                  size: s,
                  flip: dx < 0,
                  seed: widget.index + 3,
                  mood: _happy ? FriendMood.happy : FriendMood.swim,
                ),
                if (_happy)
                  Positioned(
                    left: -30,
                    right: -30,
                    top: -20,
                    child: Center(child: _Speech(icon: _greetings[_greeting])),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
