import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/ocean_theme.dart';
import '../../../models/ocean_region.dart';
import '../../../models/race_levels.dart';
import '../../../models/sea_friend.dart';
import '../../../services/audio_service.dart';
import '../../../services/game_services.dart';
import '../../../services/race_service.dart';
import '../../../widgets/coin_widgets.dart';
import '../../../widgets/game_chrome.dart';
import '../../../widgets/guide_hand.dart';
import '../../../widgets/sea_art.dart';
import '../../../widgets/sea_friend_sprite.dart';
import '../../../widgets/shop_item_art.dart';

part 'race_map.dart';
part 'race_results.dart';
part 'race_track.dart';

enum _Phase { map, select, countdown, race, podium }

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

class _Pickup {
  _Pickup(this.x, this.y, this.kind);
  final double x;
  final double y;
  final RacePickup kind;
  bool taken = false;
  double takenAt = 0;
}

/// Yumuşak engel: çarpınca karakter nazikçe kenara kayar, yavaşlamaz.
class _Bumper {
  _Bumper(this.x, this.y);
  final double x;
  final double y;
  double hitAt = -10;
}

/// Akıntı: içinde yüzen karakter hızlanır.
class _Current {
  _Current(this.x0, this.x1, this.y);
  final double x0;
  final double x1;
  final double y;
}

/// Halka: içinden geçince kısa bir hız.
class _Ring {
  _Ring(this.x, this.y);
  final double x;
  final double y;
  bool passed = false;
  double passedAt = 0;
}

/// Büyük Okyanus Yarışı 2.0: 5 dünyada 50 seviye.
///
/// Küçük çocuklar için: süre sınırı yoktur, kimse kaybetmez. Çocuk ekrana
/// basılı tuttukça karakteri hızlı yüzer; hiçbir şey yapmasa da yavaşça
/// ilerler. Diğer yarışçılar onu bekler; bitiren herkes en az bir yıldız
/// ve madalya alır.
class BigRacePage extends StatefulWidget {
  const BigRacePage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<BigRacePage> createState() => _BigRacePageState();
}

