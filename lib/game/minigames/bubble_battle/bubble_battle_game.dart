import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show Colors, HSVColor;
import '../../../services/audio_service.dart';

enum BubblePower { normal, bomb, gold, rainbow, giant }

class BubbleBattleStatus {
  const BubbleBattleStatus({
    required this.wave,
    required this.friendsLeft,
    required this.power,
    required this.completed,
  });

  final int wave;
  final int friendsLeft;
  final BubblePower power;
  final bool completed;

  String get powerName => switch (power) {
    BubblePower.normal => 'Normal',
    BubblePower.bomb => 'Bomba',
    BubblePower.gold => 'Altın',
    BubblePower.rainbow => 'Gökkuşağı',
    BubblePower.giant => 'Dev',
  };
}

class BubbleBattleGame extends FlameGame {
  BubbleBattleGame({required this.onCompleted})
    : status = ValueNotifier(
        const BubbleBattleStatus(
          wave: 1,
          friendsLeft: 0,
          power: BubblePower.normal,
          completed: false,
        ),
      );

  final VoidCallback onCompleted;
  final ValueNotifier<BubbleBattleStatus> status;
  final _random = math.Random();
  final List<_Shot> _shots = [];
  final List<_SeaFriend> _friends = [];
  final List<_Spark> _sparks = [];

