import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';

bool get isDesktopOS =>
    !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

enum AndroidDesignSkin {
  material3Expressive,
  oneUi9,
}

enum PaletteHarmony {
  nativeMatch, // Exact Android OS dynamic ColorScheme (Photos / Contacts match)
  vibrant,     // Punchier dynamic accents
  expressive,  // Contrasting secondary/tertiary hues
}

class AppearanceSettings {
  final ThemeMode themeMode;
  final bool syncDeviceAccent;
  final int customAccentArgb;
  final PaletteHarmony paletteHarmony;
  final double fontScale;
  final bool frostedPillBlur;

  const AppearanceSettings({
    this.themeMode = ThemeMode.system,
    this.syncDeviceAccent = true,
    this.customAccentArgb = 0xFFD44D7A,
    this.paletteHarmony = PaletteHarmony.nativeMatch,
    this.fontScale = 1.0,
    this.frostedPillBlur = true,
  });

  Color get customAccentColor => Color(customAccentArgb);

  AppearanceSettings copyWith({
    ThemeMode? themeMode,
    bool? syncDeviceAccent,
    int? customAccentArgb,
    PaletteHarmony? paletteHarmony,
    double? fontScale,
    bool? frostedPillBlur,
  }) {
    return AppearanceSettings(
      themeMode: themeMode ?? this.themeMode,
      syncDeviceAccent: syncDeviceAccent ?? this.syncDeviceAccent,
      customAccentArgb: customAccentArgb ?? this.customAccentArgb,
      paletteHarmony: paletteHarmony ?? this.paletteHarmony,
      fontScale: fontScale ?? this.fontScale,
      frostedPillBlur: frostedPillBlur ?? this.frostedPillBlur,
    );
  }
}

class PlatformTokens {
  static final ValueNotifier<AndroidDesignSkin> androidSkinNotifier =
      ValueNotifier<AndroidDesignSkin>(AndroidDesignSkin.material3Expressive);

  static final ValueNotifier<AppearanceSettings> appearanceNotifier =
      ValueNotifier<AppearanceSettings>(const AppearanceSettings());

  static const Curve expressiveSpringCurve = Cubic(0.34, 1.42, 0.64, 1.0);

  static Map<String, Color> _dynRoles = const {};

  static Color? _role(String key) => _dynRoles[key];

  static bool get hasDeviceDynamicColors => _dynRoles.isNotEmpty;

  static Color? get deviceSeedColor =>
      _role('primaryLight') ??
      _role('accentSeed') ??
      _role('accentStrong') ??
      _role('accentButton');

  static void setDynamicColors(Map<String, int>? raw) {
    if (raw == null || raw.isEmpty) return;
    _dynRoles = {
      for (final e in raw.entries) e.key: Color(e.value & 0xFFFFFFFF),
    };
  }

  static void loadSavedAppearance() {
    if (!Hive.isBoxOpen('settings_box')) return;
    final box = Hive.box('settings_box');

    final modeStr = box.get('ui_theme_mode', defaultValue: 'system') as String;
    final themeMode = switch (modeStr) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    final syncAccent =
        box.get('ui_sync_device_accent', defaultValue: true) == true;
    final customColor =
        (box.get('ui_custom_accent_argb', defaultValue: 0xFFD44D7A) as num)
            .toInt();

    final harmonyStr =
        box.get('ui_palette_harmony', defaultValue: 'nativeMatch') as String;
    final harmony = switch (harmonyStr) {
      'vibrant' => PaletteHarmony.vibrant,
      'expressive' => PaletteHarmony.expressive,
      _ => PaletteHarmony.nativeMatch,
    };

    final fontScale =
        ((box.get('ui_font_scale', defaultValue: 1.0) as num).toDouble())
            .clamp(0.88, 1.15);
    final blur = box.get('ui_frosted_pill_blur', defaultValue: true) == true;

    appearanceNotifier.value = AppearanceSettings(
      themeMode: themeMode,
      syncDeviceAccent: syncAccent,
      customAccentArgb: customColor,
      paletteHarmony: harmony,
      fontScale: fontScale,
      frostedPillBlur: blur,
    );
  }

