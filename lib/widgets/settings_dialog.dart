import 'package:material_ui/material_ui.dart';

import '../app/ocean_theme.dart';
import '../services/progress_service.dart';

/// Ses ayarları penceresi.
Future<void> showSettingsDialog(BuildContext context) async {
  final progress = ProgressScope.of(context);
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: OceanColors.cream,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      title: const Text('Ayarlar', textAlign: TextAlign.center),
      content: SizedBox(
        width: 390,
        child: AnimatedBuilder(
          animation: progress,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SoundSwitch(
                label: 'Arka plan müziği',
                icon: Icons.music_note_rounded,
                value: progress.musicEnabled,
                onChanged: progress.setMusicEnabled,
              ),
              const SizedBox(height: 12),
              _SoundSwitch(
                label: 'Oyun sesleri',
                icon: Icons.graphic_eq_rounded,
                value: progress.effectsEnabled,
                onChanged: progress.setEffectsEnabled,
              ),
              const SizedBox(height: 12),
              _SoundSwitch(
                label: 'Sesli yönlendirme',
                icon: Icons.record_voice_over_rounded,
                value: progress.voiceEnabled,
                onChanged: progress.setVoiceEnabled,
              ),
              const SizedBox(height: 14),
              const Text(
                'Altınlar yalnızca oyun oynayarak kazanılır. Uygulamada reklam ve gerçek parayla satın alma yoktur.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: OceanColors.ocean,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton.icon(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.check_rounded),
          label: const Text('Tamam'),
        ),
      ],
    ),
  );
}

class _SoundSwitch extends StatelessWidget {
  const _SoundSwitch({
    required this.label,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        secondary: Icon(icon, color: OceanColors.coral, size: 32),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
      ),
    );
  }
}
