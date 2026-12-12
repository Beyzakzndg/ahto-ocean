import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class AhtoCharacter extends StatefulWidget {
  const AhtoCharacter({super.key, this.size = 260, this.heroTag});

  final double size;
  final String? heroTag;

  @override
  State<AhtoCharacter> createState() => _AhtoCharacterState();
}

class _AhtoCharacterState extends State<AhtoCharacter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/characters/ahto.png',
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder: (context, error, stackTrace) => Container(
        width: widget.size * .72,
        height: widget.size * .72,
        decoration: const BoxDecoration(
          color: Color(0xFFFF8B32),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.sentiment_very_satisfied_rounded,
          color: Colors.white,
          size: widget.size * .38,
        ),
      ),
    );
    return AnimatedBuilder(
      animation: _controller,
      child: widget.heroTag == null
          ? image
          : Hero(tag: widget.heroTag!, child: image),
      builder: (context, child) {
        final wave = math.sin(_controller.value * math.pi * 2);
        return Transform.translate(
          offset: Offset(0, wave * 8),
          child: Transform.rotate(angle: wave * .018, child: child),
        );
      },
    );
  }
}
