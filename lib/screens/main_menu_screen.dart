import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/ocean_theme.dart';
import '../models/home_room.dart';
import '../models/sea_friend.dart';
import '../widgets/sea_friend_sprite.dart';
import '../services/audio_service.dart';
import '../widgets/ahto_character.dart';
import '../widgets/coin_widgets.dart';
import '../widgets/dressed_ahto.dart';
import '../widgets/settings_dialog.dart';
import '../widgets/town_art.dart';
import 'house_screen.dart';
import 'market_screen.dart';
import 'worlds_screen.dart';

/// Ana menü: hareketli bir su altı kasabası. Her bina bir bölüme açılır.
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..repeat();

  double get _t => _clock.value * 60;

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _open(Widget page) {
    AudioService.instance.play(Sfx.swoosh);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  /// Ekranı yavaşça boydan boya geçen bir deniz arkadaşı.
  Widget _swimmer(SeaFriend friend, int i, double w, double h) {
    final size = h * (.17 - i * .02);
    final period = 34.0 + i * 9;
    final phase = ((_t + i * 13) % period) / period;
    final leftToRight = i.isEven;
    final x = leftToRight
        ? -size + phase * (w + size * 2)
        : w + size - phase * (w + size * 2);
    final y = h * (.16 + i * .07) + math.sin(_t * .8 + i) * h * .02;
    return Positioned(
      left: x - size / 2,
      top: y,
      child: IgnorePointer(
        child: Opacity(
          opacity: .92,
          child: SeaFriendSprite(
            friend: friend,
            size: size,
            flip: !leftToRight,
            seed: i,
            mood: FriendMood.swim,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final buildingH = h * .5;
          final specs = [
            (
              TownBuilding.gameWorld,
              'Oyun Dünyası',
              const Key('world_button'),
              .015,
              .29,
              const Color(0xFFE0607A),
              () => _open(const WorldsScreen()),
            ),
            (
              TownBuilding.market,
              'Ahto Market',
              const Key('market_button'),
              .275,
              .22,
              const Color(0xFFFF6F61),
              () => _open(const MarketScreen()),
            ),
            (
              TownBuilding.home,
              "Ahto'nun Evi",
              const Key('home_button'),
              .5,
              .23,
              const Color(0xFFF08A68),
              () => _open(const HouseScreen()),
            ),
            (
              TownBuilding.dressing,
              'Giyinme Odası',
              const Key('dressing_button'),
              .74,
              .245,
              const Color(0xFF9C6AD6),
              () => _open(const HouseScreen(initialRoom: HomeRoom.dressing)),
            ),
          ];
          return AnimatedBuilder(
            animation: _clock,
            builder: (context, _) => Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: TownBackdropPainter(_t)),
                ),
                for (final (i, s) in specs.indexed)
                  Positioned(
                    left: w * s.$4,
                    width: w * s.$5,
                    bottom: h * .09,
                    height: buildingH,
                    child: _BuildingButton(
                      key: s.$3,
                      building: s.$1,
                      label: s.$2,
                      color: s.$6,
                      t: _t + i * 1.3,
                      onTap: s.$7,
                    ),
                  ),
                // Arkadaşlar kasabanın üstünde gezinir.
                for (final (i, f) in SeaFriend.guests.indexed)
                  _swimmer(f, i, w, h),
                // Ahto kasabanın üstünde süzülür.
                Positioned(
                  left: w * .37,
                  top: h * .1,
                  child: IgnorePointer(
                    child: DressedAhto(
                      size: h * .33,
                      mood: AhtoMood.swim,
                      heroTag: 'ahto',
                    ),
                  ),
                ),
                Positioned(left: 24, top: 18, child: const _TitleMark()),
                Positioned(
                  right: 24,
                  top: 18,
                  child: Row(
                    children: [
                      _RoundButton(
                        key: const Key('big_race_button'),
                        icon: Icons.flag_rounded,
                        label: 'Büyük Yarış',
                        onTap: () => BigRaceCard.open(context),
                      ),
                      const SizedBox(width: 14),
                      const CoinCounter(),
                      const SizedBox(width: 14),
                      _RoundButton(
                        key: const Key('settings_button'),
                        icon: Icons.settings_rounded,
                        label: 'Ayarlar',
                        onTap: () => showSettingsDialog(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BuildingButton extends StatefulWidget {
  const _BuildingButton({
    super.key,
    required this.building,
    required this.label,
    required this.color,
    required this.t,
    required this.onTap,
  });

  final TownBuilding building;
  final String label;
  final Color color;
  final double t;
  final VoidCallback onTap;

  @override
  State<_BuildingButton> createState() => _BuildingButtonState();
}

class _BuildingButtonState extends State<_BuildingButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? .93 : 1,
          duration: const Duration(milliseconds: 120),
          child: Column(
            children: [
              Expanded(
                child: CustomPaint(
                  size: Size.infinite,
                  painter: TownBuildingPainter(widget.building, widget.t),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white, width: 4),
                  boxShadow: const [
                    BoxShadow(color: Color(0x44002840), blurRadius: 10),
                  ],
                ),
                child: Text(
                  widget.label,
                  maxLines: 1,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .94),
            shape: BoxShape.circle,
            border: Border.all(color: OceanColors.aqua, width: 4),
            boxShadow: const [
              BoxShadow(color: Color(0x33003B55), blurRadius: 12),
            ],
          ),
          child: Icon(icon, color: OceanColors.ocean, size: 34),
        ),
      ),
    );
  }
}

class _TitleMark extends StatelessWidget {
  const _TitleMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .9),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x33003B55), blurRadius: 16)],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AHTO',
            style: TextStyle(
              color: OceanColors.coral,
              fontSize: 40,
              height: .9,
              fontWeight: FontWeight.w900,
              letterSpacing: 3,
            ),
          ),
          SizedBox(height: 3),
          Text(
            'OKYANUS KASABASI',
            style: TextStyle(
              color: OceanColors.ocean,
              fontSize: 13,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
