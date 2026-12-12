import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/ocean_theme.dart';
import '../../../models/ocean_region.dart';
import '../../../services/game_services.dart';
import '../../../widgets/completion_card.dart';
import '../../../widgets/game_chrome.dart';
import '../../../widgets/ocean_backdrop.dart';
import 'bubble_battle_game.dart';

class BubbleBattlePage extends StatefulWidget {
  const BubbleBattlePage({super.key, required this.region});

  final OceanRegion region;

  @override
  State<BubbleBattlePage> createState() => _BubbleBattlePageState();
}

class _BubbleBattlePageState extends State<BubbleBattlePage> {
  BubbleBattleGame? _maybeGame;
  bool _completed = false;

  BubbleBattleGame get _game => _maybeGame!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeGame ??= BubbleBattleGame(
      onCompleted: _finish,
      bundle: DefaultAssetBundle.of(context),
    );
  }

  Future<void> _finish() async {
    if (_completed || !mounted) return;
    await GameServicesScope.of(context).completeRegion(widget.region);
    if (mounted) setState(() => _completed = true);
  }

  @override
  void dispose() {
    _game.status.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: OceanBackdrop(depth: 2.4)),
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (details) => _game.movePlayer(details.delta),
              onTapDown: (details) => _game.fireAt(details.localPosition),
              child: GameWidget(game: _game),
            ),
          ),
          ValueListenableBuilder<BubbleBattleStatus>(
            valueListenable: _game.status,
            builder: (context, state, _) => Column(
              children: [
                GameTopBar(
                  title: widget.region.title,
                  subtitle: state.wave == 3
                      ? 'Büyük yengeçle dostça final karşılaşması!'
                      : 'Ahto’yu sürükle, istediğin yere dokunup baloncuk fırlat',
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .94),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Text(
                      'Dalga ${state.wave}/3  •  ${state.friendsLeft}',
                      style: const TextStyle(
                        color: OceanColors.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: HintPill(
                    text: 'Sıradaki: ${state.powerName} baloncuk',
                    icon: state.power == BubblePower.bomb
                        ? Icons.brightness_7_rounded
                        : Icons.bubble_chart_rounded,
                  ),
                ),
              ],
            ),
          ),
          if (_completed)
            Positioned.fill(
              child: CompletionCard(
                message: 'Harika yaptın!',
                detail:
                    'Bütün deniz arkadaşları baloncuklarla neşeyle uzaklaştı.',
                onContinue: () => Navigator.pop(context),
              ),
            ),
        ],
      ),
    );
  }
}