  Vector2 _player = Vector2(130, 300);
  int _wave = 1;
  int _shotIndex = 0;
  double _betweenWaves = 0;
  bool _started = false;
  bool _completed = false;

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (!_started && size.x > 10 && size.y > 10) {
      _started = true;
      _player = Vector2(size.x * .17, size.y * .58);
      _spawnWave();
    }
    _player.x = _player.x.clamp(58, math.max(58, size.x - 58));
    _player.y = _player.y.clamp(76, math.max(76, size.y - 58));
  }

  void movePlayer(Offset delta) {
    _player.add(Vector2(delta.dx, delta.dy));
    _player.x = _player.x.clamp(58, math.max(58, size.x - 58));
    _player.y = _player.y.clamp(78, math.max(78, size.y - 58));
  }

  void fireAt(Offset localPosition) {
    AudioService.instance.play(Sfx.pop, volume: .6);
    if (_completed || size.x <= 0) return;
    final target = Vector2(localPosition.dx, localPosition.dy);
    final direction = target - _player;
    if (direction.length2 < 16) return;
    direction.normalize();
    final power = BubblePower.values[_shotIndex % BubblePower.values.length];
    _shotIndex++;
    _shots.add(
      _Shot(
        position: _player.clone() + direction * 38,
        velocity: direction * 390,
        power: power,
        radius: power == BubblePower.giant ? 28 : 15,
      ),
    );
    _publish(power: BubblePower.values[_shotIndex % BubblePower.values.length]);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!_started || _completed) return;

    for (final shot in _shots) {
      shot.position.add(shot.velocity * dt);
      shot.age += dt;
      shot.radius += math.sin(shot.age * 8) * dt * 2;
    }
    _shots.removeWhere(
      (shot) =>
          shot.position.x < -50 ||
          shot.position.x > size.x + 50 ||
          shot.position.y < -50 ||
          shot.position.y > size.y + 50 ||
          shot.age > 4,
    );

    for (final friend in _friends) {
      friend.phase += dt;
      friend.position.add(friend.velocity * dt);
      friend.position.y += math.sin(friend.phase * 3) * dt * 12;
      if (friend.position.x < size.x * .42 || friend.position.x > size.x - 48) {
        friend.velocity.x *= -1;
      }
      if (friend.position.y < 105 || friend.position.y > size.y - 52) {
        friend.velocity.y *= -1;
      }
    }

    for (final shot in List<_Shot>.of(_shots)) {
      for (final friend in List<_SeaFriend>.of(_friends)) {
        final reach = shot.radius + friend.radius;
        if (shot.position.distanceToSquared(friend.position) <= reach * reach) {
          _hit(shot, friend);
          break;
        }
      }
    }

    for (final spark in _sparks) {
      spark.age += dt;
      spark.position.add(spark.velocity * dt);
      spark.velocity.y += 24 * dt;
    }
    _sparks.removeWhere((spark) => spark.age > 1.1);

    if (_friends.isEmpty && _betweenWaves <= 0) {
      _betweenWaves = 1.15;
    }
    if (_betweenWaves > 0) {
      _betweenWaves -= dt;
      if (_betweenWaves <= 0) {
        if (_wave < 3) {
          _wave++;
          _spawnWave();
        } else {
          _completed = true;
          _publish(completed: true);
          onCompleted();
        }
      }
    }
  }

  void _hit(_Shot shot, _SeaFriend friend) {
    AudioService.instance.play(Sfx.pop);
    _shots.remove(shot);
    final damage = switch (shot.power) {
      BubblePower.normal => 1,
      BubblePower.gold => 2,
      BubblePower.bomb => 2,
      BubblePower.rainbow => 2,
      BubblePower.giant => 2,
    };
    friend.health -= damage;
    _burst(
      shot.position,
      _colorFor(shot.power),
      shot.power == BubblePower.bomb ? 22 : 12,
    );

    if (shot.power == BubblePower.bomb) {
      for (final nearby in List<_SeaFriend>.of(_friends)) {
        if (nearby != friend &&
            nearby.position.distanceTo(friend.position) < 145) {
          nearby.health--;
          _burst(nearby.position, const Color(0xFFFFA23C), 8);
          if (nearby.health <= 0) _capture(nearby);
        }
      }
    }
    if (friend.health <= 0) _capture(friend);
    _publish();
  }

  void _capture(_SeaFriend friend) {
    AudioService.instance.play(Sfx.sparkle);
    if (!_friends.remove(friend)) return;
    _burst(friend.position, const Color(0xFFB8F8FF), friend.boss ? 34 : 18);
  }

  void _burst(Vector2 origin, Color color, int count) {
    for (var i = 0; i < count; i++) {
      final angle = _random.nextDouble() * math.pi * 2;
      final speed = 45 + _random.nextDouble() * 130;
      _sparks.add(
        _Spark(
          position: origin.clone(),
          velocity: Vector2(math.cos(angle), math.sin(angle)) * speed,
          color: color,
          radius: 3 + _random.nextDouble() * 6,
        ),
      );
    }
  }

  void _spawnWave() {
    _shots.clear();
    final count = _wave == 1 ? 5 : (_wave == 2 ? 7 : 3);
    for (var i = 0; i < count; i++) {
      final boss = _wave == 3 && i == 1;
      final radius = boss ? 58.0 : (_wave == 2 && i.isEven ? 34.0 : 27.0);
      _friends.add(
        _SeaFriend(
          position: Vector2(
            size.x * (.55 + _random.nextDouble() * .35),
            125 + _random.nextDouble() * math.max(80, size.y - 220),
          ),
          velocity: Vector2(
            (_random.nextBool() ? 1 : -1) * (24 + _random.nextDouble() * 28),
            -12 + _random.nextDouble() * 24,
          ),
          radius: radius,
          health: boss ? 7 : (radius > 30 ? 2 : 1),
          boss: boss,
          hue: _random.nextDouble() * 360,
        ),
      );
    }
    _publish();
  }

  void _publish({BubblePower? power, bool? completed}) {
    status.value = BubbleBattleStatus(
      wave: _wave,
      friendsLeft: _friends.length,
      power: power ?? status.value.power,
      completed: completed ?? _completed,
    );
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    _drawCurrent(canvas);
    for (final shot in _shots) {
      _drawBubble(canvas, shot.position, shot.radius, shot.power);
    }
    for (final friend in _friends) {
      _drawCrab(canvas, friend);
    }
    for (final spark in _sparks) {
      final opacity = (1 - spark.age / 1.1).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(spark.position.x, spark.position.y),
        spark.radius * opacity,
        Paint()..color = spark.color.withValues(alpha: opacity),
      );
    }
    _drawAhto(canvas);
  }

  void _drawCurrent(Canvas canvas) {
    final path = Path()
      ..moveTo(0, size.y * .82)
      ..quadraticBezierTo(size.x * .28, size.y * .74, size.x * .5, size.y * .86)
      ..quadraticBezierTo(size.x * .77, size.y * .95, size.x, size.y * .78)
      ..lineTo(size.x, size.y)
      ..lineTo(0, size.y)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0x3096F8E8));
  }

  void _drawAhto(Canvas canvas) {
    final p = Offset(_player.x, _player.y);
    final orange = Paint()..color = const Color(0xFFFF8B32);
    for (var i = 0; i < 8; i++) {
      final angle = i / 8 * math.pi * 2 + .35;
      final end = p + Offset(math.cos(angle), math.sin(angle)) * 37;
      canvas.drawLine(
        p,
        end,
        orange
          ..strokeWidth = 18
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawCircle(p, 34, orange);
    canvas.drawOval(
      Rect.fromCenter(center: p + const Offset(-12, -5), width: 14, height: 19),
      Paint()..color = Colors.white,
    );
    canvas.drawOval(
      Rect.fromCenter(center: p + const Offset(12, -5), width: 14, height: 19),
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      p + const Offset(-10, -3),
      5,
      Paint()..color = const Color(0xFF3E261E),
    );
    canvas.drawCircle(
      p + const Offset(10, -3),
      5,
      Paint()..color = const Color(0xFF3E261E),
    );
    canvas.drawArc(
      Rect.fromCenter(center: p + const Offset(0, 7), width: 20, height: 14),
      .15,
      math.pi - .3,
      false,
      Paint()
        ..color = const Color(0xFF7D382C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  void _drawBubble(
    Canvas canvas,
    Vector2 position,
    double radius,
    BubblePower power,
  ) {
    final center = Offset(position.x, position.y);
    final color = _colorFor(power);
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = color.withValues(alpha: .2),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = power == BubblePower.giant ? 5 : 3
        ..color = color.withValues(alpha: .9),
    );
    canvas.drawCircle(
      center - Offset(radius * .33, radius * .37),
      radius * .2,
      Paint()..color = Colors.white.withValues(alpha: .75),
    );
    if (power == BubblePower.bomb) {
      canvas.drawCircle(
        center,
        radius * .35,
        Paint()..color = const Color(0xFFFF6C45),
      );
    }
  }

  Color _colorFor(BubblePower power) => switch (power) {
    BubblePower.normal => const Color(0xFFA8F6FF),
    BubblePower.bomb => const Color(0xFFFF8B49),
    BubblePower.gold => const Color(0xFFFFD956),
    BubblePower.rainbow => const Color(0xFFD58DFF),
    BubblePower.giant => const Color(0xFF72E7C5),
  };

  void _drawCrab(Canvas canvas, _SeaFriend friend) {
    final p = Offset(friend.position.x, friend.position.y);
    final color = HSVColor.fromAHSV(
      1,
      friend.boss ? 18 : friend.hue,
      .62,
      .98,
    ).toColor();
    final body = Paint()..color = color;
    canvas.drawCircle(p, friend.radius, body);
    canvas.drawCircle(
      p + Offset(-friend.radius * .42, -friend.radius * .58),
      friend.radius * .28,
      body,
    );
    canvas.drawCircle(
      p + Offset(friend.radius * .42, -friend.radius * .58),
      friend.radius * .28,
      body,
    );
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        final start =
            p +
            Offset(side * friend.radius * .55, (i - 1) * friend.radius * .32);
        final end =
            start +
            Offset(side * friend.radius * .62, (i - 1) * friend.radius * .18);
        canvas.drawLine(
          start,
          end,
          Paint()
            ..color = color
            ..strokeWidth = 7
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    for (final x in [-.34, .34]) {
      final eye = p + Offset(friend.radius * x, -friend.radius * .25);
      canvas.drawCircle(
        eye,
        friend.radius * .18,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        eye,
        friend.radius * .08,
        Paint()..color = const Color(0xFF15384C),
      );
    }
    canvas.drawArc(
      Rect.fromCenter(
        center: p + Offset(0, friend.radius * .15),
        width: friend.radius,
        height: friend.radius * .6,
      ),
      .1,
      math.pi - .2,
      false,
      Paint()
        ..color = const Color(0xFF7C3A39)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    if (friend.boss) {
      final crown = Path()
        ..moveTo(p.dx - 28, p.dy - friend.radius * .88)
        ..lineTo(p.dx - 18, p.dy - friend.radius * 1.3)
        ..lineTo(p.dx, p.dy - friend.radius)
        ..lineTo(p.dx + 18, p.dy - friend.radius * 1.3)
        ..lineTo(p.dx + 28, p.dy - friend.radius * .88)
        ..close();
      canvas.drawPath(crown, Paint()..color = const Color(0xFFFFD34C));
    }
  }
}

class _Shot {
  _Shot({
    required this.position,
    required this.velocity,
    required this.power,
    required this.radius,
  });

  final Vector2 position;
  final Vector2 velocity;
  final BubblePower power;
  double radius;
  double age = 0;
}

class _SeaFriend {
  _SeaFriend({
    required this.position,
    required this.velocity,
    required this.radius,
    required this.health,
    required this.boss,
    required this.hue,
  });

  final Vector2 position;
  final Vector2 velocity;
  final double radius;
  int health;
  final bool boss;
  final double hue;
  double phase = 0;
}

class _Spark {
  _Spark({
    required this.position,
    required this.velocity,
    required this.color,
    required this.radius,
  });

  final Vector2 position;
  final Vector2 velocity;
  final Color color;
  final double radius;
  double age = 0;
}