class _BigRacePageState extends State<BigRacePage>
    with SingleTickerProviderStateMixin {
  static const _lanes = [.14, .39, .63, .88];
  static const _holdSpeed = 280.0;
  static const _idleSpeed = 120.0;
  static const _boostSpeed = 180.0;

  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  double _time = 0;

  _Phase _phase = _Phase.map;
  RaceLevel _level = const RaceLevel(1);
  SeaFriend? _chosen;
  final List<_Racer> _racers = [];
  final List<_Pickup> _pickups = [];
  final List<_Bumper> _bumpers = [];
  final List<_Current> _currents = [];
  final List<_Ring> _rings = [];
  bool _holding = false;
  int _count = 3;
  double _phaseTime = 0;
  final Map<RacePickup, int> _collected = {};
  int _totalCollectible = 0;
  bool _rewarded = false;
  bool _inCurrent = false;
  RaceResult? _result;
  Object? _music;

  double get _trackLength => _level.trackLength;

  _Racer get _player => _racers.firstWhere((r) => r.player);

  int get _collectedCount => _collected.entries
      .where((e) => e.key != RacePickup.boost)
      .fold(0, (a, e) => a + e.value);

  @override
  void initState() {
    super.initState();
    // Harita da canlı (dalgalar, parıltılar) olsun.
    _ticker.start();
  }

  @override
  void dispose() {
    final m = _music;
    if (m != null) AudioService.instance.release(m);
    _ticker.dispose();
    super.dispose();
  }

  void _setMusic(String? file) {
    final m = _music;
    if (m != null) AudioService.instance.release(m);
    _music = file == null ? null : AudioService.instance.enterFile(file);
  }

  void _openLevel(int n) {
    final services = GameServicesScope.of(context);
    if (!services.race.isUnlocked(n)) {
      AudioService.instance.play(Sfx.hmm, volume: .6);
      return;
    }
    AudioService.instance.play(Sfx.pop);
    _level = RaceLevels.level(n);
    _setMusic(_level.world.musicFile);
    setState(() => _phase = _Phase.select);
  }

  void _toMap() {
    _setMusic(null);
    setState(() {
      _phase = _Phase.map;
      _result = null;
      _holding = false;
    });
  }

  void _choose(SeaFriend friend) {
    AudioService.instance.play(friend == SeaFriend.ahto ? Sfx.pop : Sfx.whale);
    AudioService.instance.play(Sfx.giggle, volume: .9);
    setState(() => _chosen = friend);
  }

  void _buildCourse() {
    final rng = math.Random(_level.seed);
    final length = _trackLength;
    _pickups.clear();
    _bumpers.clear();
    _currents.clear();
    _rings.clear();
    // Desen çeşitliliği ilerleyen seviyelerde artar.
    final patterns = math.min(5, 2 + _level.number ~/ 6);
    var x = 650.0;
    var segment = 0;
    while (x < length - 700) {
      final pattern = rng.nextInt(patterns);
      final baseY = .15 + rng.nextDouble() * .7;
      const n = 6;
      for (var k = 0; k < n; k++) {
        final px = x + k * 95.0;
        final double py = switch (pattern) {
          0 => baseY, // düz sıra
          1 => .5 + math.sin(k / (n - 1) * math.pi * 2) * .3, // dalga
          2 => k.isEven ? .25 : .75, // zikzak
          3 => baseY - math.sin(k / (n - 1) * math.pi) * .25, // kemer
          _ => .12 + k / (n - 1) * .76, // çapraz
        };
        final kind = k == n ~/ 2
            ? RacePickup.rainbowStar
            : (k.isEven ? RacePickup.coin : RacePickup.pearl);
        _pickups.add(_Pickup(px, py.clamp(.08, .92), kind));
      }
      x += n * 95.0;
      // Hız baloncuğu
      if (segment.isOdd) {
        _pickups.add(
          _Pickup(x + 120, .15 + rng.nextDouble() * .7, RacePickup.boost),
        );
      }
      // Halka
      if (_level.hasRings && segment % 3 == 1) {
        _rings.add(_Ring(x + 300, .2 + rng.nextDouble() * .6));
      }
      // Yumuşak engel: dünya ilerledikçe biraz daha sık.
      if (_level.hasBumpers && rng.nextDouble() < .35 + _level.stage * .03) {
        _bumpers.add(_Bumper(x + 420, .15 + rng.nextDouble() * .7));
      }
      // Akıntı
      if (_level.hasCurrents && segment % 4 == 2) {
        final y = .2 + rng.nextDouble() * .6;
        _currents.add(_Current(x + 100, x + 800, y));
      }
      x += 520 + rng.nextDouble() * 260 - _level.stage * 8;
      segment++;
    }
    _totalCollectible = _pickups
        .where((p) => p.kind != RacePickup.boost)
        .length;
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
    _buildCourse();
    _collected.clear();
    _rewarded = false;
    _result = null;
    GameServicesScope.of(context).beginGame();
    AudioService.instance.play(Sfx.go);
    setState(() {
      _phase = _Phase.countdown;
      _count = 3;
      _phaseTime = 0;
    });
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
      case _Phase.podium || _Phase.select || _Phase.map:
        break;
    }
    if (mounted) setState(() {});
  }

  void _step(double dt) {
    final length = _trackLength;
    final player = _player;
    player.boost = math.max(0, player.boost - dt);
    _inCurrent = _currents.any(
      (c) =>
          player.x > c.x0 && player.x < c.x1 && (player.y - c.y).abs() < .13,
    );
    final playerSpeed =
        (_holding ? _holdSpeed : _idleSpeed) +
        (player.boost > 0 ? _boostSpeed : 0) +
        (_inCurrent ? 120 : 0);
    player.x = math.min(length + 260, player.x + playerSpeed * dt);
    if (_holding) {
      AudioService.instance.play(Sfx.swoosh, volume: .25, gapMs: 700);
    }

    for (final (i, r) in _racers.indexed) {
      if (r.player) continue;
      final wobble = math.sin(_time * (1.1 + i * .3) + i) * 35;
      var speed = 230.0 + wobble;
      final gap = r.x - player.x;
      if (gap > 220) speed = 95; // öndeyse bekler
      if (gap < -340) speed = 330; // gerideyse yetişir
      r.x += speed * dt;
      // Son düzlükte oyuncunun hemen arkasında kalırlar.
      if (r.x > length - 650) {
        r.x = math.min(r.x, player.x - 50 - i * 22);
      }
      // Doğal yüzüş: hafif dalgalanma ve engellerden kaçınma.
      var target = r.lane + math.sin(_time * 1.6 + i * 2) * .03;
      for (final b in _bumpers) {
        final dx = b.x - r.x;
        if (dx > -60 && dx < 260 && (b.y - target).abs() < .14) {
          target += target > b.y ? .16 : -.16;
        }
      }
      r.y += (target.clamp(.06, .94) - r.y) * math.min(1, dt * 3);
    }

    for (final p in _pickups) {
      if (p.taken) continue;
      if ((p.x - player.x).abs() < 70 && (p.y - player.y).abs() < .12) {
        p.taken = true;
        p.takenAt = _time;
        _collected[p.kind] = (_collected[p.kind] ?? 0) + 1;
        switch (p.kind) {
          case RacePickup.boost:
            player.boost = 1.6;
            AudioService.instance.play(Sfx.swoosh);
            AudioService.instance.play(Sfx.boing, volume: .6);
          case RacePickup.rainbowStar:
            AudioService.instance.play(Sfx.sparkle);
          case RacePickup.pearl:
            AudioService.instance.play(Sfx.pop, volume: .7, gapMs: 60);
          case RacePickup.coin:
            AudioService.instance.play(Sfx.coin, volume: .7, gapMs: 60);
        }
      }
    }
    for (final ring in _rings) {
      if (ring.passed) continue;
      if ((ring.x - player.x).abs() < 45 && (ring.y - player.y).abs() < .14) {
        ring.passed = true;
        ring.passedAt = _time;
        player.boost = math.max(player.boost, 1.2);
        AudioService.instance.play(Sfx.chirp);
      }
    }
    for (final b in _bumpers) {
      if ((b.x - player.x).abs() < 75 &&
          (b.y - player.y).abs() < .13 &&
          _time - b.hitAt > .6) {
        b.hitAt = _time;
        final dir = player.y >= b.y ? 1.0 : -1.0;
        player.y = (player.y + dir * .2).clamp(.05, .95);
        AudioService.instance.play(Sfx.boing, volume: .7);
      }
    }

    if (player.x >= length && player.finishedAt < 0) {
      player.finishedAt = _time;
      AudioService.instance.play(Sfx.celebrate);
    }
    // Oyuncu bitirdikten sonra diğerleri de çizgiyi geçer.
    if (player.finishedAt >= 0) {
      for (final (i, r) in _racers.indexed) {
        if (r.player) continue;
        r.x += (260 - i * 20) * dt;
        if (r.x >= length && r.finishedAt < 0) r.finishedAt = _time;
      }
      if (_racers.every((r) => r.finishedAt >= 0) &&
          _time - _racers.map((r) => r.finishedAt).reduce(math.max) > .6) {
        _phase = _Phase.podium;
        _phaseTime = 0;
        _holding = false;
        _finish();
      }
    }
  }

  Future<void> _finish() async {
    if (_rewarded) return;
    _rewarded = true;
    AudioService.instance.play(Sfx.cheer);
    final services = GameServicesScope.of(context);
    final stars = RaceLevels.starsFor(_collectedCount, _totalCollectible);
    final result = await services.race.finish(
      _level.number,
      stars: stars,
      coinsCollected: _collected[RacePickup.coin] ?? 0,
    );
    services.lastReward.value = result.coins;
    if (mounted) setState(() => _result = result);
  }

  void _replay() {
    AudioService.instance.play(Sfx.tap);
    _start();
  }

  void _next() {
    final n = _level.number + 1;
    if (n > RaceLevels.count) return;
    AudioService.instance.play(Sfx.tap);
    _level = RaceLevels.level(n);
    _setMusic(_level.world.musicFile);
    _start();
  }

  void _home() {
    AudioService.instance.play(Sfx.tap);
    Navigator.of(context).popUntil((r) => r.isFirst);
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
      body: switch (_phase) {
        _Phase.map => _RaceMap(
          time: _time,
          onBack: () => Navigator.maybePop(context),
          onSelect: _openLevel,
        ),
        _Phase.select => _buildSelect(),
        _ => _buildRace(),
      },
    );
  }

  // ------------------------------------------------------------ seçim ekranı
  Widget _buildSelect() {
    final world = _level.world;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: world.water,
        ),
      ),
      child: Column(
        children: [
          GameTopBar(
            title: '${widget.region.title} · ${_level.number}',
            subtitle: world.title,
            onBack: _toMap,
            trailing: _LevelBadge(level: _level),
          ),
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
        final cam = math.min(player.x - w * .3, _trackLength + 300 - w);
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
                    world: _level.world,
                    trackLength: _trackLength,
                    camera: cam,
                    time: _time,
                    bandTop: bandTop,
                    bandHeight: bandH,
                    pickups: _pickups,
                    bumpers: _bumpers,
                    currents: _currents,
                    rings: _rings,
                    trail: (_holding || player.boost > .3) &&
                            _phase == _Phase.race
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
                                  r.boost > 0
                                      ? const Color(0xCC7FF3FF)
                                      : const Color(0xAAFFF3A0),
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
                title: '${_level.world.title} · ${_level.number}',
                subtitle: 'Basılı tut: hızlı yüz! Kaydır: topla',
                onBack: _toMap,
                trailing: _PickupCounter(collected: _collected),
              ),
            ),
            Positioned(
              left: w * .2,
              right: w * .2,
              top: h * .155,
              child: _ProgressStrip(
                racers: _racers,
                trackLength: _trackLength,
              ),
            ),
            if (_phase == _Phase.countdown)
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(child: _CountdownBadge(count: _count)),
                ),
              ),
            if (_phase == _Phase.race && player.x < 900 && !_holding)
              Positioned(
                left: w * .55,
                top: h * .5,
                child: IgnorePointer(child: _TouchHint(time: _time)),
              ),
            if (_phase == _Phase.podium) ...[
              Positioned.fill(child: _Podium(racers: _racers)),
              if (_phaseTime > 3.2 && _result != null)
                Positioned.fill(
                  child: _RaceResults(
                    level: _level,
                    result: _result!,
                    collected: _collected,
                    onReplay: _replay,
                    onNext: _level.number < RaceLevels.count ? _next : null,
                    onHome: _home,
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
