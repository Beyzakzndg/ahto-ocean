import 'package:material_ui/material_ui.dart';

import '../app/ocean_theme.dart';
import 'ocean_button.dart';

class CompletionCard extends StatelessWidget {
  const CompletionCard({
    super.key,
    required this.message,
    required this.onContinue,
    this.detail = 'Yeni okyanus bölgesi keşfedildi!',
  });

  final String message;
  final String detail;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: OceanColors.deep.withValues(alpha: .58),
      child: Center(
        child: Container(
          width: 480,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: OceanColors.cream,
            borderRadius: BorderRadius.circular(38),
            border: Border.all(color: Colors.white, width: 5),
            boxShadow: const [
              BoxShadow(color: Color(0x5500192A), blurRadius: 30),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                color: OceanColors.yellow,
                size: 65,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: OceanColors.coral,
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                detail,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: OceanColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 24),
              OceanButton(
                label: 'Haritaya Dön',
                icon: Icons.map_rounded,
                compact: true,
                onPressed: onContinue,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
