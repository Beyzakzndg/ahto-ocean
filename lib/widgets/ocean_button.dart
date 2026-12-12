import 'package:material_ui/material_ui.dart';

import '../app/ocean_theme.dart';

class OceanButton extends StatefulWidget {
  const OceanButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.color = OceanColors.coral,
    this.compact = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color color;
  final bool compact;

  @override
  State<OceanButton> createState() => _OceanButtonState();
}

class _OceanButtonState extends State<OceanButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: AnimatedScale(
        scale: _pressed ? .95 : 1,
        duration: const Duration(milliseconds: 110),
        child: GestureDetector(
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) {
            setState(() => _pressed = false);
            widget.onPressed();
          },
          child: Container(
            constraints: BoxConstraints(
              minHeight: widget.compact ? 54 : 66,
              minWidth: widget.compact ? 150 : 240,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 18 : 26,
              vertical: widget.compact ? 10 : 14,
            ),
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: Colors.white.withValues(alpha: .75),
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: OceanColors.deep.withValues(alpha: .35),
                  offset: const Offset(0, 7),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  widget.icon,
                  color: Colors.white,
                  size: widget.compact ? 25 : 31,
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: widget.compact ? 18 : 22,
                      fontWeight: FontWeight.w900,
                      shadows: const [
                        Shadow(color: Color(0x33000000), offset: Offset(0, 2)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
