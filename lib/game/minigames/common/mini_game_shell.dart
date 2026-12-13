import 'package:material_ui/material_ui.dart';

import '../../../models/ocean_region.dart';
import '../../../services/audio_service.dart';
import '../../../services/game_services.dart';
import '../../../widgets/completion_card.dart';
import '../../../widgets/game_chrome.dart';
import '../../../widgets/ocean_backdrop.dart';

/// Yeni mini oyunların ortak iskeleti: üst çubuk, yazısız ilerleme yıldızları,
/// bitişte ödül (altın + kilit sistemi) ve tebrik kartı.
///
/// Oyun yalnızca [done] değerini `true` yapar; ödül bir kez verilir.
class MiniGameShell extends StatefulWidget {
  const MiniGameShell({
    super.key,
    required this.region,
    required this.done,
    required this.child,
    this.progress,
    this.depth = 3,
    this.doneMessage = 'Harika!',
    this.doneDetail = 'Çok güzel oynadın!',
    this.background,
  });

  final OceanRegion region;
  final bool done;
  final Widget child;

  /// 0–1 arası; beş yıldızla gösterilir (okuma gerektirmez).
  final double? progress;
  final double depth;
  final String doneMessage;
  final String doneDetail;

  /// Okyanus yerine özel bir arka plan (ör. mutfak duvarı).
  final Widget? background;

  @override
  State<MiniGameShell> createState() => _MiniGameShellState();
}

class _MiniGameShellState extends State<MiniGameShell> {
  bool _rewarded = false;

  @override
  void didUpdateWidget(covariant MiniGameShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.done && !_rewarded) {
      _rewarded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        AudioService.instance.play(Sfx.cheer);
        GameServicesScope.of(context).completeRegion(widget.region);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = Column(
      children: [
        GameTopBar(
          title: widget.region.title,
          subtitle: widget.region.subtitle,
          trailing: widget.progress == null
              ? null
              : StarProgress(value: widget.progress!),
        ),
        Expanded(child: widget.child),
      ],
    );
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: widget.background == null
                ? OceanBackdrop(depth: widget.depth, child: body)
                : Stack(
                    children: [
                      Positioned.fill(child: widget.background!),
                      Positioned.fill(child: body),
                    ],
                  ),
          ),
          if (widget.done)
            Positioned.fill(
              child: CompletionCard(
                message: widget.doneMessage,
                detail: widget.doneDetail,
                onContinue: () => Navigator.pop(context),
              ),
            ),
        ],
      ),
    );
  }
}

/// Beş yıldızlık ilerleme göstergesi.
class StarProgress extends StatelessWidget {
  const StarProgress({super.key, required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final filled = (value.clamp(0, 1) * 5).round();
    return Container(
      key: const Key('star_progress'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 5; i++)
            AnimatedScale(
              scale: i < filled ? 1.12 : .9,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutBack,
              child: Icon(
                Icons.star_rounded,
                size: 30,
                color: i < filled
                    ? const Color(0xFFFFC93C)
                    : const Color(0xFFCFDCE4),
              ),
            ),
        ],
      ),
    );
  }
}