  static Future<void> updateAppearance(AppearanceSettings next) async {
    appearanceNotifier.value = next;
    if (!Hive.isBoxOpen('settings_box')) return;
    final box = Hive.box('settings_box');
    await box.put('ui_theme_mode', next.themeMode.name);
    await box.put('ui_sync_device_accent', next.syncDeviceAccent);
    await box.put('ui_custom_accent_argb', next.customAccentArgb);
    await box.put('ui_palette_harmony', next.paletteHarmony.name);
    await box.put('ui_font_scale', next.fontScale);
    await box.put('ui_frosted_pill_blur', next.frostedPillBlur);
  }

  static DynamicSchemeVariant _schemeVariantFor(PaletteHarmony h) {
    return switch (h) {
      PaletteHarmony.nativeMatch => DynamicSchemeVariant.tonalSpot,
      PaletteHarmony.vibrant => DynamicSchemeVariant.vibrant,
      PaletteHarmony.expressive => DynamicSchemeVariant.expressive,
    };
  }

  static Color _resolvedSeed(Color fallback) {
    final prefs = appearanceNotifier.value;
    if (prefs.syncDeviceAccent && deviceSeedColor != null) {
      return deviceSeedColor!;
    }
    if (!prefs.syncDeviceAccent) {
      return prefs.customAccentColor;
    }
    return fallback;
  }

  /// Builds the exact Material 3 ColorScheme directly from Android 14+ semantic tokens
  /// when Device Accent Sync + Native Harmony are active, with tonalSpot fallback.
  static ColorScheme _buildM3ColorScheme(Brightness brightness) {
    final prefs = appearanceNotifier.value;
    final seed = _resolvedSeed(const Color(0xFF2D6A35));
    final base = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      dynamicSchemeVariant: _schemeVariantFor(prefs.paletteHarmony),
    );

    final useExactOsRoles = prefs.syncDeviceAccent &&
        prefs.paletteHarmony == PaletteHarmony.nativeMatch &&
        _role(brightness == Brightness.light ? 'primaryLight' : 'primaryDark') !=
            null;

    if (!useExactOsRoles) return base;

