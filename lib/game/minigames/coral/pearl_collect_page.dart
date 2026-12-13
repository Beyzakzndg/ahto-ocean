import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../widgets/guide_hand.dart';
import '../../../widgets/sea_art.dart';
import '../common/mini_game_shell.dart';

/// İnci Toplama: Ahto parmağı takip ederek yüzer; değdiği inciler
/// kavanoza uçar. Yön verme / takip mekaniği.
class PearlCollectPage extends StatefulWidget {
  const PearlCollectPage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<PearlCollectPage> createState() => _PearlCollectPageState();
}

class _Pearl {
  _Pearl(this.pos, this.phase);
  final Offset pos; // 0..1
  final double phase;
  double flying = -1; // -1 = yerinde, 0..1 = kavanoza uçuyor
}

class _PearlCollectPageState extends State<PearlCollectPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  )..repeat();
  final _pearls = <_Pearl>[];
  Offset _ahto = const Offset(.15, .55);
  Offset? _target;
  bool _facingLeft = false;
  double _lastT = 0;
  int _collected = 0;
  Size _size = Size.zero;

  @override
  void initState() {
    super.initState();
    final rng = math.Random();
    final spots = <Offset>[];
    while (spots.length < 12) {
      final p = Offset(
        .3 + rng.nextDouble() * .62,
        .2 + rng.nextDouble() * .66,
      );
      if (spots.every((s) => (s - p).distance > .14)) spots.add(p);
    }
    for (final p in spots) {
      _pearls.add(_Pearl(p, rng.nextDouble() * 6));
    }
    _clock.addListener(_tick);
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _tick() {
    final t = _clock.value * 20;
    var dt = t - _lastT;
    if (dt < 0) dt += 20;
    _lastT = t;
    dt = math.min(dt, .05);
    final target = _target;
    if (target != null && _size != Size.zero) {
      final d = target - _ahto;
      final step = math.min(d.distance, dt * .55);
      if (d.distance > .002) {
        _ahto += d / d.distance * step;
        if (d.dx.abs() > .01) _facingLeft = d.dx < 0;
      }
    }
    final aspect = _size.height == 0 ? 1 : _size.width / _size.height;
    for (final p in _pearls) {
      if (p.flying >= 0) {
        p.flying = math.min(1, p.flying + dt * 1.8);
        continue;
      }
      final dx = (p.pos.dx - _ahto.dx) * aspect;
      final dy = p.pos.dy - _ahto.dy;
      if (math.sqrt(dx * dx + dy * dy) < .11) {
        p.flying = 0;
        _collected++;
        AudioService.instance.play(Sfx.sparkle, gapMs: 0);
        if (_collected % 4 == 0) AudioService.instance.play(Sfx.chirp);
      }
    }
    setState(() {});
  }

  void _steer(Offset local) {
    if (_size == Size.zero) return;
    _target = Offset(
      (local.dx / _size.width).clamp(.05, .95),
      (local.dy / _size.height).clamp(.08, .92),
    );
  }

  @override
  Widget build(BuildContext context) {
    final done =
        _collected == _pearls.length && _pearls.every((p) => p.flying >= 1);
    return MiniGameShell(
      region: widget.region,
      done: done,
      progress: _collected / _pearls.length,
      depth: 2.2,
      doneMessage: 'Kavanoz doldu!',
      doneDetail: 'Bütün incileri topladın.',
      child: LayoutBuilder(
        builder: (context, c) {
          _size = c.biggest;
          final w = _size.width;
          final h = _size.height;
          final t = _clock.value * 20;
          final ahtoSize = math.min(w * .14, h * .26);
          final jar = Offset(w * .07, h * .2);
          Offset px(Offset p) => Offset(p.dx * w, p.dy * h);
          _Pearl? nearest;
          for (final p in _pearls) {
            if (p.flying >= 0) continue;
            if (nearest == null ||
                (p.pos - _ahto).distance < (nearest.pos - _ahto).distance) {
              nearest = p;
            }
          }
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (d) => _steer(d.localPosition),
            onPanUpdate: (d) => _steer(d.localPosition),
            onTapDown: (d) => _steer(d.localPosition),
            child: Stack(
              children: [
                // Dekor: kenarlarda açılıp kapanan istiridyeler
                for (final (x, y) in [(.35, .9), (.62, .93), (.88, .88)])
                  Positioned(
                    left: x * w - 45,
                    top: y * h - 60,
                    child: Transform.scale(
                      scaleY: .85 + math.sin(t * 1.3 + x * 9).abs() * .2,
                      child: const SeaItemArt(SeaItem.clam, size: 90),
                    ),
                  ),
                Positioned(
                  left: jar.dx - 50,
                  top: jar.dy - 50,
                  child: _Jar(fill: _collected / _pearls.length),
                ),
                for (var i = 0; i < _pearls.length; i++)
                  if (_pearls[i].flying < 1)
                    _pearlWidget(_pearls[i], px(_pearls[i].pos), jar, t, i),
                Positioned(
                  left: _ahto.dx * w - ahtoSize / 2,
                  top: _ahto.dy * h - ahtoSize / 2 + math.sin(t * 3) * 5,
                  width: ahtoSize,
                  height: ahtoSize,
                  child: IgnorePointer(
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.diagonal3Values(
                        _facingLeft ? -1 : 1,
                        1,
                        1,
                      ),
                      child: Image.asset(
                        'assets/characters/ahto.png',
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
                if (_collected == 0 && nearest != null)
                  Positioned.fill(
                    child: GuideHand.drag(
                      from: px(_ahto),
                      to: px(nearest.pos),
                      visible: _target == null,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _pearlWidget(_Pearl p, Offset at, Offset jar, double t, int i) {
    var pos = at + Offset(0, math.sin(t * 2 + p.phase) * 6);
    var size = 72.0;
    if (p.flying >= 0) {
      final k = Curves.easeIn.transform(p.flying);
      pos = Offset.lerp(pos, jar, k)! + Offset(0, -math.sin(k * math.pi) * 80);
      size *= 1 - k * .5;
    }
    return Positioned(
      key: Key('pearl_$i'),
      left: pos.dx - size / 2,
      top: pos.dy - size / 2,
      child: IgnorePointer(
        child: SeaItemArt(SeaItem.pearl, size: size, glow: p.flying < 0),
      ),
    );
  }
}

class _Jar extends StatelessWidget {
  const _Jar({required this.fill});
  final double fill;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 100,
    height: 120,
    child: CustomPaint(painter: _JarPainter(fill)),
  );
}

class _JarPainter extends CustomPainter {
  _JarPainter(this.fill);
  final double fill;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(8, 22, size.width - 16, size.height - 26),
      const Radius.circular(26),
    );
    canvas.drawRRect(r, Paint()..color = const Color(0x55E6F7FF));
    canvas.save();
    canvas.clipRRect(r);
    final top = r.bottom - r.height * fill;
    final rng = math.Random(2);
    for (var i = 0; i < (fill * 14).round(); i++) {
      final c = Offset(
        r.left + 14 + rng.nextDouble() * (r.width - 28),
        r.bottom - 10 - rng.nextDouble() * (r.bottom - top - 10).clamp(0, 999),
      );
      canvas.drawCircle(
        c,
        9,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.4, -.4),
            colors: [Colors.white, Color(0xFFE7D9F5)],
          ).createShader(Rect.fromCircle(center: c, radius: 9)),
      );
    }
    canvas.restore();
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, 8, size.width - 8, 20),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFFFF8A65),
    );
    canvas.drawRect(
      Rect.fromLTWH(r.left + 10, r.top + 14, 8, r.height * .5),
      Paint()..color = Colors.white.withValues(alpha: .5),
    );
  }

  @override
  bool shouldRepaint(covariant _JarPainter old) => old.fill != fill;
}
