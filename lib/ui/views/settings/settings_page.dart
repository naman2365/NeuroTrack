import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:neurotrack/services/neuro_updater_service.dart';
import 'package:package_info_plus/package_info_plus.dart';

class _AccountAvatar extends StatelessWidget {
  final String url;
  final String initials;
  final double radius;
  final Color backgroundColor;
  final Color foregroundColor;

  const _AccountAvatar({
    required this.url,
    required this.initials,
    required this.radius,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      backgroundImage:
          url.trim().isNotEmpty ? NetworkImage(url.trim()) : null,
      child: url.trim().isEmpty
          ? Text(
              initials.toUpperCase(),
              style: TextStyle(
                color: foregroundColor,
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
    );
  }
}

/// Platform skin selector — map this to your existing adaptive UI detector.
enum NeuroPlatformSkin { oneUi, material3Expressive, windowsFluent, macOs }

enum SettingsSection {
  account,
  appearance,
  focusStudio,
  feedback,
  updates, // Routes cleanly to the Clock-style unified About & Updates view on One UI
  about,
}

/// Bind this model to your ThemeProvider / AppState so every toggle persists live.
class NeuroSettingsData {
  final String userName;
  final String accountSubtitle;
  final String? avatarInitials;
  final String avatarUrl;
  final bool isSignedIn;
  final bool isGoogleSignedIn;
  final String accountEmail;
  final String syncButtonLabel;
  final String appVersion;
  final String buildLabel;
  final String platformLabel;

  // Appearance
  final ThemeMode themeMode;
  final bool syncDevicePalette;
  final Color accentColor;
  final bool frostedFloatingPill;
  final int textSizeIndex; // 0: Compact, 1: Default, 2: Large
  final int colorHarmonyIndex; // 0: Native, 1: Vibrant, 2: Expressive

  // Focus & Study Preferences
  final bool autoRecoveryBreak;
  final bool hapticsEnabled;
  final bool keepScreenAwake;

  const NeuroSettingsData({
    this.userName = 'Pratyush',
    this.accountSubtitle = 'NeuroSuite Cloud Sync',
    this.avatarInitials = 'P',
    this.avatarUrl = '',
    this.isSignedIn = true,
    this.isGoogleSignedIn = false,
    this.accountEmail = '',
    this.syncButtonLabel = 'Sync now',
    this.appVersion = '2.0.0',
    this.buildLabel = 'NeuroTrack 2.0',
    this.platformLabel = 'Samsung One UI',
    this.themeMode = ThemeMode.system,
    this.syncDevicePalette = true,
    this.accentColor = const Color(0xFF7C4DFF),
    this.frostedFloatingPill = true,
    this.textSizeIndex = 1,
    this.colorHarmonyIndex = 2,
    this.autoRecoveryBreak = true,
    this.hapticsEnabled = true,
    this.keepScreenAwake = true,
  });
}

class NeuroSettingsCallbacks {
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<bool> onSyncDevicePaletteChanged;
  final ValueChanged<Color> onAccentColorChanged;
  final ValueChanged<bool> onFrostedPillChanged;
  final ValueChanged<int> onTextSizeChanged;
  final ValueChanged<int> onColorHarmonyChanged;
  final ValueChanged<bool>? onAutoRecoveryChanged;
  final ValueChanged<bool>? onHapticsChanged;
  final ValueChanged<bool>? onKeepAwakeChanged;
  final VoidCallback? onSyncNow;
  final VoidCallback? onSignOutOrIn;
  final Future<String> Function()? onCheckForUpdates;
  final Future<void> Function(String category, String message)?
  onSubmitFeedback;

  const NeuroSettingsCallbacks({
    required this.onThemeModeChanged,
    required this.onSyncDevicePaletteChanged,
    required this.onAccentColorChanged,
    required this.onFrostedPillChanged,
    required this.onTextSizeChanged,
    required this.onColorHarmonyChanged,
    this.onAutoRecoveryChanged,
    this.onHapticsChanged,
    this.onKeepAwakeChanged,
    this.onSyncNow,
    this.onSignOutOrIn,
    this.onCheckForUpdates,
    this.onSubmitFeedback,
  });
}

/// One UI 9.0 parallax slide-over page route (matches video_1.mp4 transitions).
class OneUiPageRoute<T> extends PageRouteBuilder<T> {
  OneUiPageRoute({required WidgetBuilder builder})
    : super(
        transitionDuration: const Duration(milliseconds: 330),
        reverseTransitionDuration: const Duration(milliseconds: 270),
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final slideIn =
              Tween<Offset>(
                begin: const Offset(1.0, 0.0),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(
                  parent: animation,
                  curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                ),
              );

          final parallaxOut =
              Tween<Offset>(
                begin: Offset.zero,
                end: const Offset(-0.22, 0.0),
              ).animate(
                CurvedAnimation(
                  parent: secondaryAnimation,
                  curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                ),
              );

          return SlideTransition(
            position: parallaxOut,
            child: SlideTransition(
              position: slideIn,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: 0.14 * animation.value,
                      ),
                      blurRadius: 24,
                      offset: const Offset(-6, 0),
                    ),
                  ],
                ),
                child: child,
              ),
            ),
          );
        },
      );
}

/// Authentic Samsung One UI 9.0 slim pill switch (46x24dp, lavender ON, crisp white thumb).
class OneUiSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color? activeColor;

  const OneUiSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onTrack =
        activeColor ??
        (isDark ? const Color(0xFFB58FF5) : const Color(0xFFB995EB));
    final offTrack = isDark ? const Color(0xFF4C4C56) : const Color(0xFFA0A0AA);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: const Cubic(0.22, 1.0, 0.36, 1.0),
          width: 46,
          height: 25,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            color: value ? onTrack : offTrack,
            borderRadius: BorderRadius.circular(13),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 220),
            curve: const Cubic(0.22, 1.0, 0.36, 1.0),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Top-level cross-platform Settings entry point.
class NeuroSettingsPage extends StatefulWidget {
  final NeuroPlatformSkin skin;
  final NeuroSettingsData data;
  final NeuroSettingsCallbacks callbacks;
  final SettingsSection initialSection;

  const NeuroSettingsPage({
    super.key,
    required this.skin,
    required this.data,
    required this.callbacks,
    this.initialSection = SettingsSection.appearance,
  });

  @override
  State<NeuroSettingsPage> createState() => _NeuroSettingsPageState();
}

class _NeuroSettingsPageState extends State<NeuroSettingsPage> {
  late SettingsSection _desktopSection;
  String _searchQuery = '';
  final List<String> _recentSearches = ['Theme', 'Updates', 'Focus'];
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _oneUiScroll = ScrollController();
  double _scrollOffset = 0;

  // Clean, balanced 6-swatch row (no orphan 7th circle)
  static const List<Color> _accentSwatches = [
    Color(0xFF7C4DFF), // One UI Violet
    Color(0xFF2979FF), // Cobalt Blue
    Color(0xFF009688), // Emerald Teal
    Color(0xFF2E7D32), // Forest Green
    Color(0xFFEC407A), // Rose Pink
    Color(0xFFEF6C00), // Amber Orange
  ];

