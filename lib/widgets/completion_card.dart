import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/ocean_theme.dart';
import '../services/audio_service.dart';
import '../services/game_services.dart';
import 'ahto_character.dart';
import 'coin_widgets.dart';
import 'ocean_button.dart';

/// Oyun bitince gösterilen kutlama.
///
/// Önce sahnenin üstünde konfeti baloncukları uçar (çocuk ödül anını —
/// açılan sandığı, kavuşan balıkları — görebilsin diye sahne kararmaz),
/// [revealDelay] sonra kart yumuşakça belirir ve Ahto dans eder.
class CompletionCard extends StatefulWidget {
  const CompletionCard({
    super.key,
    required this.message,
    required this.onContinue,
    this.detail = 'Yeni okyanus bölgesi keşfedildi!',
    this.revealDelay = const Duration(milliseconds: 1500),
    this.continueLabel = 'Oyunlara Dön',
    this.continueIcon = Icons.grid_view_rounded,
  });

  final String message;
  final String detail;
  final VoidCallback onContinue;
  final Duration revealDelay;
  final String continueLabel;
  final IconData continueIcon;

  @override
  State<CompletionCard> createState() => _CompletionCardState();
}

class _CompletionCardState extends State<CompletionCard>
    with TickerProviderStateMixin {
  late final AnimationController _confetti;
  late final AnimationController _reveal;

  @override
  void initState() {
    super.initState();
    _confetti = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
    _reveal = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    AudioService.instance.play(Sfx.celebrate);
    AudioService.instance.play(Sfx.tada);
    Future<void>.delayed(widget.revealDelay, () {
      if (!mounted) return;
      _reveal.forward();
      AudioService.instance.play(Sfx.coin);
    });
  }

  @override
  void dispose() {
    _confetti.dispose();
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _reveal,
      builder: (context, _) {
        final v = Curves.easeOutBack.transform(_reveal.value);
        return Stack(
          children: [
            // Çocuk kutlama sırasında oyunda başka bir şeye dokunmasın.
            const Positioned.fill(child: AbsorbPointer()),
            Positioned.fill(
              child: ColoredBox(
                color: OceanColors.deep.withValues(alpha: .5 * _reveal.value),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _confetti,
                  builder: (context, _) =>
                      CustomPaint(painter: _ConfettiPainter(_confetti.value)),
                ),
              ),
            ),
            if (_reveal.value > 0)
              Center(
                child: Opacity(
                  opacity: _reveal.value.clamp(0, 1),
                  child: Transform.scale(scale: .7 + v * .3, child: _card()),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _card() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = MediaQuery.sizeOf(context).height < 520;
        return Container(
          width: 520,
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * .86,
          ),
          padding: EdgeInsets.fromLTRB(28, compact ? 12 : 18, 28, 22),
          decoration: BoxDecoration(
            color: OceanColors.cream,
            borderRadius: BorderRadius.circular(38),
            border: Border.all(color: Colors.white, width: 5),
            boxShadow: const [
              BoxShadow(color: Color(0x5500192A), blurRadius: 30),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AhtoCharacter(
                size: compact ? 120 : 160,
                mood: AhtoMood.celebrate,
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: OceanColors.coral,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.detail,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: OceanColors.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    _RewardChip(compact: compact),
                    SizedBox(height: compact ? 12 : 20),
                    OceanButton(
                      label: widget.continueLabel,
                      icon: widget.continueIcon,
                      compact: true,
                      onPressed: widget.onContinue,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter(this.t);

  final double t;

  static const _colors = [
    Color(0xFFFFD45E),
    Color(0xFFFF7B70),
    Color(0xFF7FE3F0),
    Color(0xFFB98CF0),
    Color(0xFF8BE07A),
    Colors.white,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 34; i++) {
      final seed = i * 37.17;
      final speed = .55 + (i % 5) * .12;
      final phase = (t * speed + (seed % 1)) % 1;
      final x =
          (math.sin(seed) * .5 + .5) * size.width +
          math.sin(phase * math.pi * 4 + i) * 26;
      final y = size.height * (1.05 - phase * 1.15);
      final r = 6.0 + (i % 4) * 3;
      final color = _colors[i % _colors.length];
      if (i % 3 == 0) {
        canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = Colors.white.withValues(alpha: .85),
        );
        canvas.drawCircle(
          Offset(x - r * .35, y - r * .35),
          r * .25,
          Paint()..color = Colors.white,
        );
      } else {
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(phase * math.pi * 6 + i);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: r * 1.6,
              height: r * .8,
            ),
            const Radius.circular(3),
          ),
          Paint()..color = color,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.t != t;
}

/// Bu oyunda kazanılan altın.
class _RewardChip extends StatelessWidget {
  const _RewardChip({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final services = GameServicesScope.maybeOf(context);
    if (services == null) return const SizedBox.shrink();
    return ValueListenableBuilder<int?>(
      valueListenable: services.lastReward,
      builder: (context, reward, _) {
        if (reward == null || reward <= 0) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(top: compact ? 8 : 12),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: .4, end: 1),
            duration: const Duration(milliseconds: 600),
            curve: Curves.elasticOut,
            builder: (context, v, child) =>
                Transform.scale(scale: v, child: child),
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 6, 18, 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1C2),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: OceanColors.yellow, width: 3),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CoinIcon(size: 36),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '+$reward altın',
                        style: const TextStyle(
                          color: Color(0xFFB0700F),
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
