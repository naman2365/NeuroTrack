import 'package:material_ui/material_ui.dart';
import '../../theme/platform_tokens.dart';
import '../adaptive/adaptive_button.dart';
import '../adaptive/adaptive_card.dart';

Future<void> showCustomizationSheet(BuildContext context) {
  final tokens = PlatformTokens.of(context);
  if (tokens.isDesktop) {
    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460, maxHeight: 650),
          child: const _CustomizationContent(isDialog: true),
        ),
      ),
    );
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _CustomizationContent(isDialog: false),
  );
}

class _AccentPreset {
  final String name;
  final int argb;
  const _AccentPreset(this.name, this.argb);
}

class _CustomizationContent extends StatelessWidget {
  final bool isDialog;

  const _CustomizationContent({required this.isDialog});

  static const List<_AccentPreset> _swatches = [
    _AccentPreset('Forest', 0xFF2D6A35),
    _AccentPreset('Rose', 0xFFD44D7A),
    _AccentPreset('Cobalt', 0xFF2563EB),
    _AccentPreset('Violet', 0xFF6D4AFF),
    _AccentPreset('Teal', 0xFF0D9488),
    _AccentPreset('Amber', 0xFFD97706),
    _AccentPreset('Crimson', 0xFFDC2626),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppearanceSettings>(
      valueListenable: PlatformTokens.appearanceNotifier,
      builder: (context, prefs, _) {
        final tokens = PlatformTokens.of(context);
        final scheme = Theme.of(context).colorScheme;

        final body = ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 26),
          children: [
            if (!isDialog)
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: tokens.textSecondary.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Appearance',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.4,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  AdaptiveIconButton(
                    icon: Icons.close_rounded,
                    size: 36,
                    framed: false,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 1. Photos-View Style 3-Column Theme Mode Selector (00:10)
            _SectionCaption('Theme', tokens),
            const SizedBox(height: 8),
            _PhotosSegmentedPicker<ThemeMode>(
              value: prefs.themeMode,
              options: const [
                (ThemeMode.system, 'System', Icons.brightness_auto_outlined),
                (ThemeMode.light, 'Light', Icons.light_mode_outlined),
                (ThemeMode.dark, 'Dark', Icons.dark_mode_outlined),
              ],
              onChanged: (m) => PlatformTokens.updateAppearance(
                prefs.copyWith(themeMode: m),
              ),
            ),
            const SizedBox(height: 18),

            // 2. Segmented M3 Expressive Card Group (24dp outer / 4dp inner / 2dp gap)
            _SectionCaption('Color & Surface', tokens),
            const SizedBox(height: 8),
            ExpressiveGroupedList(
              children: [
                AdaptiveCard(
                  groupPosition: ExpressiveGroupPosition.top,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.wallpaper_rounded,
                          size: 18,
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Sync device palette',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: tokens.textPrimary,
                              ),
                            ),
                            Text(
                              PlatformTokens.hasDeviceDynamicColors
                                  ? 'Matches your wallpaper & system colors'
                                  : 'Uses native OS accent color',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: prefs.syncDeviceAccent,
                        onChanged: (val) => PlatformTokens.updateAppearance(
                          prefs.copyWith(syncDeviceAccent: val),
                        ),
                      ),
                    ],
                  ),
                ),
                AdaptiveCard(
                  groupPosition: tokens.isAndroid
                      ? ExpressiveGroupPosition.middle
                      : ExpressiveGroupPosition.bottom,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Custom accent color',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: _swatches.map((swatch) {
                          final active = !prefs.syncDeviceAccent &&
                              prefs.customAccentArgb == swatch.argb;
                          final color = Color(swatch.argb);
                          return Tooltip(
                            message: swatch.name,
                            child: GestureDetector(
                              onTap: () => PlatformTokens.updateAppearance(
                                prefs.copyWith(
                                  syncDeviceAccent: false,
                                  customAccentArgb: swatch.argb,
                                ),
                              ),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: active
                                        ? tokens.textPrimary
                                        : Colors.transparent,
                                    width: 2.5,
                                  ),
                                ),
                                child: active
                                    ? const Icon(
                                        Icons.check_rounded,
                                        size: 18,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                if (tokens.isAndroid)
                  AdaptiveCard(
                    groupPosition: ExpressiveGroupPosition.bottom,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: scheme.tertiaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.blur_on_rounded,
                            size: 18,
                            color: scheme.onTertiaryContainer,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Frosted floating pill',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              Text(
                                'Soft blur as cards pass underneath',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: prefs.frostedPillBlur,
                          onChanged: (val) => PlatformTokens.updateAppearance(
                            prefs.copyWith(frostedPillBlur: val),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),

            // 3. Text Size Selector
            _SectionCaption('Text size', tokens),
            const SizedBox(height: 8),
            _PhotosSegmentedPicker<double>(
              value: (prefs.fontScale - 0.92).abs() < 0.03
                  ? 0.92
                  : ((prefs.fontScale - 1.08).abs() < 0.03 ? 1.08 : 1.0),
              options: const [
                (0.92, 'Compact', Icons.text_decrease_rounded),
                (1.0, 'Default', Icons.text_fields_rounded),
                (1.08, 'Large', Icons.text_increase_rounded),
              ],
              onChanged: (scale) => PlatformTokens.updateAppearance(
                prefs.copyWith(fontScale: scale),
              ),
            ),

            // 4. Palette Harmony (Android)
            if (tokens.isAndroid) ...[
              const SizedBox(height: 18),
              _SectionCaption('Color harmony', tokens),
              const SizedBox(height: 8),
              _PhotosSegmentedPicker<PaletteHarmony>(
                value: prefs.paletteHarmony,
                options: const [
                  (
                    PaletteHarmony.nativeMatch,
                    'Native',
                    Icons.auto_awesome_outlined
                  ),
                  (PaletteHarmony.vibrant, 'Vibrant', Icons.bolt_outlined),
                  (
                    PaletteHarmony.expressive,
                    'Expressive',
                    Icons.palette_outlined
                  ),
                ],
                onChanged: (h) => PlatformTokens.updateAppearance(
                  prefs.copyWith(paletteHarmony: h),
                ),
              ),
            ],
          ],
        );

        if (isDialog) return body;

        return Container(
          decoration: BoxDecoration(
            color: tokens.canvas,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: body,
        );
      },
    );
  }
}

class _SectionCaption extends StatelessWidget {
  final String text;
  final PlatformTokens tokens;
  const _SectionCaption(this.text, this.tokens);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: tokens.textSecondary,
        ),
      ),
    );
  }
}

/// Exact clone of Google Photos' 3-column Layout selector (00:10)
class _PhotosSegmentedPicker<T> extends StatelessWidget {
  final T value;
  final List<(T, String, IconData)> options;
  final ValueChanged<T> onChanged;

  const _PhotosSegmentedPicker({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = PlatformTokens.of(context);

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: tokens.isDark
            ? scheme.surfaceContainerLow
            : scheme.surfaceContainerHigh.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: options.map((opt) {
          final selected = opt.$1 == value;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(opt.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                decoration: BoxDecoration(
                  color: selected ? tokens.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      opt.$3,
                      size: 22,
                      color: selected ? scheme.primary : tokens.textSecondary,
                    ),
                    const SizedBox(height: 10),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? scheme.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        opt.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w500,
                          color: selected
                              ? scheme.onPrimary
                              : tokens.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}