  @override
  void initState() {
    super.initState();
    _desktopSection = widget.initialSection;
    _oneUiScroll.addListener(() {
      if (!mounted) return;
      final next = _oneUiScroll.hasClients ? _oneUiScroll.offset : 0.0;
      if ((next - _scrollOffset).abs() > 0.5) {
        setState(() => _scrollOffset = next.clamp(0.0, 300.0));
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _oneUiScroll.dispose();
    super.dispose();
  }

  String _themeLabel(ThemeMode m) {
    switch (m) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'System';
    }
  }

  List<_SettingsNavItem> get _allItems => [
    _SettingsNavItem(
      section: SettingsSection.appearance,
      title: 'Appearance',
      subtitle: '${_themeLabel(widget.data.themeMode)} \u2022 Accent & glass',
      valueHighlight: true,
      icon: Icons.palette_outlined,
      badgeColor: const Color(0xFFE91E63),
      keywords: 'theme dark light color palette accent font text frosted harmony wallpaper',
    ),
    _SettingsNavItem(
      section: SettingsSection.focusStudio,
      title: 'Focus & Study Studio',
      subtitle: widget.data.autoRecoveryBreak
          ? 'Auto recovery on'
          : 'Manual breaks',
      valueHighlight: true,
      icon: Icons.timer_outlined,
      badgeColor: const Color(0xFF6E56CF),
      keywords:
          'timer pomodoro break recovery vibration haptic screen awake focus',
    ),
    _SettingsNavItem(
      section: SettingsSection.feedback,
      title: 'Contact & feedback',
      subtitle: 'Report a bug or suggest a feature',
      icon: Icons.chat_bubble_outline_rounded,
      badgeColor: const Color(0xFFFB8C00),
      keywords: 'feedback bug report suggestion support contact help',
    ),
    _SettingsNavItem(
      section: SettingsSection.about,
      title: 'About NeuroTrack',
      subtitle: 'Version ${widget.data.appVersion} \u2022 Updates & licenses',
      valueHighlight: true,
      icon: Icons.info_outline_rounded,
      badgeColor: const Color(0xFF607D8B),
      keywords: 'about update software version release credits open source license neurosuite 2.0',
    ),
  ];

  bool _matchesQuery(_SettingsNavItem item, [String? overrideQuery]) {
    final q = (overrideQuery ?? _searchQuery).trim().toLowerCase();
    if (q.isEmpty) return true;
    return item.title.toLowerCase().contains(q) ||
        item.subtitle.toLowerCase().contains(q) ||
        item.keywords.contains(q);
  }

  void _openMobileSubpage(BuildContext context, SettingsSection section) {
    final normalized = section == SettingsSection.updates
        ? SettingsSection.about
        : section;
    final route = widget.skin == NeuroPlatformSkin.oneUi
        ? OneUiPageRoute(
            builder: (_) => _MobileSubpageShell(
              skin: widget.skin,
              section: normalized,
              data: widget.data,
              callbacks: widget.callbacks,
              swatches: _accentSwatches,
              onJumpSection: (target) => _openMobileSubpage(context, target),
            ),
          )
        : MaterialPageRoute(
            builder: (_) => _MobileSubpageShell(
              skin: widget.skin,
              section: normalized,
              data: widget.data,
              callbacks: widget.callbacks,
              swatches: _accentSwatches,
              onJumpSection: (target) => _openMobileSubpage(context, target),
            ),
          );
    Navigator.of(context).push(route);
  }

  void _openOneUiSearch(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (_, _, _) => _OneUiSearchOverlay(
          allItems: _allItems,
          recentSearches: _recentSearches,
          onClearRecent: () => setState(() => _recentSearches.clear()),
          onRemoveRecent: (s) => setState(() => _recentSearches.remove(s)),
          onSelectSection: (section, queryText) {
            if (queryText.trim().isNotEmpty &&
                !_recentSearches.contains(queryText.trim())) {
              setState(() => _recentSearches.insert(0, queryText.trim()));
            }
            Navigator.of(context).pop();
            _openMobileSubpage(context, section);
          },
        ),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    switch (widget.skin) {
      case NeuroPlatformSkin.oneUi:
        return _buildOneUiRoot(context);
      case NeuroPlatformSkin.material3Expressive:
        return _buildMaterial3ExpressiveRoot(context);
      case NeuroPlatformSkin.windowsFluent:
        return _buildWindowsFluentSettings(context);
      case NeuroPlatformSkin.macOs:
        return _buildMacOsSettings(context);
    }
  }

  // ===========================================================================
  // 1. SAMSUNG ONE UI 9.0 SETTINGS ROOT (Matched to video_1.mp4 00:00-01:02)
  // ===========================================================================
  Widget _buildOneUiRoot(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF000000) : const Color(0xFFF5F5F8);
    final cardBg = isDark ? const Color(0xFF1C1C20) : const Color(0xFFFFFFFF);
    final divider = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFECECF0);
    final titlePurple = isDark
        ? const Color(0xFFC4A2F8)
        : const Color(0xFF6B35A8);
    final textPrimary = isDark
        ? const Color(0xFFF6F6FA)
        : const Color(0xFF1A1A1E);
    final textMuted = isDark
        ? const Color(0xFF9C9CA8)
        : const Color(0xFF70707A);

    final safeTop = MediaQuery.paddingOf(context).top;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final collapseT = (_scrollOffset / 170.0).clamp(0.0, 1.0);
    final headerOpacity = (1.0 - collapseT * 1.45).clamp(0.0, 1.0);
    final backPillFactor = ((collapseT - 0.35) / 0.65).clamp(0.0, 1.0);

    final customizationGroup = _allItems
        .where(
          (i) =>
              i.section == SettingsSection.appearance ||
              i.section == SettingsSection.focusStudio,
        )
        .toList();
    final infoGroup = _allItems
        .where(
          (i) =>
              i.section == SettingsSection.feedback ||
              i.section == SettingsSection.about,
        )
        .toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: bg,
        body: Stack(
          children: [
            // Main Scrollable One UI Grouped Cards
            ListView(
              controller: _oneUiScroll,
              padding: EdgeInsets.fromLTRB(
                12,
                safeTop + 244,
                12,
                safeBottom + 98,
              ),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              children: [
                // Top Account Card (video_1.mp4 00:00)
                _OneUiCardGroup(
                  backgroundColor: cardBg,
                  dividerColor: divider,
                  children: [
                    _OneUiTapRow(
                      onTap: () =>
                          _openMobileSubpage(context, SettingsSection.account),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.data.userName,
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  widget.data.accountSubtitle,
                                  style: TextStyle(
                                    color: textMuted,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _AccountAvatar(
                            url: widget.data.avatarUrl,
                            initials: widget.data.avatarInitials ??
                                widget.data.userName,
                            radius: 24,
                            backgroundColor: titlePurple.withValues(
                              alpha: isDark ? 0.28 : 0.14,
                            ),
                            foregroundColor: titlePurple,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                _OneUiCardGroup(
                  backgroundColor: cardBg,
                  dividerColor: divider,
                  children: customizationGroup
                      .map(
                        (item) => _OneUiRow(
                          item: item,
                          textColor: textPrimary,
                          mutedColor: textMuted,
                          valueColor: titlePurple,
                          onTap: () =>
                              _openMobileSubpage(context, item.section),
                        ),
                      )
                      .toList(),
                ),

                const SizedBox(height: 12),
                _OneUiCardGroup(
                  backgroundColor: cardBg,
                  dividerColor: divider,
                  children: infoGroup
                      .map(
                        (item) => _OneUiRow(
                          item: item,
                          textColor: textPrimary,
                          mutedColor: textMuted,
                          valueColor: titlePurple,
                          onTap: () =>
                              _openMobileSubpage(context, item.section),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),

            // Top Soft Fade Mask (cards melt cleanly under status bar on scroll, zero overlap)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: safeTop + 66,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        bg,
                        bg.withValues(alpha: 0.92),
                        bg.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.58, 1.0],
                    ),
                  ),
                ),
              ),
            ),

            // Left-aligned One UI 9.0 "Settings" Header (matches video_1.mp4 00:00 — fades away cleanly on scroll!)
            if (headerOpacity > 0.01)
              Positioned(
                top: safeTop + 104 - (collapseT * 52),
                left: 24,
                right: 24,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: headerOpacity,
                    child: Text(
                      'Settings',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: titlePurple,
                        fontSize: 34,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.7,
                      ),
                    ),
                  ),
                ),
              ),

            // Floating Back Button (bare at top -> morphs into 44dp frosted circular pill on scroll!)
            if (Navigator.of(context).canPop())
              Positioned(
                top: safeTop + 8,
                left: 14,
                child: _OneUiFloatingBackPill(
                  glassFactor: backPillFactor,
                  iconColor: titlePurple,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
              ),

            // Bottom Soft Edge Fade Scrim
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: safeBottom + 92,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        bg.withValues(alpha: 0.0),
                        bg.withValues(alpha: 0.88),
                        bg,
                      ],
                      stops: const [0.0, 0.58, 1.0],
                    ),
                  ),
                ),
              ),
            ),

            // Floating Bottom Search Pill (tapping launches real One UI Search Overlay)
            Positioned(
              left: 0,
              right: 0,
              bottom: safeBottom + 14,
              child: Center(
                child: GestureDetector(
                  onTap: () => _openOneUiSearch(context),
                  child: Container(
                    width: 258,
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.45 : 0.09,
                          ),
                          blurRadius: 18,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(25),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xDB24242A)
                                : Colors.white.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(25),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.12)
                                  : Colors.black.withValues(alpha: 0.05),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                size: 20,
                                color: textMuted,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Search',
                                  style: TextStyle(
                                    color: textMuted,
                                    fontSize: 15.5,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.tune_rounded,
                                size: 18,
                                color: textMuted.withValues(alpha: 0.7),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 2. MATERIAL 3 EXPRESSIVE SETTINGS
  // ===========================================================================
  Widget _buildMaterial3ExpressiveRoot(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final filtered = _allItems.where(_matchesQuery).toList();

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverAppBar.large(
            backgroundColor: cs.surfaceContainerLowest,
            scrolledUnderElevation: 0,
            title: Text(
              'Settings',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: cs.onSurface,
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, safeBottom + 32),
            sliver: SliverList.list(
              children: [
                Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded, color: cs.onSurfaceVariant),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (v) => setState(() => _searchQuery = v),
                          decoration: const InputDecoration(
                            hintText: 'Search settings',
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _M3ESegmentedGroup(
                  items: [
                    _M3ERowData(
                      title: widget.data.userName,
                      subtitle: widget.data.accountSubtitle,
                      leading: _AccountAvatar(
                        url: widget.data.avatarUrl,
                        initials: widget.data.avatarInitials ??
                            widget.data.userName,
                        radius: 22,
                        backgroundColor: cs.primaryContainer,
                        foregroundColor: cs.onPrimaryContainer,
                      ),
                      onTap: () =>
                          _openMobileSubpage(context, SettingsSection.account),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _M3ESegmentedGroup(
                  items: filtered
                      .map(
                        (item) => _M3ERowData(
                          title: item.title,
                          subtitle: item.subtitle,
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: cs.secondaryContainer,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              item.icon,
                              size: 20,
                              color: cs.onSecondaryContainer,
                            ),
                          ),
                          onTap: () =>
                              _openMobileSubpage(context, item.section),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. WINDOWS 11 FLUENT UI 2 SETTINGS
  // ===========================================================================
  Widget _buildWindowsFluentSettings(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final railBg = isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF3F3F3);
    final paneBg = isDark ? const Color(0xFF202022) : const Color(0xFFFAFAFA);
    final border = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.08);
    final accent = widget.data.accentColor;

    final navEntries = [
      _SettingsNavItem(
        section: SettingsSection.account,
        title: 'Account & Sync',
        subtitle: widget.data.accountSubtitle,
        icon: Icons.person_outline_rounded,
        badgeColor: accent,
        keywords: 'account profile sync cloud',
      ),
      ..._allItems,
    ].where(_matchesQuery).toList();

    final effectiveSection = _desktopSection == SettingsSection.updates
        ? SettingsSection.about
        : _desktopSection;

    return Scaffold(
      backgroundColor: railBg,
      body: Row(
        children: [
          Container(
            width: 268,
            padding: const EdgeInsets.fromLTRB(12, 20, 12, 16),
            decoration: BoxDecoration(
              color: railBg,
              border: Border(right: BorderSide(color: border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (Navigator.of(context).canPop())
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    const SizedBox(width: 4),
                    const Text(
                      'Settings',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF2B2B2E) : Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (v) => setState(() => _searchQuery = v),
                          style: const TextStyle(fontSize: 13),
                          decoration: const InputDecoration(
                            hintText: 'Find a setting',
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: ListView(
                    children: navEntries.map((item) {
                      final active = item.section == effectiveSection;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () =>
                              setState(() => _desktopSection = item.section),
                          child: Container(
                            height: 38,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: active
                                  ? (isDark
                                        ? Colors.white.withValues(alpha: 0.08)
                                        : Colors.black.withValues(alpha: 0.05))
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  width: 3,
                                  height: active ? 16 : 0,
                                  margin: const EdgeInsets.only(right: 10),
                                  decoration: BoxDecoration(
                                    color: accent,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                Icon(item.icon, size: 17),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    item.title,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: active
                                          ? FontWeight.w600
                                          : FontWeight.w400,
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
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              color: paneBg,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(32, 28, 32, 48),
                    children: [
                      _SectionContentBuilder(
                        skin: widget.skin,
                        section: effectiveSection,
                        data: widget.data,
                        callbacks: widget.callbacks,
                        swatches: _accentSwatches,
                        onJumpSection: (s) =>
                            setState(() => _desktopSection = s),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 4. macOS SYSTEM SETTINGS
  // ===========================================================================
  Widget _buildMacOsSettings(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sidebarBg = isDark
        ? const Color(0xFF232327)
        : const Color(0xFFECECEF);
    final paneBg = isDark ? const Color(0xFF1C1C1F) : const Color(0xFFF6F6F8);
    final border = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : Colors.black.withValues(alpha: 0.08);
    final accent = widget.data.accentColor;

    final navEntries = [
      _SettingsNavItem(
        section: SettingsSection.account,
        title: widget.data.userName,
        subtitle: 'NeuroSuite Account',
        icon: Icons.person_rounded,
        badgeColor: accent,
        keywords: 'account profile sync',
      ),
      ..._allItems,
    ].where(_matchesQuery).toList();

    final effectiveSection = _desktopSection == SettingsSection.updates
        ? SettingsSection.about
        : _desktopSection;

    return Scaffold(
      backgroundColor: paneBg,
      body: Row(
        children: [
          Container(
            width: 236,
            padding: const EdgeInsets.fromLTRB(12, 18, 12, 16),
            decoration: BoxDecoration(
              color: sidebarBg,
              border: Border(right: BorderSide(color: border)),
            ),
            child: Column(
              children: [
                Container(
                  height: 30,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.black.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded, size: 15),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (v) => setState(() => _searchQuery = v),
                          style: const TextStyle(fontSize: 12.5),
                          decoration: const InputDecoration(
                            hintText: 'Search',
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    children: navEntries.map((item) {
                      final active = item.section == effectiveSection;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () =>
                              setState(() => _desktopSection = item.section),
                          child: Container(
                            height: 34,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: active ? accent : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: active
                                        ? Colors.white.withValues(alpha: 0.22)
                                        : item.badgeColor,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Icon(
                                    item.icon,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    item.title,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: active
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: active ? Colors.white : null,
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
                ),
              ],
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(28, 24, 28, 44),
                  children: [
                    _SectionContentBuilder(
                      skin: widget.skin,
                      section: effectiveSection,
                      data: widget.data,
                      callbacks: widget.callbacks,
                      swatches: _accentSwatches,
                      onJumpSection: (s) => setState(() => _desktopSection = s),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// ONE UI 9.0 ADAPTIVE SUBPAGE SHELL (Floating 44dp Back Pill + Clock About Page)
// =============================================================================
class _MobileSubpageShell extends StatefulWidget {
  final NeuroPlatformSkin skin;
  final SettingsSection section;
  final NeuroSettingsData data;
  final NeuroSettingsCallbacks callbacks;
  final List<Color> swatches;
  final ValueChanged<SettingsSection> onJumpSection;

  const _MobileSubpageShell({
    required this.skin,
    required this.section,
    required this.data,
    required this.callbacks,
    required this.swatches,
    required this.onJumpSection,
  });

  @override
  State<_MobileSubpageShell> createState() => _MobileSubpageShellState();
}

class _MobileSubpageShellState extends State<_MobileSubpageShell> {
  final ScrollController _scroll = ScrollController();
  double _offset = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (!mounted) return;
      final next = _scroll.hasClients ? _scroll.offset : 0.0;
      if ((next - _offset).abs() > 0.5) {
        setState(() => _offset = next.clamp(0.0, 260.0));
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  String get _title {
    switch (widget.section) {
      case SettingsSection.account:
        return widget.data.userName;
      case SettingsSection.appearance:
        return 'Appearance';
      case SettingsSection.focusStudio:
        return 'Focus & Study Studio';
      case SettingsSection.feedback:
        return 'Contact & feedback';
      case SettingsSection.updates:
      case SettingsSection.about:
        return 'About NeuroTrack';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isOneUi = widget.skin == NeuroPlatformSkin.oneUi;

    // Clock-App Style Unified About & Update Screen (matches video_1.mp4 01:18 - 01:21)
    if (widget.section == SettingsSection.about ||
        widget.section == SettingsSection.updates) {
      return _ClockStyleAboutAndUpdatePage(
        skin: widget.skin,
        data: widget.data,
        callbacks: widget.callbacks,
      );
    }

    if (!isOneUi) {
      final bg = Theme.of(context).colorScheme.surfaceContainerLowest;
      return Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            _title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            MediaQuery.paddingOf(context).bottom + 32,
          ),
          children: [
            _SectionContentBuilder(
              skin: widget.skin,
              section: widget.section,
              data: widget.data,
              callbacks: widget.callbacks,
              swatches: widget.swatches,
              onJumpSection: widget.onJumpSection,
              hideDesktopHeader: true,
            ),
          ],
        ),
      );
    }

    // One UI 9.0 Subpage with Expanding Header -> Floating 44dp Back Pill on Scroll (video_1.mp4 00:17 & 01:17)
    final bg = isDark ? const Color(0xFF000000) : const Color(0xFFF5F5F8);
    final titlePurple = isDark
        ? const Color(0xFFC4A2F8)
        : const Color(0xFF6B35A8);
    final safeTop = MediaQuery.paddingOf(context).top;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final t = (_offset / 82.0).clamp(0.0, 1.0);
    final titleOpacity = (1.0 - t * 1.45).clamp(0.0, 1.0);
    final backPillFactor = ((t - 0.25) / 0.75).clamp(0.0, 1.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: bg,
        body: Stack(
          children: [
            ListView(
              controller: _scroll,
              padding: EdgeInsets.fromLTRB(
                12,
                safeTop + 76,
                12,
                safeBottom + 148,
              ),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              children: [
                _SectionContentBuilder(
                  skin: widget.skin,
                  section: widget.section,
                  data: widget.data,
                  callbacks: widget.callbacks,
                  swatches: widget.swatches,
                  onJumpSection: widget.onJumpSection,
                  hideDesktopHeader: true,
                ),
              ],
            ),

            // Top fade mask so cards never collide visually with status bar
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: safeTop + 62,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        bg,
                        bg.withValues(alpha: 0.90),
                        bg.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.58, 1.0],
                    ),
                  ),
                ),
              ),
            ),

            // Top bar: Floating 44dp circular back pill + fading purple subpage title
            Positioned(
              top: safeTop + 8,
              left: 12,
              right: 16,
              height: 44,
              child: Row(
                children: [
                  _OneUiFloatingBackPill(
                    glassFactor: backPillFactor,
                    iconColor: titlePurple,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: titleOpacity,
                        child: Text(
                          _title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: titlePurple,
                            fontSize: 21,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// SAMSUNG CLOCK-STYLE UNIFIED ABOUT & UPDATE PAGE (video_1.mp4 01:18 - 01:21)
// =============================================================================
class _ClockStyleAboutAndUpdatePage extends StatefulWidget {
  final NeuroPlatformSkin skin;
  final NeuroSettingsData data;
  final NeuroSettingsCallbacks callbacks;

  const _ClockStyleAboutAndUpdatePage({
    required this.skin,
    required this.data,
    required this.callbacks,
  });

  @override
  State<_ClockStyleAboutAndUpdatePage> createState() =>
      _ClockStyleAboutAndUpdatePageState();
}

class _ClockStyleAboutAndUpdatePageState
    extends State<_ClockStyleAboutAndUpdatePage> {
  bool _checking = true;
  bool _updateAvailable = false;
  String _statusLine = '';

  @override
  void initState() {
    super.initState();
    _runUpdateCheck();
  }

  Future<void> _runUpdateCheck() async {
    if (!mounted) return;
    setState(() {
      _checking = true;
      _statusLine = '';
    });

    String result;
    if (widget.callbacks.onCheckForUpdates != null) {
      final results = await Future.wait([
        widget.callbacks.onCheckForUpdates!(),
        Future<void>.delayed(const Duration(milliseconds: 950)),
      ]);
      result = results.first as String;
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      result = 'The latest version is already installed.';
    }

    if (!mounted) return;
    final hasUpdate =
        result.toLowerCase().contains('available') ||
        result.toLowerCase().contains('new version');
    setState(() {
      _checking = false;
      _updateAvailable = hasUpdate;
      _statusLine = result;
    });
  }

  void _openAppInfoSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF1C1C20) : Colors.white;
    final d = widget.data;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: EdgeInsets.fromLTRB(
          12,
          0,
          12,
          MediaQuery.paddingOf(ctx).bottom + 14,
        ),
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  d.buildLabel,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  'v${d.appVersion}',
                  style: TextStyle(
                    color: isDark
                        ? const Color(0xFFC4A2F8)
                        : const Color(0xFF6B35A8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _SpecRow(label: 'Release channel', value: 'NeuroTrack 2.0'),
            _SpecRow(label: 'Platform UI', value: d.platformLabel),
            const _SpecRow(
              label: 'Sync engine',
              value: 'Cloudflare Workers + D1',
            ),
            const _SpecRow(
              label: 'Ecosystem',
              value: 'NeuroTrack & Neurocontroller',
            ),
            const _SpecRow(label: 'Created by', value: 'Pratyush Mohanty'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF000000) : const Color(0xFFF6F6F9);
    final titlePurple = isDark
        ? const Color(0xFFC4A2F8)
        : const Color(0xFF6B35A8);
    final pillLavender = isDark
        ? const Color(0xFFB58FF5)
        : const Color(0xFFBE9CED);
    final secondaryPill = isDark
        ? const Color(0xFF25252B)
        : const Color(0xFFE7E7EC);
    final textPrimary = isDark
        ? const Color(0xFFF6F6FA)
        : const Color(0xFF1A1A1E);
    final textMuted = isDark
        ? const Color(0xFF9C9CA8)
        : const Color(0xFF747480);
    final safeTop = MediaQuery.paddingOf(context).top;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: bg,
        body: Padding(
          padding: EdgeInsets.fromLTRB(24, safeTop + 8, 24, safeBottom + 24),
          child: Column(
            children: [
              // Top bar: Back chevron on left + Circled Info (i) on right (matches video_1.mp4 01:18-01:21)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 19,
                      color: titlePurple,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  IconButton(
                    tooltip: 'App details & credits',
                    icon: Icon(
                      Icons.info_outline_rounded,
                      size: 22,
                      color: titlePurple,
                    ),
                    onPressed: () => _openAppInfoSheet(context),
                  ),
                ],
              ),

              const Spacer(flex: 2),

              // Centered Clock-style Hero
              Text(
                'NeuroTrack',
                style: TextStyle(
                  color: titlePurple,
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Version ${widget.data.appVersion}',
                style: TextStyle(
                  color: textMuted,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 14),

              // Checking (Samsung 4-dot rotating loader) vs Result + Update Pill
              SizedBox(
                height: 92,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  child: _checking
                      ? const Padding(
                          key: ValueKey('checking'),
                          padding: EdgeInsets.only(top: 10),
                          child: _OneUiFourDotLoader(size: 32),
                        )
                      : Column(
                          key: const ValueKey('done'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _statusLine,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: textMuted, fontSize: 14),
                            ),
                            const SizedBox(height: 18),
                            SizedBox(
                              height: 46,
                              width: 214,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: pillLavender,
                                  foregroundColor: Colors.white,
                                  shape: const StadiumBorder(),
                                  elevation: 0,
                                ),
                                onPressed: _runUpdateCheck,
                                child: Text(
                                  _updateAvailable
                                      ? 'Update'
                                      : 'Check for updates',
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),

              const Spacer(flex: 5),

              // Bottom Neutral Pill: Open source licenses (matches video_1.mp4 01:18-01:21)
              SizedBox(
                height: 44,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: secondaryPill,
                    foregroundColor: textPrimary,
                    shape: const StadiumBorder(),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                  ),
                  onPressed: () => showLicensePage(
                    context: context,
                    applicationName: 'NeuroTrack',
                    applicationVersion: widget.data.appVersion,
                  ),
                  child: const Text(
                    'Open source licenses',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Samsung One UI's iconic 4-dot blue & mint orbiting morph loader (video_1.mp4 01:18-01:19).
class _OneUiFourDotLoader extends StatefulWidget {
  final double size;

  const _OneUiFourDotLoader({this.size = 32});

  @override
  State<_OneUiFourDotLoader> createState() => _OneUiFourDotLoaderState();
}

class _OneUiFourDotLoaderState extends State<_OneUiFourDotLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const colors = [
      Color(0xFF4285F4), // Blue
      Color(0xFF3CC49B), // Mint
      Color(0xFF5B9CF6), // Sky Blue
      Color(0xFF2FB886), // Emerald
    ];

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        final angle = _ctrl.value * math.pi * 2;
        final breath = 0.65 + 0.35 * math.sin(_ctrl.value * math.pi * 2);
        final orbitR = (widget.size * 0.30) * breath;
        final dotR = widget.size * 0.14;

        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: List.generate(4, (i) {
              final theta = angle + (i * math.pi / 2);
              return Transform.translate(
                offset: Offset(
                  math.cos(theta) * orbitR,
                  math.sin(theta) * orbitR,
                ),
                child: Container(
                  width: dotR * 2,
                  height: dotR * 2,
                  decoration: BoxDecoration(
                    color: colors[i],
                    shape: BoxShape.circle,
                  ),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}

// =============================================================================
// ONE UI 9.0 FULL-SCREEN SEARCH OVERLAY (matches video_1.mp4 00:47 - 00:55)
// =============================================================================
class _OneUiSearchOverlay extends StatefulWidget {
  final List<_SettingsNavItem> allItems;
  final List<String> recentSearches;
  final VoidCallback onClearRecent;
  final ValueChanged<String> onRemoveRecent;
  final void Function(SettingsSection section, String query) onSelectSection;

  const _OneUiSearchOverlay({
    required this.allItems,
    required this.recentSearches,
    required this.onClearRecent,
    required this.onRemoveRecent,
    required this.onSelectSection,
  });

  @override
  State<_OneUiSearchOverlay> createState() => _OneUiSearchOverlayState();
}

class _OneUiSearchOverlayState extends State<_OneUiSearchOverlay> {
  final TextEditingController _ctrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF000000) : const Color(0xFFF5F5F8);
    final cardBg = isDark ? const Color(0xFF1C1C20) : Colors.white;
    final chipBg = isDark ? const Color(0xFF282830) : const Color(0xFFE6E6EC);
    final purple = isDark ? const Color(0xFFC4A2F8) : const Color(0xFF6B35A8);
    final textPrimary = isDark
        ? const Color(0xFFF6F6FA)
        : const Color(0xFF1A1A1E);
    final textMuted = isDark
        ? const Color(0xFF9C9CA8)
        : const Color(0xFF70707A);
    final safeTop = MediaQuery.paddingOf(context).top;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    final q = _query.trim().toLowerCase();
    final matches = q.isEmpty
        ? <_SettingsNavItem>[]
        : widget.allItems
              .where(
                (i) =>
                    i.title.toLowerCase().contains(q) ||
                    i.subtitle.toLowerCase().contains(q) ||
                    i.keywords.contains(q),
              )
              .toList();

    return Scaffold(
      backgroundColor: bg,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(8, safeTop + 8, 16, 4),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 19,
                    color: purple,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              children: [
                if (q.isEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
                    child: Text(
                      'Recently used settings',
                      style: TextStyle(
                        color: purple,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.allItems.map((item) {
                      return GestureDetector(
                        onTap: () =>
                            widget.onSelectSection(item.section, item.title),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            item.title,
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (widget.recentSearches.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Recent searches',
                                style: TextStyle(
                                  color: textMuted,
                                  fontSize: 13,
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  widget.onClearRecent();
                                  setState(() {});
                                },
                                child: Text(
                                  'Clear all',
                                  style: TextStyle(
                                    color: purple,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: widget.recentSearches.map((term) {
                              return Container(
                                padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                                decoration: BoxDecoration(
                                  color: chipBg,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    GestureDetector(
                                      onTap: () {
                                        _ctrl.text = term;
                                        setState(() => _query = term);
                                      },
                                      child: Text(
                                        term,
                                        style: TextStyle(
                                          color: textPrimary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    GestureDetector(
                                      onTap: () {
                                        widget.onRemoveRecent(term);
                                        setState(() {});
                                      },
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 15,
                                        color: textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ] else if (matches.isNotEmpty) ...[
                  _OneUiCardGroup(
                    backgroundColor: cardBg,
                    dividerColor: isDark
                        ? Colors.white10
                        : const Color(0xFFECECF0),
                    children: matches
                        .map(
                          (item) => _OneUiRow(
                            item: item,
                            textColor: textPrimary,
                            mutedColor: textMuted,
                            valueColor: purple,
                            onTap: () =>
                                widget.onSelectSection(item.section, _query),
                          ),
                        )
                        .toList(),
                  ),
                ] else ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 48),
                    child: Center(
                      child: Text(
                        'No settings found for "$_query"',
                        style: TextStyle(color: textMuted),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Bottom Search Pill docked above keyboard (matches video_1.mp4 00:47-00:55)
          Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, safeBottom + 12),
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      autofocus: true,
                      onChanged: (v) => setState(() => _query = v),
                      style: TextStyle(color: textPrimary, fontSize: 15.5),
                      decoration: InputDecoration(
                        hintText: 'Search',
                        hintStyle: TextStyle(color: textMuted, fontSize: 15.5),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  if (_query.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _ctrl.clear();
                        setState(() => _query = '');
                      },
                      child: Icon(Icons.close_rounded, size: 19, color: purple),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// SHARED SECTION CONTENT RENDERER
// =============================================================================
class _SectionContentBuilder extends StatefulWidget {
  final NeuroPlatformSkin skin;
  final SettingsSection section;
  final NeuroSettingsData data;
  final NeuroSettingsCallbacks callbacks;
  final List<Color> swatches;
  final ValueChanged<SettingsSection> onJumpSection;
  final bool hideDesktopHeader;

  const _SectionContentBuilder({
    required this.skin,
    required this.section,
    required this.data,
    required this.callbacks,
    required this.swatches,
    required this.onJumpSection,
    this.hideDesktopHeader = false,
  });

  @override
  State<_SectionContentBuilder> createState() => _SectionContentBuilderState();
}

class _SectionContentBuilderState extends State<_SectionContentBuilder> {
  final TextEditingController _feedbackCtrl = TextEditingController();
  String _feedbackCategory = 'Feature Idea';
  bool _sendingFeedback = false;
  String? _feedbackNotice;
  late bool _autoRecovery;
  late bool _haptics;
  late bool _keepAwake;

  @override
  void initState() {
    super.initState();
    _syncLocalPrefs();
  }

  @override
  void didUpdateWidget(covariant _SectionContentBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncLocalPrefs();
  }

  void _syncLocalPrefs() {
    _autoRecovery = widget.data.autoRecoveryBreak;
    _haptics = widget.data.hapticsEnabled;
    _keepAwake = widget.data.keepScreenAwake;
  }

  @override
  void dispose() {
    _feedbackCtrl.dispose();
    super.dispose();
  }

  bool get _isOneUi => widget.skin == NeuroPlatformSkin.oneUi;

  double get _cardRadius {
    switch (widget.skin) {
      case NeuroPlatformSkin.oneUi:
        return 26;
      case NeuroPlatformSkin.material3Expressive:
        return 22;
      case NeuroPlatformSkin.windowsFluent:
        return 8;
      case NeuroPlatformSkin.macOs:
        return 10;
    }
  }

  Color _cardColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (widget.skin) {
      case NeuroPlatformSkin.oneUi:
        return isDark ? const Color(0xFF1C1C20) : const Color(0xFFFFFFFF);
      case NeuroPlatformSkin.material3Expressive:
        return Theme.of(context).colorScheme.surfaceContainerLow;
      case NeuroPlatformSkin.windowsFluent:
        return isDark ? const Color(0xFF2B2B2E) : const Color(0xFFFFFFFF);
      case NeuroPlatformSkin.macOs:
        return isDark ? const Color(0xFF26262A) : const Color(0xFFFFFFFF);
    }
  }

  Widget _groupCard(BuildContext context, List<Widget> children) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFECECF0);
    final showBorder =
        widget.skin == NeuroPlatformSkin.windowsFluent ||
        widget.skin == NeuroPlatformSkin.macOs;

    return Container(
      decoration: BoxDecoration(
        color: _cardColor(context),
        borderRadius: BorderRadius.circular(_cardRadius),
        border: showBorder ? Border.all(color: dividerColor) : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_cardRadius),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < children.length; i++) ...[
              children[i],
              if (i < children.length - 1)
                Divider(
                  height: 0.6,
                  thickness: 0.6,
                  indent: 18,
                  endIndent: 18,
                  color: dividerColor,
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _switchRow({
    required BuildContext context,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    if (_isOneUi) {
      return _OneUiTapRow(
        onTap: onChanged == null ? null : () => onChanged(!value),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 12),
            OneUiSwitch(value: value, onChanged: onChanged),
          ],
        ),
      );
    }

    return SwitchListTile(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle),
      value: value,
      activeThumbColor: widget.data.accentColor,
      onChanged: onChanged,
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).textTheme.bodySmall?.color
              ?.withValues(alpha: 0.72),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final header = widget.hideDesktopHeader
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Text(
              _desktopHeading(widget.section),
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.4,
              ),
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        if (widget.section == SettingsSection.appearance)
          _buildAppearance(context),
        if (widget.section == SettingsSection.account) _buildAccount(context),
        if (widget.section == SettingsSection.focusStudio)
          _buildFocusStudio(context),
        if (widget.section == SettingsSection.feedback) _buildFeedback(context),
        if (widget.section == SettingsSection.about ||
            widget.section == SettingsSection.updates)
          const _DesktopFluentAboutPane(),
      ],
    );
  }

  String _desktopHeading(SettingsSection s) {
    switch (s) {
      case SettingsSection.account:
        return 'Account & Sync';
      case SettingsSection.appearance:
        return 'Appearance';
      case SettingsSection.focusStudio:
        return 'Focus & Study Studio';
      case SettingsSection.feedback:
        return 'Contact & Feedback';
      case SettingsSection.updates:
      case SettingsSection.about:
        return 'About NeuroTrack';
    }
  }

  Widget _buildAppearance(BuildContext context) {
    final d = widget.data;
    final cb = widget.callbacks;
    final accent = _isOneUi
        ? (Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFFC4A2F8)
              : const Color(0xFF6B35A8))
        : d.accentColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel('Theme'),
        _groupCard(context, [
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                _TriTile(
                  icon: Icons.auto_awesome_outlined,
                  label: 'System',
                  selected: d.themeMode == ThemeMode.system,
                  accent: accent,
                  onTap: () => cb.onThemeModeChanged(ThemeMode.system),
                ),
                _TriTile(
                  icon: Icons.light_mode_outlined,
                  label: 'Light',
                  selected: d.themeMode == ThemeMode.light,
                  accent: accent,
                  onTap: () => cb.onThemeModeChanged(ThemeMode.light),
                ),
                _TriTile(
                  icon: Icons.dark_mode_outlined,
                  label: 'Dark',
                  selected: d.themeMode == ThemeMode.dark,
                  accent: accent,
                  onTap: () => cb.onThemeModeChanged(ThemeMode.dark),
                ),
              ],
            ),
          ),
        ]),

        _sectionLabel('Color & Surface'),
        _groupCard(context, [
          _switchRow(
            context: context,
            title: 'Sync device palette',
            subtitle: 'Matches your wallpaper & system colors',
            value: d.syncDevicePalette,
            onChanged: cb.onSyncDevicePaletteChanged,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Custom accent color',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: widget.swatches.map((color) {
                    final selected =
                        color.toARGB32() == d.accentColor.toARGB32();
                    return GestureDetector(
                      onTap: () => cb.onAccentColorChanged(color),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white
                                      : const Color(0xFF1A1A1E),
                                  width: 2.5,
                                )
                              : null,
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          _switchRow(
            context: context,
            title: 'Frosted floating pill',
            subtitle: 'Soft blur as cards pass underneath',
            value: d.frostedFloatingPill,
            onChanged: cb.onFrostedPillChanged,
          ),
        ]),

        _sectionLabel('Text size'),
        _groupCard(context, [
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                _TriTile(
                  glyphText: 'A-',
                  label: 'Compact',
                  selected: d.textSizeIndex == 0,
                  accent: accent,
                  onTap: () => cb.onTextSizeChanged(0),
                ),
                _TriTile(
                  glyphText: 'Tt',
                  label: 'Default',
                  selected: d.textSizeIndex == 1,
                  accent: accent,
                  onTap: () => cb.onTextSizeChanged(1),
                ),
                _TriTile(
                  glyphText: 'A+',
                  label: 'Large',
                  selected: d.textSizeIndex == 2,
                  accent: accent,
                  onTap: () => cb.onTextSizeChanged(2),
                ),
              ],
            ),
          ),
        ]),

        _sectionLabel('Color harmony'),
        _groupCard(context, [
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                _TriTile(
                  icon: Icons.auto_awesome_outlined,
                  label: 'Native',
                  selected: d.colorHarmonyIndex == 0,
                  accent: accent,
                  onTap: () => cb.onColorHarmonyChanged(0),
                ),
                _TriTile(
                  icon: Icons.bolt_rounded,
                  label: 'Vibrant',
                  selected: d.colorHarmonyIndex == 1,
                  accent: accent,
                  onTap: () => cb.onColorHarmonyChanged(1),
                ),
                _TriTile(
                  icon: Icons.palette_outlined,
                  label: 'Expressive',
                  selected: d.colorHarmonyIndex == 2,
                  accent: accent,
                  onTap: () => cb.onColorHarmonyChanged(2),
                ),
              ],
            ),
          ),
        ]),
      ],
    );
  }

  Widget _buildAccount(BuildContext context) {
    final d = widget.data;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _groupCard(context, [
          ListTile(
            leading: _AccountAvatar(
              url: d.avatarUrl,
              initials: d.avatarInitials ?? d.userName,
              radius: 20,
              backgroundColor: isDark
                  ? const Color(0xFF303238)
                  : const Color(0xFFE7E9EF),
              foregroundColor: const Color(0xFF2979FF),
            ),
            title: const Text(
              'Profile & Identity',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text('${d.userName} \u2022 NeuroSuite ID'),
          ),
          ListTile(
            leading: const _BadgeIcon(
              icon: Icons.cloud_done_outlined,
              color: Color(0xFF29B864),
            ),
            title: Text(
              d.isGoogleSignedIn
                  ? 'Signed in with Google'
                  : d.isSignedIn
                      ? 'Cloud Sync Status'
                      : 'Sign in to Sync',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text(
              d.isGoogleSignedIn && d.accountEmail.isNotEmpty
                  ? d.accountEmail
                  : d.accountSubtitle,
            ),
            trailing: TextButton(
              onPressed: d.isSignedIn
                  ? (d.syncButtonLabel == 'Sync now'
                      ? widget.callbacks.onSyncNow
                      : null)
                  : widget.callbacks.onSignOutOrIn,
              child: Text(d.isSignedIn ? d.syncButtonLabel : 'Sign in'),
            ),
          ),
        ]),
        _sectionLabel('Apps and features'),
        _groupCard(context, const [
          ListTile(
            leading: _BadgeIcon(
              icon: Icons.public_rounded,
              color: Color(0xFF6E56CF),
            ),
            title: Text(
              'Neurocontroller Browser',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text('Shares focus blocks & Study Lens history'),
          ),
          ListTile(
            leading: _BadgeIcon(
              icon: Icons.timer_outlined,
              color: Color(0xFF00ACC1),
            ),
            title: Text(
              'NeuroTrack Workstation',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text('Desktop & Android focus companion'),
          ),
        ]),
        const SizedBox(height: 22),
        Center(
          child: SizedBox(
            height: 44,
            width: 210,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: isDark
                    ? const Color(0xFF2B2B32)
                    : const Color(0xFFE5E5EA),
                foregroundColor: isDark
                    ? Colors.white
                    : const Color(0xFF1A1A1E),
                shape: const StadiumBorder(),
                elevation: 0,
              ),
              onPressed: widget.callbacks.onSignOutOrIn,
              child: Text(
                d.isSignedIn ? 'Sign out' : 'Sign in',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFocusStudio(BuildContext context) {
    final cb = widget.callbacks;

    return _groupCard(context, [
      _switchRow(
        context: context,
        title: 'Auto-suggest recovery break',
        subtitle: 'Prompt a short reset after each completed focus block',
        value: _autoRecovery,
        onChanged: (v) {
          setState(() => _autoRecovery = v);
          cb.onAutoRecoveryChanged?.call(v);
        },
      ),
      _switchRow(
        context: context,
        title: 'Tactile haptics',
        subtitle: 'Subtle vibration on primary timer controls',
        value: _haptics,
        onChanged: (v) {
          setState(() => _haptics = v);
          cb.onHapticsChanged?.call(v);
        },
      ),
      _switchRow(
        context: context,
        title: 'Keep screen awake during timer',
        subtitle: 'Prevents display sleep while a Focus Block is active',
        value: _keepAwake,
        onChanged: (v) {
          setState(() => _keepAwake = v);
          cb.onKeepAwakeChanged?.call(v);
        },
      ),
    ]);
  }

  Widget _buildFeedback(BuildContext context) {
    final accent = _isOneUi
        ? (Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFFB58FF5)
              : const Color(0xFF6B35A8))
        : widget.data.accentColor;
    final categories = [
      'Feature Idea',
      'UI / One UI Bug',
      'Sync Issue',
      'Other',
    ];

    return _groupCard(context, [
      Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Category',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories.map((cat) {
                final selected = _feedbackCategory == cat;
                return ChoiceChip(
                  label: Text(cat),
                  selected: selected,
                  selectedColor: accent.withValues(alpha: 0.22),
                  onSelected: (_) => setState(() => _feedbackCategory = cat),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _feedbackCtrl,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: 'Tell us what felt great or what needs work in NeuroTrack 2.0...',
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (_feedbackNotice != null) ...[
              const SizedBox(height: 10),
              Text(
                _feedbackNotice!,
                style: TextStyle(
                  color: accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                ),
                onPressed: _sendingFeedback
                    ? null
                    : () async {
                        final msg = _feedbackCtrl.text.trim();
                        if (msg.isEmpty) {
                          setState(
                            () => _feedbackNotice = 'Write a quick note first.',
                          );
                          return;
                        }
                        setState(() {
                          _sendingFeedback = true;
                          _feedbackNotice = null;
                        });
                        if (widget.callbacks.onSubmitFeedback != null) {
                          await widget.callbacks.onSubmitFeedback!(
                            _feedbackCategory,
                            msg,
                          );
                        }
                        if (!mounted) return;
                        _feedbackCtrl.clear();
                        setState(() {
                          _sendingFeedback = false;
                          _feedbackNotice = 'Feedback recorded — thank you!';
                        });
                      },
                child: Text(
                  _sendingFeedback ? 'Sending...' : 'Submit feedback',
                ),
              ),
            ),
          ],
        ),
      ),
    ]);
  }
}

// =============================================================================
// ONE UI PRIMITIVES
// =============================================================================
class _OneUiFloatingBackPill extends StatelessWidget {
  final double glassFactor;
  final Color iconColor;
  final VoidCallback onTap;

  const _OneUiFloatingBackPill({
    required this.glassFactor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final f = glassFactor.clamp(0.0, 1.0);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: f > 0.05
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: (isDark ? 0.42 : 0.10) * f,
                    ),
                    blurRadius: 14 * f,
                    offset: Offset(0, 4 * f),
                  ),
                ]
              : null,
        ),
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18 * f, sigmaY: 18 * f),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (isDark ? const Color(0xFF24242B) : Colors.white)
                    .withValues(alpha: (isDark ? 0.86 : 0.90) * f),
                border: f > 0.05
                    ? Border.all(
                        color: (isDark ? Colors.white : Colors.black)
                            .withValues(alpha: (isDark ? 0.12 : 0.06) * f),
                      )
                    : null,
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 18,
                color: iconColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Flat One UI press highlight (no harsh circular Material splash).
class _OneUiTapRow extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  const _OneUiTapRow({required this.child, this.onTap, required this.padding});

  @override
  State<_OneUiTapRow> createState() => _OneUiTapRowState();
}

class _OneUiTapRowState extends State<_OneUiTapRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null
          ? null
          : (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _pressed = false);
              widget.onTap?.call();
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        color: _pressed
            ? (isDark
                  ? Colors.white.withValues(alpha: 0.07)
                  : Colors.black.withValues(alpha: 0.05))
            : Colors.transparent,
        padding: widget.padding,
        child: widget.child,
      ),
    );
  }
}

class _SettingsNavItem {
  final SettingsSection section;
  final String title;
  final String subtitle;
  final bool valueHighlight;
  final IconData icon;
  final Color badgeColor;
  final String keywords;

  const _SettingsNavItem({
    required this.section,
    required this.title,
    required this.subtitle,
    this.valueHighlight = false,
    required this.icon,
    required this.badgeColor,
    required this.keywords,
  });
}

class _OneUiCardGroup extends StatelessWidget {
  final Color backgroundColor;
  final Color dividerColor;
  final List<Widget> children;

  const _OneUiCardGroup({
    required this.backgroundColor,
    required this.dividerColor,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(26),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < children.length; i++) ...[
              children[i],
              if (i < children.length - 1)
                Divider(
                  height: 0.6,
                  thickness: 0.6,
                  indent: 62,
                  endIndent: 20,
                  color: dividerColor,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OneUiRow extends StatelessWidget {
  final _SettingsNavItem item;
  final Color textColor;
  final Color mutedColor;
  final Color valueColor;
  final VoidCallback onTap;

  const _OneUiRow({
    required this.item,
    required this.textColor,
    required this.mutedColor,
    required this.valueColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _OneUiTapRow(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          _BadgeIcon(icon: item.icon, color: item.badgeColor),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  style: TextStyle(
                    color: item.valueHighlight
                        ? valueColor.withValues(alpha: 0.85)
                        : mutedColor,
                    fontSize: 12.5,
                    fontWeight: item.valueHighlight
                        ? FontWeight.w500
                        : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeIcon extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _BadgeIcon({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(icon, size: 17, color: Colors.white),
    );
  }
}

class _M3ERowData {
  final String title;
  final String subtitle;
  final Widget leading;
  final VoidCallback onTap;

  const _M3ERowData({
    required this.title,
    required this.subtitle,
    required this.leading,
    required this.onTap,
  });
}

class _M3ESegmentedGroup extends StatelessWidget {
  final List<_M3ERowData> items;

  const _M3ESegmentedGroup({required this.items});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: List.generate(items.length, (i) {
        final isFirst = i == 0;
        final isLast = i == items.length - 1;
        final radius = BorderRadius.vertical(
          top: Radius.circular(isFirst ? 24 : 4),
          bottom: Radius.circular(isLast ? 24 : 4),
        );
        final item = items[i];
        return Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : 2.5),
          child: Material(
            color: cs.surfaceContainerLow,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: item.onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    item.leading,
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.subtitle,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _TriTile extends StatelessWidget {
  final IconData? icon;
  final String? glyphText;
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _TriTile({
    this.icon,
    this.glyphText,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null)
                Icon(icon, size: 22, color: selected ? accent : null)
              else if (glyphText != null)
                Text(
                  glyphText!,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: selected ? accent : null,
                  ),
                ),
              const SizedBox(height: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? accent.withValues(alpha: 0.20)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? accent : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  final String label;
  final String value;

  const _SpecRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(
            value,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _DesktopFluentAboutPane extends StatefulWidget {
  const _DesktopFluentAboutPane();

  @override
  State<_DesktopFluentAboutPane> createState() =>
      _DesktopFluentAboutPaneState();
}

class _DesktopFluentAboutPaneState extends State<_DesktopFluentAboutPane> {
  final _updater = NeuroUpdaterService();

  bool _checking = false;
  bool _downloading = false;
  double _progress = 0.0;
  String _currentVersion = '2.0.0';
  String _statusText = 'Check for the latest Windows release.';
  NeuroReleaseInfo? _release;

  @override
  void initState() {
    super.initState();
    _loadCurrentVersion();
  }

  Future<void> _loadCurrentVersion() async {
    final pkg = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() => _currentVersion = pkg.version);
  }

  Future<void> _checkUpdates() async {
    setState(() {
      _checking = true;
      _statusText = 'Checking Cloudflare edge for updates...';
    });
    try {
      final info = await _updater.checkForUpdate();
      if (!mounted) return;
      setState(() {
        _release = info;
        _currentVersion = info.currentVersion;
        _statusText = info.hasUpdate
            ? 'NeuroTrack v${info.latestVersion} is ready to install.'
            : 'You are on the latest version (v${info.currentVersion}).';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _statusText = 'Update check failed: $e');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _installUpdate() async {
    final url = _release?.downloadUrl;
    if (url == null) return;
    setState(() {
      _downloading = true;
      _progress = 0.0;
      _statusText = 'Downloading NeuroTrack v${_release!.latestVersion}...';
    });
    try {
      final result = await _updater.downloadAndInstall(
        url,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _statusText = result == 'launched_windows'
            ? 'Launching installer - NeuroTrack will restart automatically...'
            : 'Update downloaded to your temp folder.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _statusText = 'Download failed: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF272727) : Colors.white;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.08);
    final mutedText = cs.onSurfaceVariant;
    final hasUpdate = _release?.hasUpdate == true;

    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: cs.primary.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Icon(
                          Icons.hourglass_bottom_rounded,
                          color: cs.primary,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'NeuroTrack',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: cs.primary.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    'v$_currentVersion',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: cs.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _statusText,
                              style: TextStyle(fontSize: 13, color: mutedText),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      if (hasUpdate && !_downloading)
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          onPressed: _installUpdate,
                          icon: const Icon(Icons.download_rounded, size: 18),
                          label: Text('Update to v${_release!.latestVersion}'),
                        )
                      else
                        FilledButton(
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          onPressed: (_checking || _downloading)
                              ? null
                              : _checkUpdates,
                          child: _checking
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  _downloading
                                      ? 'Downloading ${(_progress * 100).round()}%'
                                      : 'Check for updates',
                                ),
                        ),
                    ],
                  ),
                  if (_downloading) ...[
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: _progress > 0 ? _progress : null,
                        minHeight: 5,
                      ),
                    ),
                  ],
                  if (hasUpdate &&
                      (_release?.notes.trim().isNotEmpty ?? false)) ...[
                    const SizedBox(height: 14),
                    Divider(height: 1, color: borderColor),
                    const SizedBox(height: 12),
                    Text(
                      "What's new in v${_release!.latestVersion}",
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _release!.notes.trim(),
                      maxLines: 6,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: mutedText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                children: [
                  _FluentInfoRow(
                    icon: Icons.desktop_windows_rounded,
                    title: 'Platform',
                    trailingText: 'Windows x64 - Flutter Desktop',
                  ),
                  Divider(height: 1, color: borderColor),
                  _FluentInfoRow(
                    icon: Icons.cloud_done_outlined,
                    title: 'Update & Sync Edge',
                    trailingText: 'Cloudflare Workers + D1',
                  ),
                  Divider(height: 1, color: borderColor),
                  ListTile(
                    dense: true,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(8),
                      ),
                    ),
                    leading: Icon(
                      Icons.description_outlined,
                      size: 18,
                      color: mutedText,
                    ),
                    title: const Text(
                      'Open source licenses',
                      style: TextStyle(fontSize: 13.5),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: mutedText,
                    ),
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: 'NeuroTrack',
                      applicationVersion: 'v$_currentVersion',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FluentInfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String trailingText;

  const _FluentInfoRow({
    required this.icon,
    required this.title,
    required this.trailingText,
  });

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Icon(icon, size: 18, color: muted),
          const SizedBox(width: 14),
          Text(title, style: const TextStyle(fontSize: 13.5)),
          const Spacer(),
          Text(trailingText, style: TextStyle(fontSize: 13, color: muted)),
        ],
      ),
    );
  }
}
