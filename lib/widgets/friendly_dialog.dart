import 'package:material_ui/material_ui.dart';

import '../app/ocean_theme.dart';
import '../services/audio_service.dart';
import 'ahto_character.dart';
import 'dressed_ahto.dart';

class FriendlyAction {
  const FriendlyAction(
    this.label,
    this.icon,
    this.color, {
    this.primary = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool primary;
}

/// Ahto'nun konuştuğu, büyük düğmeli, çocuk dostu pencere.
/// Basılan düğmenin sırasını döndürür (kapatılırsa null).
Future<int?> showFriendlyDialog(
  BuildContext context, {
  required String title,
  required String message,
  Widget? picture,
  AhtoMood mood = AhtoMood.happy,
  List<FriendlyAction> actions = const [
    FriendlyAction(
      'Tamam',
      Icons.check_rounded,
      OceanColors.aqua,
      primary: true,
    ),
  ],
  Sfx? sound,
}) {
  // Okuma bilmeyen çocuk için pencere metni sesli okunur.
  final audio = AudioService.instance;
  audio.play(
    sound ??
        switch (mood) {
          AhtoMood.celebrate => Sfx.celebrate,
          AhtoMood.idle => Sfx.hmm,
          _ => Sfx.pop,
        },
  );
  audio.say('$title. $message');
  return showDialog<int>(
    context: context,
    barrierColor: const Color(0x99032C49),
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 600,
        padding: const EdgeInsets.fromLTRB(22, 18, 26, 22),
        decoration: BoxDecoration(
          color: OceanColors.cream,
          borderRadius: BorderRadius.circular(36),
          border: Border.all(color: Colors.white, width: 5),
        ),
        child: Row(
          children: [
            DressedAhto(size: 150, mood: mood),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (picture != null) ...[picture, const SizedBox(height: 6)],
                  Align(
                    alignment: Alignment.centerRight,
                    child: ListenButton(text: '$title. $message', size: 46),
                  ),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: OceanColors.coral,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: OceanColors.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      for (final (i, a) in actions.indexed)
                        _BigButton(
                          action: a,
                          onTap: () => Navigator.pop(context, i),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _BigButton extends StatelessWidget {
  const _BigButton({required this.action, required this.onTap});

  final FriendlyAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: action.primary ? action.color : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: action.color, width: 4)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                action.icon,
                color: action.primary ? Colors.white : action.color,
                size: 28,
              ),
              const SizedBox(width: 8),
              Text(
                action.label,
                style: TextStyle(
                  color: action.primary ? Colors.white : action.color,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
