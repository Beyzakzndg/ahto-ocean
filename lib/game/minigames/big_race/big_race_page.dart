import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/ocean_theme.dart';
import '../../../models/game_catalog.dart';
import '../../../models/ocean_region.dart';
import '../../../models/sea_friend.dart';
import '../../../services/audio_service.dart';
import '../../../services/game_services.dart';
import '../../../widgets/completion_card.dart';
import '../../../widgets/game_chrome.dart';
import '../../../widgets/guide_hand.dart';
import '../../../widgets/sea_art.dart';
import '../../../widgets/sea_friend_sprite.dart';

enum _Phase { select, countdown, race, podium }

class _Racer {
  _Racer(this.friend, this.lane, {this.player = false}) : y = lane;

  final SeaFriend friend;
  final double lane;
  final bool player;
  double x = 0;
  double y;
  double boost = 0;
  double finishedAt = -1;
}

class _Star {
  _Star(this.x, this.y);
  final double x;
  final double y;
  bool taken = false;
  double takenAt = 0;
}

/// Büyük Okyanus Yarışı: Ahto, balina, orka ve yunus birlikte yarışır.
///
/// Küçük çocuklar için: süre sınırı yoktur, kimse kaybetmez. Çocuk ekrana
/// basılı tuttukça karakteri hızlı yüzer; hiçbir şey yapmasa da yavaşça
/// ilerler. Diğer yarışçılar onu bekler; sonunda herkes madalya alır.
class BigRacePage extends StatefulWidget {
  const BigRacePage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<BigRacePage> createState() => _BigRacePageState();
}

