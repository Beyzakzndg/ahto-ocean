import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Ton döndürme matrisi (sprite'ları farklı renklerde göstermek için).
List<double> hueRotation(double degrees) {
  final a = degrees * math.pi / 180;
  final c = math.cos(a);
  final s = math.sin(a);
  return [
    .213 + c * .787 - s * .213,
    .715 - c * .715 - s * .715,
    .072 - c * .072 + s * .928,
    0,
    0, //
    .213 - c * .213 + s * .143,
    .715 + c * .285 + s * .140,
    .072 - c * .072 - s * .283,
    0,
    0, //
    .213 - c * .213 - s * .787,
    .715 - c * .715 + s * .715,
    .072 + c * .928 + s * .072,
    0,
    0, //
    0, 0, 0, 1, 0,
  ];
}

/// 3D yengeç sprite'ı; [hue] ile rengi değişir.
class CrabSprite extends StatelessWidget {
  const CrabSprite({super.key, this.hue = 0, this.blink = false});

  final double hue;
  final bool blink;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      blink ? 'assets/characters/crab_blink.png' : 'assets/characters/crab.png',
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
    if (hue == 0) return image;
    return ColorFiltered(
      colorFilter: ColorFilter.matrix(hueRotation(hue)),
      child: image,
    );
  }
}

/// Karakter sprite'ı (ör. 'turtle', 'orca_front', 'shipwreck').
class CharacterSprite extends StatelessWidget {
  const CharacterSprite(this.name, {super.key, this.flip = false});

  final String name;
  final bool flip;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/characters/$name.png',
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
    return flip
        ? Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(-1, 1, 1),
            child: image,
          )
        : image;
  }
}
