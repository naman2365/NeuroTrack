import 'package:material_ui/material_ui.dart';
import '../../theme/platform_tokens.dart';

enum AdaptiveButtonVariant { primary, secondary, ghost, danger }

class AdaptiveButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final AdaptiveButtonVariant variant;
  final bool compact;
  final bool expand;
  final Color? color;

  const AdaptiveButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.variant = AdaptiveButtonVariant.secondary,
    this.compact = false,
    this.expand = false,
    this.color,
  });

  @override
  State<AdaptiveButton> createState() => _AdaptiveButtonState();
}

class _AdaptiveButtonState extends State<AdaptiveButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final tokens = PlatformTokens.of(context);
    final enabled = widget.onPressed != null;
    final tint = widget.color ?? tokens.accent;

    final double radius = tokens.isM3Expressive
        ? (_pressed ? 12.0 : 999.0)
        : (tokens.isOneUi ? 999.0 : tokens.controlRadius);

    Color bg;
    Color fg;
    Border? border;

    final onTint =
        tint.computeLuminance() > 0.5 ? const Color(0xFF061314) : Colors.white;
    final scheme = Theme.of(context).colorScheme;

    switch (widget.variant) {
      case AdaptiveButtonVariant.primary:
        bg = enabled ? tint : tokens.surfaceElevated;
        fg = onTint;
        break;
      case AdaptiveButtonVariant.secondary:
        bg = widget.color != null
            ? widget.color!.withValues(alpha: 0.14)
            : (tokens.isM3Expressive
                ? scheme.secondaryContainer
                : tokens.surfaceElevated);
        fg = widget.color ??
            (tokens.isM3Expressive
                ? scheme.onSecondaryContainer
                : tokens.textPrimary);
        border = (tokens.isOneUi || tokens.isM3Expressive) && widget.color == null
            ? null
            : Border.all(
                color: widget.color?.withValues(alpha: 0.35) ??
                    tokens.borderColor,
                width: 0.9,
              );
        break;
      case AdaptiveButtonVariant.ghost:
        bg = Colors.transparent;
        fg = widget.color ?? tokens.textSecondary;
        break;
      case AdaptiveButtonVariant.danger:
        const dangerRed = Color(0xFFEF4444);
        bg = dangerRed.withValues(alpha: tokens.isDark ? 0.16 : 0.12);
        fg = tokens.isDark
            ? const Color(0xFFFCA5A5)
            : const Color(0xFFB91C1C);
        border = Border.all(
          color: dangerRed.withValues(alpha: 0.38),
          width: 0.9,
        );
        break;
    }

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _pressed ? (tokens.isOneUi ? 0.95 : 0.97) : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          width: widget.expand ? double.infinity : null,
          duration: tokens.motionDuration,
          curve: tokens.motionCurve,
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 14 : 20,
            vertical: widget.compact ? 9 : 13,
          ),
          decoration: BoxDecoration(
            color: enabled ? bg : bg.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(radius),
            border: border,
          ),
          child: Row(
            mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: widget.compact ? 16 : 18, color: fg),
                const SizedBox(width: 7),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: widget.compact ? 12.5 : 14,
                  fontWeight: tokens.isM3Expressive
                      ? FontWeight.w700
                      : FontWeight.w600,
                  color: enabled ? fg : fg.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdaptiveIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final bool framed;
  final Color? color;

  const AdaptiveIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.size = 36,
    this.framed = true,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = PlatformTokens.of(context);
    final btn = InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(tokens.isAndroid ? 999 : 8),
      child: Container(
        width: size,
        height: size,
        decoration: framed
            ? BoxDecoration(
                color: tokens.surfaceElevated,
                borderRadius: BorderRadius.circular(tokens.isAndroid ? 999 : 8),
                border: tokens.isOneUi
                    ? null
                    : Border.all(color: tokens.borderColor, width: 0.8),
              )
            : null,
        child: Icon(
          icon,
          size: size * 0.54,
          color: color ?? tokens.textPrimary,
        ),
      ),
    );
    return tooltip != null ? Tooltip(message: tooltip!, child: btn) : btn;
  }
}