class _BigRacePageState extends State<BigRacePage>
    with SingleTickerProviderStateMixin {
  static const trackLength = 4200.0;
  static const _lanes = [.14, .39, .63, .88];

  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  double _time = 0;

  _Phase _phase = _Phase.select;
  SeaFriend? _chosen;
  final List<_Racer> _racers = [];
  final List<_Star> _stars = [];
  bool _holding = false;
  int _count = 3;
  double _phaseTime = 0;
  int _starsTaken = 0;
  bool _rewarded = false;
  final _rng = math.Random(11);

  _Racer get _player => _racers.firstWhere((r) => r.player);

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _choose(SeaFriend friend) {
    AudioService.instance.play(friend == SeaFriend.ahto ? Sfx.pop : Sfx.whale);
    AudioService.instance.play(Sfx.giggle, volume: .9);
    setState(() => _chosen = friend);
  }

  void _start() {
    final chosen = _chosen;
    if (chosen == null) return;
    _racers.clear();
    final others = SeaFriend.values.where((f) => f != chosen).toList();
    // Oyuncu ikinci kulvarda başlar; diğerleri kalan kulvarlarda.
    _racers.add(_Racer(chosen, _lanes[1], player: true));
    _racers.add(_Racer(others[0], _lanes[0]));
    _racers.add(_Racer(others[1], _lanes[2]));
    _racers.add(_Racer(others[2], _lanes[3]));
    _stars
      ..clear()
      ..addAll([
        for (var x = 520.0; x < trackLength - 300; x += 330)
          _Star(x, _lanes[_rng.nextInt(4)] + (_rng.nextDouble() - .5) * .08),
      ]);
    _starsTaken = 0;
    AudioService.instance.play(Sfx.go);
    setState(() {
      _phase = _Phase.countdown;
      _count = 3;
      _phaseTime = 0;
    });
    _last = Duration.zero;
    if (!_ticker.isActive) _ticker.start();
  }

  void _tick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 1 / 60
        : ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 1 / 20);
    _last = elapsed;
    _time += dt;
    _phaseTime += dt;
    switch (_phase) {
      case _Phase.countdown:
        final c = 3 - (_phaseTime / .9).floor();
        if (c != _count) {
          _count = c;
          if (c > 0) {
            AudioService.instance.play(Sfx.pop);
          } else {
            AudioService.instance.play(Sfx.celebrate, volume: .6);
            AudioService.instance.play(Sfx.go);
          }
        }
        if (_phaseTime > 3.4) {
          _phase = _Phase.race;
          _phaseTime = 0;
        }
      case _Phase.race:
        _step(dt);
      case _Phase.podium || _Phase.select:
        break;
    }
    if (mounted) setState(() {});
  }

  void _step(double dt) {
    final player = _player;
    player.boost = math.max(0, player.boost - dt);
    final playerSpeed =
        (_holding ? 260.0 : 85.0) + (player.boost > 0 ? 170.0 : 0);
    player.x = math.min(trackLength + 260, player.x + playerSpeed * dt);
    if (_holding) {
      AudioService.instance.play(Sfx.swoosh, volume: .25, gapMs: 700);
    }

    for (final (i, r) in _racers.indexed) {
      if (r.player) continue;
      final wobble = math.sin(_time * (1.1 + i * .3) + i) * 35;
      var speed = 205.0 + wobble;
      final gap = r.x - player.x;
      if (gap > 200) speed = 70; // öndeyse bekler
      if (gap < -320) speed = 300; // gerideyse yetişir
      r.x += speed * dt;
      // Son düzlükte oyuncunun hemen arkasında kalırlar.
      if (r.x > trackLength - 650) {
        r.x = math.min(r.x, player.x - 50 - i * 22);
      }
      r.y = r.lane + math.sin(_time * 1.6 + i * 2) * .03;
    }

    for (final s in _stars) {
      if (s.taken) continue;
      if ((s.x - player.x).abs() < 70 && (s.y - player.y).abs() < .12) {
        s.taken = true;
        s.takenAt = _time;
        _starsTaken++;
        player.boost = 1.1;
        AudioService.instance.play(Sfx.sparkle);
      }
    }

    if (player.x >= trackLength && player.finishedAt < 0) {
      player.finishedAt = _time;
      AudioService.instance.play(Sfx.celebrate);
    }
    // Oyuncu bitirdikten sonra diğerleri de çizgiyi geçer.
    if (player.finishedAt >= 0) {
      for (final (i, r) in _racers.indexed) {
        if (r.player) continue;
        r.x += (260 - i * 20) * dt;
        if (r.x >= trackLength && r.finishedAt < 0) r.finishedAt = _time;
      }
      if (_racers.every((r) => r.finishedAt >= 0) &&
          _time - _racers.map((r) => r.finishedAt).reduce(math.max) > .6) {
        _phase = _Phase.podium;
        _phaseTime = 0;
        _finish();
      }
    }
  }

  Future<void> _finish() async {
    if (_rewarded) return;
    _rewarded = true;
    AudioService.instance.play(Sfx.cheer);
    await GameServicesScope.of(context).completeGame(GameCatalog.bigRace);
    if (mounted) setState(() {});
  }

  void _moveVertical(double dy, double bandHeight) {
    if (_phase != _Phase.race) return;
    final p = _player;
    p.y = (p.y + dy / bandHeight).clamp(.05, .95);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B5C8F),
      body: _phase == _Phase.select ? _buildSelect() : _buildRace(),
    );
  }

  // ------------------------------------------------------------ seçim ekranı
  Widget _buildSelect() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7FDBF5), Color(0xFF2B9ED8), Color(0xFF0E5E97)],
        ),
      ),
      child: Column(
        children: [
          GameTopBar(title: widget.region.title, subtitle: 'Yarışçını seç'),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
              child: Row(
                children: [
                  for (final f in SeaFriend.values)
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: _FriendCard(
                              key: Key('racer_${f.name}'),
                              friend: f,
                              selected: _chosen == f,
                              onTap: () => _choose(f),
                            ),
                          ),
                          // Seçim yapılmadıysa el karakter kartlarını gösterir.
                          if (_chosen == null && f == SeaFriend.ahto)
                            const Positioned.fill(child: GuideTapOverlay()),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: 108,
            child: Center(
              child: AnimatedScale(
                scale: _chosen == null ? 0 : 1,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutBack,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _BigButton(
                      key: const Key('start_race'),
                      color: OceanColors.coral,
                      icon: Icons.flag_rounded,
                      label: 'Yarışa başla',
                      onTap: _start,
                    ),
                    const Positioned.fill(child: GuideTapOverlay()),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ yarış
  Widget _buildRace() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final bandTop = h * .25;
        final bandH = h * .56;
        final player = _player;
        final cam = math.min(player.x - w * .3, trackLength + 300 - w);
        final spriteSize = bandH * .3;
        final sorted = [..._racers]..sort((a, b) => a.y.compareTo(b.y));
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanDown: (_) {
                  _holding = true;
                  if (_phase == _Phase.race && player.boost <= 0) {
                    player.boost = .25;
                  }
                },
                onPanUpdate: (d) => _moveVertical(d.delta.dy, bandH),
                onPanEnd: (_) => _holding = false,
                onPanCancel: () => _holding = false,
                child: CustomPaint(
                  painter: _TrackPainter(
                    camera: cam,
                    time: _time,
                    bandTop: bandTop,
                    bandHeight: bandH,
                    stars: _stars,
                    trail: _holding && _phase == _Phase.race
                        ? Offset(player.x - cam, bandTop + player.y * bandH)
                        : null,
                  ),
                ),
              ),
            ),
            for (final r in sorted)
              Positioned(
                left: r.x - cam - spriteSize * .55,
                top: bandTop + r.y * bandH - spriteSize * .5,
                child: IgnorePointer(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (r.player)
                        Positioned(
                          left: spriteSize * .05,
                          right: spriteSize * .05,
                          bottom: spriteSize * .08,
                          height: spriteSize * .22,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(100),
                              gradient: RadialGradient(
                                colors: [
                                  const Color(0xAAFFF3A0),
                                  const Color(0x00FFF3A0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      SeaFriendSprite(
                        friend: r.friend,
                        size: spriteSize,
                        seed: r.friend.index,
                        mood: _phase == _Phase.podium || r.finishedAt >= 0
                            ? FriendMood.happy
                            : _phase == _Phase.race
                            ? FriendMood.swim
                            : FriendMood.idle,
                      ),
                      if (r.player)
                        Positioned(
                          left: spriteSize * .5 - 17,
                          top: -22,
                          child: _YouMarker(color: r.friend.color),
                        ),
                    ],
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: GameTopBar(
                title: widget.region.title,
                subtitle:
                    'Basılı tut: hızlı yüz! Yukarı aşağı kaydır: yıldız topla',
                trailing: _StarCounter(count: _starsTaken),
              ),
            ),
            Positioned(
              left: w * .2,
              right: w * .2,
              top: h * .155,
              child: _ProgressStrip(racers: _racers, trackLength: trackLength),
            ),
            if (_phase == _Phase.countdown)
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(child: _CountdownBadge(count: _count)),
                ),
              ),
            if (_phase == _Phase.race && player.x < 700 && !_holding)
              Positioned(
                left: w * .55,
                top: h * .5,
                child: IgnorePointer(child: _TouchHint(time: _time)),
              ),
            if (_phase == _Phase.podium) ...[
              Positioned.fill(child: _Podium(racers: _racers)),
              if (_phaseTime > 3.8)
                Positioned.fill(
                  child: CompletionCard(
                    message: 'Harika yarış!',
                    detail:
                        'Herkes çizgiyi geçti ve madalya kazandı. $_starsTaken yıldız topladın!',
                    revealDelay: const Duration(milliseconds: 900),
                    continueLabel: 'Tekrar yarış',
                    continueIcon: Icons.replay_rounded,
                    onContinue: () => setState(() {
                      _phase = _Phase.select;
                      _rewarded = false;
                      GameServicesScope.of(context).beginGame();
                    }),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------- parçalar
class _FriendCard extends StatelessWidget {
  const _FriendCard({
    super.key,
    required this.friend,
    required this.selected,
    required this.onTap,
  });

  final SeaFriend friend;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: selected ? .95 : .55),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(
            color: selected ? friend.color : Colors.white,
            width: selected ? 7 : 4,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: friend.color.withValues(alpha: .5),
                blurRadius: 24,
                spreadRadius: 2,
              ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            final s = math.min(c.maxWidth * .95, c.maxHeight * .72);
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: selected ? 1.08 : .92,
                  duration: const Duration(milliseconds: 300),
                  child: SeaFriendSprite(
                    friend: friend,
                    size: s,
                    seed: friend.index,
                    mood: selected ? FriendMood.happy : FriendMood.idle,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: friend.color,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    friend.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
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

class _BigButton extends StatelessWidget {
  const _BigButton({
    super.key,
    required this.color,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final Color color;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: Colors.white, width: 5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x55000000),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 44),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _YouMarker extends StatelessWidget {
  const _YouMarker({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(34, 30), painter: _ArrowPainter(color));
  }
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFC93C));
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.color != color;
}

class _StarCounter extends StatelessWidget {
  const _StarCounter({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 38,
            height: 38,
            child: CustomPaint(painter: _StarPainter()),
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            key: const Key('race_stars'),
            style: const TextStyle(
              color: OceanColors.ink,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _paintStar(canvas, size.center(Offset.zero), size.shortestSide * .5, 0);
  }

  @override
  bool shouldRepaint(_StarPainter old) => false;
}

void _paintStar(Canvas canvas, Offset c, double r, double spin) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.rotate(spin);
  final path = starPath(Offset.zero, r, r * .5, 5);
  canvas.drawPath(
    path.shift(const Offset(0, 3)),
    Paint()..color = const Color(0x33000000),
  );
  canvas.drawPath(
    path,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-.3, -.4),
        colors: [Color(0xFFFFF4B0), Color(0xFFFFC93C), Color(0xFFF29E1F)],
        stops: [0, .55, 1],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
  );
  canvas.drawPath(
    path,
    Paint()
      ..color = Colors.white.withValues(alpha: .8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .08,
  );
  canvas.drawCircle(
    Offset(-r * .22, -r * .1),
    r * .09,
    Paint()..color = const Color(0xFF5A3A12),
  );
  canvas.drawCircle(
    Offset(r * .22, -r * .1),
    r * .09,
    Paint()..color = const Color(0xFF5A3A12),
  );
  canvas.drawArc(
    Rect.fromCenter(center: Offset(0, r * .08), width: r * .4, height: r * .3),
    .2,
    math.pi - .4,
    false,
    Paint()
      ..color = const Color(0xFF5A3A12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .07
      ..strokeCap = StrokeCap.round,
  );
  canvas.restore();
}

class _ProgressStrip extends StatelessWidget {
  const _ProgressStrip({required this.racers, required this.trackLength});

  final List<_Racer> racers;
  final double trackLength;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: LayoutBuilder(
        builder: (context, c) => Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 12,
              child: Container(
                height: 10,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .7),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
            const Positioned(
              right: -14,
              top: 0,
              child: Icon(
                Icons.flag_rounded,
                color: Color(0xFFFFC93C),
                size: 32,
              ),
            ),
            for (final r in racers)
              Positioned(
                left: (r.x / trackLength).clamp(0.0, 1.0) * (c.maxWidth - 28),
                top: r.player ? 0 : 3,
                child: Container(
                  width: r.player ? 34 : 28,
                  height: r.player ? 34 : 28,
                  decoration: BoxDecoration(
                    color: r.friend.color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: r.player ? const Color(0xFFFFC93C) : Colors.white,
                      width: r.player ? 5 : 3,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CountdownBadge extends StatelessWidget {
  const _CountdownBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final go = count <= 0;
    return TweenAnimationBuilder<double>(
      key: ValueKey(count),
      tween: Tween(begin: 1.6, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      builder: (context, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        width: go ? 300 : 170,
        height: 170,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: go ? const Color(0xFF4FCB6E) : const Color(0xFFFFC93C),
          borderRadius: BorderRadius.circular(85),
          border: Border.all(color: Colors.white, width: 8),
          boxShadow: const [
            BoxShadow(color: Color(0x55000000), blurRadius: 20),
          ],
        ),
        child: go
            ? const Icon(Icons.flag_rounded, color: Colors.white, size: 110)
            : Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 110,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
      ),
    );
  }
}

/// "Basılı tut" yönlendirmesi: el ekrana bastırır, altında halkalar büyür.
class _TouchHint extends StatelessWidget {
  const _TouchHint({required this.time});

  final double time;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      height: 170,
      child: CustomPaint(painter: _HoldPainter(time)),
    );
  }
}

class _HoldPainter extends CustomPainter {
  _HoldPainter(this.time);

  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final tip = Offset(size.width * .4, size.height * .3);
    for (var i = 0; i < 3; i++) {
      final ph = (time * .9 + i / 3) % 1;
      canvas.drawCircle(
        tip,
        16 + ph * 50,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 * (1 - ph)
          ..color = const Color(0xFFFFE27A).withValues(alpha: 1 - ph),
      );
    }
    paintGuideHand(canvas, tip, press: .6 + math.sin(time * 6) * .4);
  }

  @override
  bool shouldRepaint(covariant _HoldPainter old) => old.time != time;
}

class _Podium extends StatelessWidget {
  const _Podium({required this.racers});

  final List<_Racer> racers;

  @override
  Widget build(BuildContext context) {
    final order = [...racers]
      ..sort((a, b) => a.finishedAt.compareTo(b.finishedAt));
    // Kürsü sırası: 2. – 1. – 3. – 4.
    final layout = [
      (order[1], 2, .62),
      (order[0], 1, .82),
      (order[2], 3, .5),
      (order[3], 4, .4),
    ];
    const colors = [
      Color(0xFFFFC93C),
      Color(0xFFCFD8E3),
      Color(0xFFE59A5C),
      Color(0xFF8FD3F4),
    ];
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF27FDBF5), Color(0xFF1675B5)],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final colW = c.maxWidth / 4.6;
          final sprite = math.min(colW * .85, c.maxHeight * .3);
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (r, place, height) in layout)
                SizedBox(
                  width: colW,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      SeaFriendSprite(
                        friend: r.friend,
                        size: sprite,
                        mood: FriendMood.happy,
                        seed: place,
                      ),
                      _Medal(color: colors[place - 1], place: place),
                      Container(
                        width: colW * .86,
                        height: c.maxHeight * .36 * height,
                        margin: const EdgeInsets.only(top: 6),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              r.friend.color.withValues(alpha: .95),
                              Color.lerp(r.friend.color, Colors.black, .3)!,
                            ],
                          ),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(22),
                          ),
                          border: Border.all(color: Colors.white, width: 4),
                        ),
                        alignment: Alignment.topCenter,
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          '$place',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 44,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Medal extends StatelessWidget {
  const _Medal({required this.color, required this.place});

  final Color color;
  final int place;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-.3, -.4),
          colors: [Colors.white, color, Color.lerp(color, Colors.black, .25)!],
          stops: const [0, .45, 1],
        ),
        border: Border.all(color: Colors.white, width: 4),
        boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 8)],
      ),
      child: const Icon(Icons.star_rounded, color: Colors.white, size: 32),
    );
  }
}

// ---------------------------------------------------------------- parkur
class _TrackPainter extends CustomPainter {
  _TrackPainter({
    required this.camera,
    required this.time,
    required this.bandTop,
    required this.bandHeight,
    required this.stars,
    required this.trail,
  });

  final double camera;
  final double time;
  final double bandTop;
  final double bandHeight;
  final List<_Star> stars;
  final Offset? trail;

  static const _trackLength = _BigRacePageState.trackLength;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // Su
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8BE3F7), Color(0xFF34A9DE), Color(0xFF0F6CA8)],
          stops: [0, .45, 1],
        ).createShader(Offset.zero & size),
    );
    // Işık huzmeleri
    final ray = Paint()..color = Colors.white.withValues(alpha: .07);
    for (var i = 0; i < 6; i++) {
      final x = ((i * 260 - camera * .08) % (w + 300)) - 150;
      canvas.drawPath(
        Path()
          ..moveTo(x, 0)
          ..lineTo(x + 70, 0)
          ..lineTo(x + 220, h)
          ..lineTo(x + 120, h)
          ..close(),
        ray,
      );
    }
    _farReef(canvas, size);
    _kelp(canvas, size);
    _sand(canvas, size);
    _laneLines(canvas, size);
    _lines(canvas, size);
    // Yıldızlar
    for (final s in stars) {
      final x = s.x - camera;
      if (x < -80 || x > w + 80) continue;
      final y = bandTop + s.y * bandHeight;
      if (s.taken) {
        final age = time - s.takenAt;
        if (age > .6) continue;
        _paintStar(canvas, Offset(x, y - age * 160), 30 * (1 + age), age * 6);
        continue;
      }
      _paintStar(
        canvas,
        Offset(x, y + math.sin(time * 3 + s.x) * 6),
        30,
        math.sin(time * 2 + s.x) * .25,
      );
    }
    // Hız kabarcıkları
    final t = trail;
    if (t != null) {
      final p = Paint()
        ..color = Colors.white.withValues(alpha: .7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      for (var i = 0; i < 7; i++) {
        final k = (time * 3 + i / 7) % 1;
        canvas.drawCircle(
          t + Offset(-60 - k * 140, math.sin(i * 2.1 + time * 5) * 22),
          5 + 8 * (1 - k),
          p,
        );
      }
    }
    // Yüzen baloncuklar
    final bubble = Paint()
      ..color = Colors.white.withValues(alpha: .45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < 18; i++) {
      final bx = ((i * 157.0 - camera * 1.2) % (w + 60)) - 30;
      final by = h - ((time * (40 + i * 3) + i * 90) % (h + 40));
      canvas.drawCircle(Offset(bx, by), 4 + (i % 4) * 2.0, bubble);
    }
  }

  void _farReef(Canvas canvas, Size size) {
    final h = size.height;
    final colors = [const Color(0xFF2E8FC7), const Color(0xFF3C9DD2)];
    for (var layer = 0; layer < 2; layer++) {
      final par = layer == 0 ? .15 : .3;
      final paint = Paint()..color = colors[layer];
      final base = h * (layer == 0 ? .72 : .8);
      const spacing = 220.0;
      final start = ((camera * par) / spacing).floor() - 1;
      for (var i = start; i < start + size.width / spacing + 3; i++) {
        final x = i * spacing - camera * par;
        final r = 70 + ((i * 37) % 50) + layer * 20.0;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x, base),
            width: r * 2.4,
            height: r * 1.6,
          ),
          paint,
        );
        // mercan dalları
        final branch = Paint()
          ..color = colors[layer]
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round;
        for (var b = -1; b <= 1; b++) {
          canvas.drawLine(
            Offset(x + b * 30, base - r * .5),
            Offset(x + b * 45, base - r * 1.15 - (i % 3) * 12),
            branch,
          );
        }
      }
    }
  }

  void _kelp(Canvas canvas, Size size) {
    final h = size.height;
    const spacing = 170.0;
    const par = .6;
    final start = ((camera * par) / spacing).floor() - 1;
    for (var i = start; i < start + size.width / spacing + 3; i++) {
      final x = i * spacing - camera * par + (i % 2) * 40;
      final height = 140 + (i * 53 % 90).toDouble();
      final path = Path()..moveTo(x, h * .92);
      for (var k = 1; k <= 6; k++) {
        final y = h * .92 - height * k / 6;
        final sway = math.sin(time * 1.4 + i + k * .6) * 10 * k / 6;
        path.lineTo(x + sway, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = i.isEven ? const Color(0xFF3FBF7F) : const Color(0xFF2FA56C)
          ..strokeWidth = 12
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _sand(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final top = h * .86;
    final path = Path()..moveTo(0, h);
    for (var x = 0.0; x <= w + 20; x += 20) {
      path.lineTo(x, top + math.sin((x + camera) * .012) * 8);
    }
    path
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF8E3A8), Color(0xFFE3BF73)],
        ).createShader(Rect.fromLTWH(0, top, w, h - top)),
    );
    final pebble = Paint()..color = const Color(0xFFD3A95E);
    const spacing = 90.0;
    final start = (camera / spacing).floor() - 1;
    for (var i = start; i < start + w / spacing + 3; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(i * spacing - camera, top + 22 + (i * 17 % 30)),
          width: 18,
          height: 9,
        ),
        pebble,
      );
    }
  }

  void _laneLines(Canvas canvas, Size size) {
    final dot = Paint()..color = Colors.white.withValues(alpha: .22);
    for (final lane in [.265, .51, .755]) {
      final y = bandTop + lane * bandHeight;
      const spacing = 48.0;
      final start = (camera / spacing).floor();
      for (var i = start; i < start + size.width / spacing + 2; i++) {
        canvas.drawCircle(Offset(i * spacing - camera, y), 4, dot);
      }
    }
  }

  void _lines(Canvas canvas, Size size) {
    final h = size.height;
    // Başlangıç çizgisi
    final sx = 60 - camera;
    if (sx > -40 && sx < size.width + 40) {
      canvas.drawRect(
        Rect.fromLTWH(sx - 6, bandTop - 30, 12, bandHeight + 60),
        Paint()..color = Colors.white.withValues(alpha: .7),
      );
    }
    // Bitiş kemeri
    final fx = _trackLength - camera;
    if (fx < -200 || fx > size.width + 200) return;
    const sq = 22.0;
    for (var row = 0; row * sq < bandHeight + 80; row++) {
      for (var col = 0; col < 2; col++) {
        canvas.drawRect(
          Rect.fromLTWH(fx - sq + col * sq, bandTop - 22 + row * sq, sq, sq),
          Paint()
            ..color = (row + col).isEven
                ? Colors.white
                : const Color(0xFF243447),
        );
      }
    }
    final post = Paint()..color = const Color(0xFFFF7A59);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(fx - 90, bandTop - 62, 180, 40),
        const Radius.circular(25),
      ),
      post,
    );
    for (var i = 0; i < 5; i++) {
      final colors = [
        const Color(0xFFFF6F91),
        const Color(0xFFFFC93C),
        const Color(0xFF4FCB6E),
        const Color(0xFF7B8CFF),
        const Color(0xFF38C6E8),
      ];
      final bx = fx - 120 + i * 60.0;
      final by = bandTop - 92 + math.sin(time * 2 + i) * 6;
      canvas.drawLine(
        Offset(bx, by + 28),
        Offset(bx, bandTop - 50),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(bx, by), width: 36, height: 44),
        Paint()..color = colors[i],
      );
      canvas.drawCircle(
        Offset(bx - 9, by - 10),
        6,
        Paint()..color = Colors.white.withValues(alpha: .6),
      );
    }
    final flag = Paint()..color = const Color(0xFFFFC93C);
    canvas.drawCircle(Offset(fx, bandTop - 42), 13, flag);
    canvas.drawRect(
      Rect.fromLTWH(fx - 3, h * .86 - 6, 6, 6),
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_TrackPainter old) => true;
}