    final s = brightness == Brightness.light ? 'Light' : 'Dark';
    return base.copyWith(
      primary: _role('primary$s') ?? base.primary,
      onPrimary: _role('onPrimary$s') ?? base.onPrimary,
      primaryContainer: _role('primaryContainer$s') ?? base.primaryContainer,
      onPrimaryContainer:
          _role('onPrimaryContainer$s') ?? base.onPrimaryContainer,
      secondaryContainer:
          _role('secondaryContainer$s') ?? base.secondaryContainer,
      onSecondaryContainer:
          _role('onSecondaryContainer$s') ?? base.onSecondaryContainer,
      tertiary: _role('tertiary$s') ?? base.tertiary,
      tertiaryContainer: _role('tertiaryContainer$s') ?? base.tertiaryContainer,
      onTertiaryContainer:
          _role('onTertiaryContainer$s') ?? base.onTertiaryContainer,
      surface: _role('surface$s') ?? base.surface,
      surfaceContainerLowest:
          _role('surfaceContainerLowest$s') ?? base.surfaceContainerLowest,
      surfaceContainerLow:
          _role('surfaceContainerLow$s') ?? base.surfaceContainerLow,
      surfaceContainer: _role('surfaceContainer$s') ?? base.surfaceContainer,
      surfaceContainerHigh:
          _role('surfaceContainerHigh$s') ?? base.surfaceContainerHigh,
      onSurface: _role('onSurface$s') ?? base.onSurface,
      onSurfaceVariant: _role('onSurfaceVariant$s') ?? base.onSurfaceVariant,
      outlineVariant: _role('outlineVariant$s') ?? base.outlineVariant,
    );
  }

  final AndroidDesignSkin androidSkin;
  final Brightness brightness;
  final bool isAndroid;
  final bool isOneUi;
  final bool isM3Expressive;
  final bool isWindows;
  final bool isMacOS;

  final Color canvas;
  final Color sidebarBg;
  final Color contentPaneBg;
  final Color surface;
  final Color surfaceElevated;
  final Color glassFill;
  final Color glassBorder;
  final Color accent;
  final Color accentButton;
  final Color accentSecondary;
  final Color accentContainer;
  final Color meshOrb1;
  final Color meshOrb2;
  final Color meshOrb3;
  final Color textPrimary;
  final Color textSecondary;
  final Color borderColor;

  final String? fontFamily;
  final String? displayFontFamily;
  final List<String> fontFallback;

  final double cardRadius;
  final double controlRadius;
  final double chipRadius;
  final ScrollPhysics scrollPhysics;
  final Curve motionCurve;
  final Duration motionDuration;

  bool get isDark => brightness == Brightness.dark;
  bool get isDesktop => !isAndroid;
  Color get surfaceBg => surface;
  Color get scaffoldBg => canvas;

  const PlatformTokens({
    required this.androidSkin,
    required this.brightness,
    required this.isAndroid,
    required this.isOneUi,
    required this.isM3Expressive,
    required this.isWindows,
    required this.isMacOS,
    required this.canvas,
    required this.sidebarBg,
    required this.contentPaneBg,
    required this.surface,
    required this.surfaceElevated,
    required this.glassFill,
    required this.glassBorder,
    required this.accent,
    required this.accentButton,
    required this.accentSecondary,
    required this.accentContainer,
    required this.meshOrb1,
    required this.meshOrb2,
    required this.meshOrb3,
    required this.textPrimary,
    required this.textSecondary,
    required this.borderColor,
    required this.fontFamily,
    required this.displayFontFamily,
    required this.fontFallback,
    required this.cardRadius,
    required this.controlRadius,
    required this.chipRadius,
    required this.scrollPhysics,
    required this.motionCurve,
    required this.motionDuration,
  });

  static PlatformTokens current({Brightness brightness = Brightness.dark}) {
    final isAnd = !kIsWeb && Platform.isAndroid;
    final isWin = !kIsWeb && Platform.isWindows;
    final isMac = !kIsWeb && Platform.isMacOS;
    final skin = androidSkinNotifier.value;
    final prefs = appearanceNotifier.value;

    // -------------------------------------------------------------------------
    // 1. SAMSUNG ONE UI (Light & Dark)
    // -------------------------------------------------------------------------
    if (isAnd && skin == AndroidDesignSkin.oneUi9) {
      final useDevice = prefs.syncDeviceAccent && hasDeviceDynamicColors;
      final seed = _resolvedSeed(const Color(0xFF5D46D4));
      final scheme = ColorScheme.fromSeed(
        seedColor: seed,
        brightness: brightness,
        dynamicSchemeVariant: _schemeVariantFor(prefs.paletteHarmony),
      );

      final strongAccent =
          useDevice ? (_role('accentStrong') ?? scheme.primary) : scheme.primary;
      final softBtn =
          useDevice ? (_role('accentButton') ?? scheme.primary) : scheme.primary;
      final orb1 = useDevice
          ? (_role('accentLight') ?? scheme.primaryContainer)
          : scheme.primaryContainer;
      final orb2 = useDevice
          ? (_role('accentSecondary') ?? scheme.secondaryContainer)
          : scheme.secondaryContainer;
      final orb3 = useDevice
          ? (_role('accentTertiary') ?? scheme.tertiaryContainer)
          : scheme.tertiaryContainer;

      if (brightness == Brightness.light) {
        return PlatformTokens(
          androidSkin: AndroidDesignSkin.oneUi9,
          brightness: Brightness.light,
          isAndroid: true,
          isOneUi: true,
          isM3Expressive: false,
          isWindows: false,
          isMacOS: false,
          canvas: const Color(0xFFF3F5FA),
          sidebarBg: const Color(0xFFF3F5FA),
          contentPaneBg: const Color(0xFFF3F5FA),
          surface: const Color(0xCFFFFFFF),
          surfaceElevated: const Color(0xE8FFFFFF),
          glassFill: const Color(0xC2FFFFFF),
          glassBorder: const Color(0xCCFFFFFF),
          accent: strongAccent,
          accentButton: softBtn,
          accentSecondary: scheme.tertiary,
          accentContainer: strongAccent.withValues(alpha: 0.14),
          meshOrb1: orb1,
          meshOrb2: orb2,
          meshOrb3: orb3,
          textPrimary: const Color(0xFF121318),
          textSecondary: const Color(0xFF6B7080),
          borderColor: Colors.black.withValues(alpha: 0.06),
          fontFamily: null,
          displayFontFamily: null,
          fontFallback: const ['Roboto', 'sans-serif'],
          cardRadius: 26.0,
          controlRadius: 22.0,
          chipRadius: 999.0,
          scrollPhysics: const BouncingScrollPhysics(),
          motionCurve: Curves.easeOutCubic,
          motionDuration: const Duration(milliseconds: 220),
        );
      }

      return PlatformTokens(
        androidSkin: AndroidDesignSkin.oneUi9,
        brightness: Brightness.dark,
        isAndroid: true,
        isOneUi: true,
        isM3Expressive: false,
        isWindows: false,
        isMacOS: false,
        canvas: const Color(0xFF0A0B10),
        sidebarBg: const Color(0xFF0A0B10),
        contentPaneBg: const Color(0xFF0A0B10),
        surface: const Color(0xB8181A22),
        surfaceElevated: const Color(0xD4222530),
        glassFill: const Color(0xA61D202B),
        glassBorder: Colors.white.withValues(alpha: 0.12),
        accent: softBtn,
        accentButton: strongAccent,
        accentSecondary: orb2,
        accentContainer: softBtn.withValues(alpha: 0.18),
        meshOrb1: strongAccent.withValues(alpha: 0.42),
        meshOrb2: scheme.secondary.withValues(alpha: 0.34),
        meshOrb3: orb3.withValues(alpha: 0.28),
        textPrimary: const Color(0xFFF7F8FC),
        textSecondary: const Color(0xFFA2A7B8),
        borderColor: Colors.white.withValues(alpha: 0.09),
        fontFamily: null,
        displayFontFamily: null,
        fontFallback: const ['Roboto', 'sans-serif'],
        cardRadius: 26.0,
        controlRadius: 22.0,
        chipRadius: 999.0,
        scrollPhysics: const BouncingScrollPhysics(),
        motionCurve: Curves.easeOutCubic,
        motionDuration: const Duration(milliseconds: 220),
      );
    }

    // -------------------------------------------------------------------------
    // 2. ANDROID 16/17 MATERIAL 3 EXPRESSIVE (Exact Native Photos/Contacts Spec)
    // -------------------------------------------------------------------------
    if (isAnd) {
      final m3 = _buildM3ColorScheme(brightness);
      final isLight = brightness == Brightness.light;

      return PlatformTokens(
        androidSkin: AndroidDesignSkin.material3Expressive,
        brightness: brightness,
        isAndroid: true,
        isOneUi: false,
        isM3Expressive: true,
        isWindows: false,
        isMacOS: false,
        // Exact Google Settings & Contacts light hierarchy:
        // Soft tinted surfaceContainer canvas + crisp pure-white surfaceContainerLowest cards
        canvas: isLight ? m3.surfaceContainer : m3.surface,
        sidebarBg: isLight ? m3.surfaceContainer : m3.surface,
        contentPaneBg: isLight ? m3.surfaceContainer : m3.surface,
        surface: isLight ? m3.surfaceContainerLowest : m3.surfaceContainerLow,
        surfaceElevated:
            isLight ? m3.surfaceContainerLowest : m3.surfaceContainerHigh,
        glassFill: isLight
            ? m3.surfaceContainerLowest.withValues(alpha: 0.90)
            : m3.surfaceContainerHigh.withValues(alpha: 0.88),
        glassBorder: m3.outlineVariant.withValues(alpha: isLight ? 0.28 : 0.35),
        accent: m3.primary,
        accentButton: m3.primary,
        accentSecondary: m3.tertiary,
        accentContainer: m3.secondaryContainer,
        meshOrb1: m3.primaryContainer,
        meshOrb2: m3.secondaryContainer,
        meshOrb3: m3.tertiaryContainer,
        textPrimary: m3.onSurface,
        textSecondary: m3.onSurfaceVariant,
        borderColor: m3.outlineVariant.withValues(alpha: isLight ? 0.30 : 0.28),
        fontFamily: null,
        displayFontFamily: null,
        fontFallback: const ['Roboto', 'sans-serif'],
        cardRadius: 24.0, // Matches 24dp outer corner token
        controlRadius: 20.0,
        chipRadius: 999.0,
        scrollPhysics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        motionCurve: expressiveSpringCurve,
        motionDuration: const Duration(milliseconds: 320),
      );
    }

    // -------------------------------------------------------------------------
    // 3. macOS NATIVE — Liquid Glass + SF Pro (Light & Dark)
    // -------------------------------------------------------------------------
    if (isMac) {
      final accent = prefs.syncDeviceAccent
          ? (brightness == Brightness.light
              ? const Color(0xFF007AFF)
              : const Color(0xFF0A84FF))
          : prefs.customAccentColor;

      if (brightness == Brightness.light) {
        return PlatformTokens(
          androidSkin: AndroidDesignSkin.material3Expressive,
          brightness: Brightness.light,
          isAndroid: false,
          isOneUi: false,
          isM3Expressive: false,
          isWindows: false,
          isMacOS: true,
          canvas: const Color(0xFFECEEF3),
          sidebarBg: const Color(0xD8EAEDF3),
          contentPaneBg: const Color(0xFFFFFFFF),
          surface: const Color(0xFFF7F8FA),
          surfaceElevated: const Color(0xFFFFFFFF),
          glassFill: const Color(0xCCFFFFFF),
          glassBorder: Colors.black.withValues(alpha: 0.08),
          accent: accent,
          accentButton: accent,
          accentSecondary: const Color(0xFF5856D6),
          accentContainer: accent.withValues(alpha: 0.13),
          meshOrb1: const Color(0xFFD6E8FF),
          meshOrb2: const Color(0xFFE6DFFF),
          meshOrb3: const Color(0xFFDCF2F9),
          textPrimary: const Color(0xFF1D1D1F),
          textSecondary: const Color(0xFF6E6E73),
          borderColor: Colors.black.withValues(alpha: 0.08),
          fontFamily: 'CupertinoSystemText',
          displayFontFamily: 'CupertinoSystemDisplay',
          fontFallback: const ['.SF Pro Text', 'Helvetica Neue', 'sans-serif'],
          cardRadius: 18.0,
          controlRadius: 10.0,
          chipRadius: 999.0,
          scrollPhysics: const BouncingScrollPhysics(),
          motionCurve: Curves.easeOutCubic,
          motionDuration: const Duration(milliseconds: 210),
        );
      }

      return PlatformTokens(
        androidSkin: AndroidDesignSkin.material3Expressive,
        brightness: Brightness.dark,
        isAndroid: false,
        isOneUi: false,
        isM3Expressive: false,
        isWindows: false,
        isMacOS: true,
        canvas: const Color(0xFF1A1B22),
        sidebarBg: const Color(0xC2212330),
        contentPaneBg: const Color(0xFF1E1E22),
        surface: const Color(0xFF26262C),
        surfaceElevated: const Color(0xFF2F2F37),
        glassFill: const Color(0x99353642),
        glassBorder: Colors.white.withValues(alpha: 0.14),
        accent: accent,
        accentButton: accent,
        accentSecondary: const Color(0xFFBF5AF2),
        accentContainer: accent.withValues(alpha: 0.22),
        meshOrb1: const Color(0xFF3E4B8A),
        meshOrb2: const Color(0xFF2B2C4A),
        meshOrb3: const Color(0xFF473774),
        textPrimary: const Color(0xFFF5F5F7),
        textSecondary: const Color(0xFF98989F),
        borderColor: Colors.white.withValues(alpha: 0.11),
        fontFamily: 'CupertinoSystemText',
        displayFontFamily: 'CupertinoSystemDisplay',
        fontFallback: const ['.SF Pro Text', 'Helvetica Neue', 'sans-serif'],
        cardRadius: 18.0,
        controlRadius: 10.0,
        chipRadius: 999.0,
        scrollPhysics: const BouncingScrollPhysics(),
        motionCurve: Curves.easeOutCubic,
        motionDuration: const Duration(milliseconds: 210),
      );
    }

    // -------------------------------------------------------------------------
    // 4. WINDOWS 11 FLUENT DESIGN 2 — Mica + Segoe UI Variable (Light & Dark)
    // -------------------------------------------------------------------------
    if (isWin) {
      final accent = prefs.syncDeviceAccent
          ? (brightness == Brightness.light
              ? const Color(0xFF0067C0)
              : const Color(0xFF60CDFF))
          : prefs.customAccentColor;

      if (brightness == Brightness.light) {
        return PlatformTokens(
          androidSkin: AndroidDesignSkin.material3Expressive,
          brightness: Brightness.light,
          isAndroid: false,
          isOneUi: false,
          isM3Expressive: false,
          isWindows: true,
          isMacOS: false,
          canvas: const Color(0xFFEEF4F7),
          sidebarBg: const Color(0xFFEEF4F7),
          contentPaneBg: const Color(0xFFF9F9F9),
          surface: const Color(0xFFFFFFFF),
          surfaceElevated: const Color(0xFFFFFFFF),
          glassFill: const Color(0xE0FFFFFF),
          glassBorder: Colors.black.withValues(alpha: 0.065),
          accent: accent,
          accentButton: accent,
          accentSecondary: const Color(0xFF0078D4),
          accentContainer: accent.withValues(alpha: 0.10),
          meshOrb1: const Color(0xFFD6EEF8),
          meshOrb2: const Color(0xFFE5F2F8),
          meshOrb3: const Color(0xFFEEF4F7),
          textPrimary: const Color(0xFF1A1A1A),
          textSecondary: const Color(0xFF5D5D5D),
          borderColor: Colors.black.withValues(alpha: 0.075),
          fontFamily: 'Segoe UI Variable',
          displayFontFamily: 'Segoe UI Variable Display',
          fontFallback: const ['Segoe UI', 'sans-serif'],
          cardRadius: 8.0,
          controlRadius: 6.0,
          chipRadius: 6.0,
          scrollPhysics: const ClampingScrollPhysics(),
          motionCurve: Curves.easeOutCubic,
          motionDuration: const Duration(milliseconds: 160),
        );
      }

      return PlatformTokens(
        androidSkin: AndroidDesignSkin.material3Expressive,
        brightness: Brightness.dark,
        isAndroid: false,
        isOneUi: false,
        isM3Expressive: false,
        isWindows: true,
        isMacOS: false,
        canvas: const Color(0xFF1C1C1C),
        sidebarBg: const Color(0xFF1C1C1C),
        contentPaneBg: const Color(0xFF202020),
        surface: const Color(0xFF272727),
        surfaceElevated: const Color(0xFF2F2F2F),
        glassFill: const Color(0xCC2C2C2C),
        glassBorder: Colors.white.withValues(alpha: 0.08),
        accent: accent,
        accentButton: accent,
        accentSecondary: const Color(0xFF4CC2FF),
        accentContainer: accent.withValues(alpha: 0.14),
        meshOrb1: const Color(0xFF1B2B3A),
        meshOrb2: const Color(0xFF20242A),
        meshOrb3: const Color(0xFF1C1C1C),
        textPrimary: const Color(0xFFFFFFFF),
        textSecondary: const Color(0xFFC5C5C5),
        borderColor: Colors.white.withValues(alpha: 0.07),
        fontFamily: 'Segoe UI Variable',
        displayFontFamily: 'Segoe UI Variable Display',
        fontFallback: const ['Segoe UI', 'sans-serif'],
        cardRadius: 8.0,
        controlRadius: 6.0,
        chipRadius: 6.0,
        scrollPhysics: const ClampingScrollPhysics(),
        motionCurve: Curves.easeOutCubic,
        motionDuration: const Duration(milliseconds: 160),
      );
    }

    // -------------------------------------------------------------------------
    // 5. LINUX / WEB FALLBACK
    // -------------------------------------------------------------------------
    final isLight = brightness == Brightness.light;
    final accent = prefs.syncDeviceAccent
        ? const Color(0xFF2DD4BF)
        : prefs.customAccentColor;
    return PlatformTokens(
      androidSkin: AndroidDesignSkin.material3Expressive,
      brightness: brightness,
      isAndroid: false,
      isOneUi: false,
      isM3Expressive: false,
      isWindows: false,
      isMacOS: false,
      canvas: isLight ? const Color(0xFFF5F7FA) : const Color(0xFF0F1115),
      sidebarBg: isLight ? const Color(0xFFEBEEF3) : const Color(0xFF161920),
      contentPaneBg:
          isLight ? const Color(0xFFF5F7FA) : const Color(0xFF0F1115),
      surface: isLight ? const Color(0xFFFFFFFF) : const Color(0xFF161920),
      surfaceElevated:
          isLight ? const Color(0xFFF0F3F8) : const Color(0xFF1D212B),
      glassFill: isLight ? const Color(0xE8FFFFFF) : const Color(0xFF1D212B),
      glassBorder: isLight
          ? Colors.black.withValues(alpha: 0.08)
          : const Color(0x22FFFFFF),
      accent: accent,
      accentButton: accent,
      accentSecondary: const Color(0xFF818CF8),
      accentContainer: accent.withValues(alpha: 0.16),
      meshOrb1: const Color(0xFF133336),
      meshOrb2: const Color(0xFF161920),
      meshOrb3: const Color(0xFF161920),
      textPrimary: isLight ? const Color(0xFF111827) : const Color(0xFFF8FAFC),
      textSecondary:
          isLight ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
      borderColor: isLight
          ? Colors.black.withValues(alpha: 0.08)
          : const Color(0x22FFFFFF),
      fontFamily: null,
      displayFontFamily: null,
      fontFallback: const ['Inter', 'Ubuntu', 'sans-serif'],
      cardRadius: 12.0,
      controlRadius: 8.0,
      chipRadius: 8.0,
      scrollPhysics: const ClampingScrollPhysics(),
      motionCurve: Curves.easeOutCubic,
      motionDuration: const Duration(milliseconds: 180),
    );
  }

  static PlatformTokens of(BuildContext context) {
    final b = Theme.of(context).brightness;
    return current(brightness: b);
  }

  static ThemeData buildThemeData({Brightness brightness = Brightness.dark}) {
    final t = current(brightness: brightness);
    final scheme = t.isM3Expressive
        ? _buildM3ColorScheme(t.brightness)
        : ColorScheme.fromSeed(
            seedColor: t.accent,
            brightness: t.brightness,
            surface: t.surface,
          ).copyWith(
            primary: t.accent,
            secondary: t.accentSecondary,
            primaryContainer: t.accentContainer,
            surface: t.surface,
            surfaceContainerHighest: t.surfaceElevated,
          );

    final String? bodyFont = t.fontFamily;
    final String? displayFont = t.displayFontFamily ?? t.fontFamily;
    final List<String> fallback = t.fontFallback;

    return ThemeData(
      useMaterial3: true,
      brightness: t.brightness,
      colorScheme: scheme,
      fontFamily: bodyFont,
      fontFamilyFallback: fallback,
      scaffoldBackgroundColor: t.canvas,
      // Native M3 Expressive Switch (inner checkmark when ON, hollow thumb when OFF)
      switchTheme: SwitchThemeData(
        thumbIcon: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Icon(
              Icons.check_rounded,
              size: 16,
              color: scheme.primary,
            );
          }
          return null;
        }),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.onPrimary;
          }
          return scheme.outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.primary;
          }
          return scheme.surfaceContainerHighest;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return scheme.outline;
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.cardRadius),
          side: BorderSide(color: t.borderColor, width: 0.8),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: t.borderColor,
        thickness: 0.8,
      ),
      textTheme: TextTheme(
        displayLarge: TextStyle(
          fontFamily: displayFont,
          fontFamilyFallback: fallback,
          fontSize: t.isWindows ? 36 : (t.isMacOS ? 38 : 42),
          height: 1.1,
          fontWeight: FontWeight.w600,
          letterSpacing: t.isWindows ? -0.6 : -0.9,
          color: t.textPrimary,
        ),
        headlineMedium: TextStyle(
          fontFamily: displayFont,
          fontFamilyFallback: fallback,
          fontSize: t.isWindows ? 24 : 26,
          height: 1.2,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.4,
          color: t.textPrimary,
        ),
        titleLarge: TextStyle(
          fontFamily: displayFont,
          fontFamilyFallback: fallback,
          fontSize: t.isWindows ? 18 : 20,
          height: 1.25,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.25,
          color: t.textPrimary,
        ),
        titleMedium: TextStyle(
          fontFamily: bodyFont,
          fontFamilyFallback: fallback,
          fontSize: t.isDesktop ? 14.5 : 15.5,
          height: 1.3,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
          color: t.textPrimary,
        ),
        bodyLarge: TextStyle(
          fontFamily: bodyFont,
          fontFamilyFallback: fallback,
          fontSize: t.isDesktop ? 14 : 15,
          height: 1.42,
          color: t.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontFamily: bodyFont,
          fontFamilyFallback: fallback,
          fontSize: t.isDesktop ? 13 : 14,
          height: 1.4,
          color: t.textPrimary,
        ),
        bodySmall: TextStyle(
          fontFamily: bodyFont,
          fontFamilyFallback: fallback,
          fontSize: 12,
          height: 1.35,
          color: t.textSecondary,
        ),
        labelLarge: TextStyle(
          fontFamily: bodyFont,
          fontFamilyFallback: fallback,
          fontSize: t.isDesktop ? 13 : 13.5,
          fontWeight: FontWeight.w600,
          color: t.textPrimary,
        ),
      ),
    );
  }
}