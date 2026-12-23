import 'dart:ui' show ImageFilter;
import 'package:material_ui/material_ui.dart';
import '../../theme/platform_tokens.dart';

/// Controls M3 Expressive segmented list corners (24dp outer, 4dp inner, 2dp gap)
enum ExpressiveGroupPosition { single, top, middle, bottom }

class AdaptiveCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool elevated;
  final ExpressiveGroupPosition groupPosition;
  final VoidCallback? onTap;

  const AdaptiveCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.color,
    this.backgroundColor,
    this.borderColor,
    this.elevated = false,
    this.groupPosition = ExpressiveGroupPosition.single,
    this.onTap,
  });

  BorderRadius _resolveRadius(PlatformTokens tokens) {
    final outer = Radius.circular(tokens.cardRadius);
    if (!tokens.isM3Expressive ||
        groupPosition == ExpressiveGroupPosition.single) {
      return BorderRadius.all(outer);
    }
    const inner = Radius.circular(4.0);
    return switch (groupPosition) {
      ExpressiveGroupPosition.top =>
        BorderRadius.vertical(top: outer, bottom: inner),
      ExpressiveGroupPosition.middle => const BorderRadius.all(inner),
      ExpressiveGroupPosition.bottom =>
        BorderRadius.vertical(top: inner, bottom: outer),
      ExpressiveGroupPosition.single => BorderRadius.all(outer),
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = PlatformTokens.of(context);
    final fill = backgroundColor ??
        color ??
        (elevated ? tokens.surfaceElevated : tokens.surface);
    final radius = _resolveRadius(tokens);

    Widget card;
    if (tokens.isOneUi) {
      card = Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: tokens.isDark
                  ? Colors.black.withValues(alpha: 0.35)
                  : tokens.accent.withValues(alpha: 0.06),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Material(
              color: fill,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: BorderSide(
                  color: borderColor ?? tokens.glassBorder,
                  width: 1.0,
                ),
              ),
              child: onTap != null
                  ? InkWell(
                      onTap: onTap,
                      borderRadius: radius,
                      child: Padding(padding: padding, child: child),
                    )
                  : Padding(padding: padding, child: child),
            ),
          ),
        ),
      );
    } else if (tokens.isMacOS) {
      card = Container(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: radius,
          border: Border.all(
            color: borderColor ??
                (tokens.isDark ? tokens.glassBorder : tokens.borderColor),
            width: 0.85,
          ),
          boxShadow: [
            BoxShadow(
              color:
                  Colors.black.withValues(alpha: tokens.isDark ? 0.24 : 0.06),
              blurRadius: tokens.isDark ? 18 : 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: onTap != null
            ? Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: radius,
                  child: Padding(padding: padding, child: child),
                ),
              )
            : Padding(padding: padding, child: child),
      );
    } else if (tokens.isM3Expressive) {
      // Exact native Google Photos/Settings card: crisp tonal contrast, no outline clutter
      card = Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: borderColor != null
              ? BorderSide(color: borderColor!, width: 1.0)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: Padding(padding: padding, child: child),
              )
            : Padding(padding: padding, child: child),
      );
    } else {
      // Windows 11 Fluent 2 & Linux
      card = Container(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: radius,
          border: Border.all(
            color: borderColor ?? tokens.borderColor,
            width: tokens.isWindows ? 0.9 : 0.7,
          ),
          boxShadow: (!tokens.isDark && tokens.isWindows)
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.028),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: onTap != null
            ? Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: radius,
                  child: Padding(padding: padding, child: child),
                ),
              )
            : Padding(padding: padding, child: child),
      );
    }

    if (margin != null) {
      return Padding(padding: margin!, child: card);
    }
    return card;
  }
}

/// Renders a native M3 Expressive grouped stack (24dp outer, 4dp inner, 2dp gap)
class ExpressiveGroupedList extends StatelessWidget {
  final List<Widget> children;

  const ExpressiveGroupedList({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < children.length; i++) ...[
          children[i],
          if (i < children.length - 1) const SizedBox(height: 2),
        ],
      ],
    );
  }
}