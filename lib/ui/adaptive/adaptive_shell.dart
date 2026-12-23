import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import '../../theme/platform_tokens.dart';
import '../one_ui_85_kit.dart';

class NeuroNavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const NeuroNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

class AdaptiveShell extends StatelessWidget {
  final List<NeuroNavItem> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget? statusPill;
  final List<Widget> headerActions;
  final bool reserveBottomDockSpace;
  final ScrollController oneUiScrollController;
  final Widget body;

  const AdaptiveShell({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.statusPill,
    this.headerActions = const [],
    this.reserveBottomDockSpace = false,
    required this.oneUiScrollController,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = PlatformTokens.of(context);
    final activeTitle = destinations[selectedIndex].label;

    if (tokens.isMacOS) {
      return _buildMacOsLiquidGlassShell(tokens, activeTitle);
    }

    if (!tokens.isAndroid) {
      return _buildWindowsFluentShell(tokens, activeTitle);
    }

    final mq = MediaQuery.of(context);
    final keyboardOpen = mq.viewInsets.bottom > 0;
    final sysBottom = mq.padding.bottom;
    final topPad = mq.padding.top;

    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: tokens.isDark
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      systemNavigationBarIconBrightness: tokens.isDark
          ? Brightness.light
          : Brightness.dark,
    );

    final double bottomClearance = (!keyboardOpen && reserveBottomDockSpace)
        ? sysBottom + (tokens.isOneUi ? 88.0 : 92.0)
        : 0.0;

    // -------------------------------------------------------------------------
    // SAMSUNG OEMs — One UI 8.5 floating shell
    // -------------------------------------------------------------------------
    if (tokens.isOneUi) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlayStyle,
        child: OneUi85Scaffold(
          title: activeTitle,
          leadingStatusChip: statusPill,
          topActions: headerActions,
          showExpandedHeader: selectedIndex != 2,
          scrollController: oneUiScrollController,
          body: body,
          bottomNav: keyboardOpen
              ? const SizedBox.shrink()
              : OneUi85FloatingNavBar(
                  currentIndex: selectedIndex,
                  icons: destinations.map((item) => item.icon).toList(),
                  activeIcons: destinations
                      .map((item) => item.activeIcon)
                      .toList(),
                  onChanged: (index) {
                    if (oneUiScrollController.hasClients) {
                      oneUiScrollController.jumpTo(0);
                    }
                    onDestinationSelected(index);
                  },
                ),
        ),
      );
    }

    // -------------------------------------------------------------------------
    // NON-SAMSUNG ANDROID — Material 3 Expressive (Light & Dark)
    // -------------------------------------------------------------------------
    const double m3ToolbarH = 58.0;
    final double m3ExpandedH = keyboardOpen || selectedIndex == 2
        ? m3ToolbarH
        : 114.0;
    final double m3DockWidth = (mq.size.width - 32)
        .clamp(0.0, 380.0)
        .toDouble();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        backgroundColor: tokens.canvas,
        extendBody: !keyboardOpen,
        resizeToAvoidBottomInset: true,
        body: NestedScrollView(
          physics: tokens.scrollPhysics,
          headerSliverBuilder: (context, _) => [
            SliverAppBar(
              pinned: true,
              automaticallyImplyLeading: false,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              toolbarHeight: m3ToolbarH,
              collapsedHeight: m3ToolbarH,
              expandedHeight: m3ExpandedH,
              flexibleSpace: LayoutBuilder(
                builder: (context, constraints) {
                  final minExtent = topPad + m3ToolbarH;
                  final maxExtent = topPad + m3ExpandedH;
                  final t = maxExtent <= minExtent
                      ? 1.0
                      : ((maxExtent - constraints.biggest.height) /
                                (maxExtent - minExtent))
                            .clamp(0.0, 1.0);

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: Color.lerp(tokens.canvas, tokens.surface, t),
                          border: t > 0.75
                              ? Border(
                                  bottom: BorderSide(
                                    color: tokens.borderColor,
                                    width: 0.6,
                                  ),
                                )
                              : null,
                        ),
                      ),
                      Positioned(
                        top: topPad,
                        left: 18,
                        right: 14,
                        height: m3ToolbarH,
                        child: Row(
                          children: [
                            Expanded(
                              child: Stack(
                                alignment: Alignment.centerLeft,
                                children: [
                                  if (statusPill != null &&
                                      !keyboardOpen &&
                                      t < 0.6)
                                    Opacity(
                                      opacity: (1.0 - t * 1.9).clamp(0.0, 1.0),
                                      child: statusPill!,
                                    ),
                                  if (t > 0.35 || keyboardOpen)
                                    Opacity(
                                      opacity: keyboardOpen
                                          ? 1.0
                                          : ((t - 0.35) / 0.65).clamp(0.0, 1.0),
                                      child: Text(
                                        activeTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.3,
                                          color: tokens.textPrimary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            ...headerActions,
                          ],
                        ),
                      ),
                      if (!keyboardOpen && t < 0.85)
                        Positioned(
                          left: 20,
                          right: 20,
                          bottom: 10,
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: (1.0 - t * 1.45).clamp(0.0, 1.0),
                              child: Transform.scale(
                                scale: 1.0 - (0.12 * t),
                                alignment: Alignment.bottomLeft,
                                child: Text(
                                  activeTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.6,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
          body: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: Padding(
              padding: EdgeInsets.only(
                bottom: keyboardOpen
                    ? 0
                    : (reserveBottomDockSpace ? bottomClearance : 0),
              ),
              child: body,
            ),
          ),
        ),
        bottomNavigationBar: keyboardOpen
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    heightFactor: 1.0,
                    child: SizedBox(
                      width: m3DockWidth,
                      child: _M3ExpressiveFloatingDock(
                        destinations: destinations,
                        selectedIndex: selectedIndex,
                        onSelected: onDestinationSelected,
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  // ===========================================================================
  // WINDOWS 11 FLUENT DESIGN 2 — Mica Rail + 3px Accent Pill + Rounded Pane
  // ===========================================================================
  Widget _buildWindowsFluentShell(PlatformTokens tokens, String activeTitle) {
    return Scaffold(
      backgroundColor: tokens.sidebarBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Subtle Windows 11 Mica tint glow in the top-left corner
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.95, -0.95),
                  radius: 1.35,
                  colors: [
                    tokens.meshOrb1.withValues(
                      alpha: tokens.isDark ? 0.35 : 0.70,
                    ),
                    tokens.sidebarBg,
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              // Fluent 2 Navigation Pane
              SizedBox(
                width: 236,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Brand Identity Row (like Windows Settings profile header)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 2, 8, 16),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: tokens.accent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.hourglass_top_rounded,
                                size: 19,
                                color: tokens.accent.computeLuminance() > 0.5
                                    ? const Color(0xFF0A0D12)
                                    : Colors.white,
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'NeuroTrack',
                                    style: TextStyle(
                                      fontFamily: tokens.displayFontFamily,
                                      fontFamilyFallback: tokens.fontFallback,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'Focus Workstation',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: tokens.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (int i = 0; i < destinations.length; i++)
                        _WindowsFluentNavTile(
                          item: destinations[i],
                          selected: i == selectedIndex,
                          tokens: tokens,
                          onTap: () => onDestinationSelected(i),
                        ),
                      const Spacer(),
                      ?statusPill,
                    ],
                  ),
                ),
              ),

              // Elevated Rounded Content Pane (exact Windows 11 Settings geometry)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    decoration: BoxDecoration(
                      color: tokens.contentPaneBg,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(10),
                      ),
                      border: Border(
                        top: BorderSide(color: tokens.borderColor, width: 0.9),
                        left: BorderSide(color: tokens.borderColor, width: 0.9),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        Container(
                          height: 60,
                          padding: const EdgeInsets.fromLTRB(24, 12, 18, 6),
                          child: Row(
                            children: [
                              Text(
                                activeTitle,
                                style: TextStyle(
                                  fontFamily: tokens.displayFontFamily,
                                  fontFamilyFallback: tokens.fontFallback,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.4,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              const Spacer(),
                              ...headerActions.map(
                                (w) => Padding(
                                  padding: const EdgeInsets.only(left: 6),
                                  child: w,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(child: body),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // macOS LIQUID GLASS — Frosted Sidebar + Traffic-Light Inset + Pill Toolbar
  // ===========================================================================
  Widget _buildMacOsLiquidGlassShell(
    PlatformTokens tokens,
    String activeTitle,
  ) {
    return Scaffold(
      backgroundColor: tokens.canvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Subtle ambient vibrancy behind the macOS translucent sidebar
          IgnorePointer(
            child: Stack(
              children: [
                Positioned(
                  top: -90,
                  left: -70,
                  width: 340,
                  height: 340,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          tokens.meshOrb1.withValues(
                            alpha: tokens.isDark ? 0.42 : 0.65,
                          ),
                          tokens.meshOrb1.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -100,
                  left: -40,
                  width: 300,
                  height: 300,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          tokens.meshOrb3.withValues(
                            alpha: tokens.isDark ? 0.35 : 0.55,
                          ),
                          tokens.meshOrb3.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Row(
            children: [
              // Translucent macOS Liquid Glass Sidebar
              ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                  child: Container(
                    width: 230,
                    decoration: BoxDecoration(
                      color: tokens.sidebarBg,
                      border: Border(
                        right: BorderSide(
                          color: tokens.borderColor,
                          width: 0.8,
                        ),
                      ),
                    ),
                    // Top 46px clearance leaves clean room for native macOS traffic lights
                    padding: const EdgeInsets.fromLTRB(12, 46, 12, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                          child: Text(
                            'WORKSPACE',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                              color: tokens.textSecondary.withValues(
                                alpha: 0.85,
                              ),
                            ),
                          ),
                        ),
                        for (int i = 0; i < destinations.length; i++)
                          _MacOsSidebarTile(
                            item: destinations[i],
                            selected: i == selectedIndex,
                            tokens: tokens,
                            onTap: () => onDestinationSelected(i),
                          ),
                        const Spacer(),
                        if (statusPill != null) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                            child: Text(
                              'CLOUD SYNC',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: tokens.textSecondary.withValues(
                                  alpha: 0.85,
                                ),
                              ),
                            ),
                          ),
                          statusPill!,
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // Main Content Canvas + Floating Liquid Glass Toolbar
              Expanded(
                child: Container(
                  color: tokens.contentPaneBg,
                  child: Column(
                    children: [
                      Container(
                        height: 58,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: tokens.borderColor.withValues(alpha: 0.65),
                              width: 0.7,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              activeTitle,
                              style: TextStyle(
                                fontFamily: tokens.displayFontFamily,
                                fontFamilyFallback: tokens.fontFallback,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.4,
                                color: tokens.textPrimary,
                              ),
                            ),
                            const Spacer(),
                            if (headerActions.isNotEmpty)
                              _MacOsLiquidGlassToolbarPill(
                                tokens: tokens,
                                actions: headerActions,
                              ),
                          ],
                        ),
                      ),
                      Expanded(child: body),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// WINDOWS 11 FLUENT 2 NAVIGATION TILE (WITH 3PX VERTICAL ACCENT INDICATOR)
// =============================================================================
class _WindowsFluentNavTile extends StatefulWidget {
  final NeuroNavItem item;
  final bool selected;
  final PlatformTokens tokens;
  final VoidCallback onTap;

  const _WindowsFluentNavTile({
    required this.item,
    required this.selected,
    required this.tokens,
    required this.onTap,
  });

  @override
  State<_WindowsFluentNavTile> createState() => _WindowsFluentNavTileState();
}

class _WindowsFluentNavTileState extends State<_WindowsFluentNavTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final fillColor = widget.selected
        ? (t.isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.055))
        : (_hovered
              ? (t.isDark
                    ? Colors.white.withValues(alpha: 0.045)
                    : Colors.black.withValues(alpha: 0.032))
              : Colors.transparent);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          height: 40,
          margin: const EdgeInsets.only(bottom: 3),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              // Signature Windows 11 3px vertical accent indicator pill
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: 3,
                height: widget.selected ? 18 : 0,
                margin: const EdgeInsets.only(left: 2, right: 10),
                decoration: BoxDecoration(
                  color: t.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Icon(
                widget.selected ? widget.item.activeIcon : widget.item.icon,
                size: 18,
                color: widget.selected ? t.accent : t.textSecondary,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  widget.item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: widget.selected
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: widget.selected ? t.textPrimary : t.textSecondary,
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

// =============================================================================
// macOS LIQUID GLASS SIDEBAR TILE & FLOATING TOOLBAR CAPSULE
// =============================================================================
class _MacOsSidebarTile extends StatefulWidget {
  final NeuroNavItem item;
  final bool selected;
  final PlatformTokens tokens;
  final VoidCallback onTap;

  const _MacOsSidebarTile({
    required this.item,
    required this.selected,
    required this.tokens,
    required this.onTap,
  });

  @override
  State<_MacOsSidebarTile> createState() => _MacOsSidebarTileState();
}

class _MacOsSidebarTileState extends State<_MacOsSidebarTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final fill = widget.selected
        ? (t.isDark
              ? Colors.white.withValues(alpha: 0.13)
              : Colors.black.withValues(alpha: 0.08))
        : (_hovered
              ? (t.isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.black.withValues(alpha: 0.04))
              : Colors.transparent);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 36,
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(10),
            border: widget.selected && t.isDark
                ? Border.all(
                    color: Colors.white.withValues(alpha: 0.09),
                    width: 0.7,
                  )
                : null,
          ),
          child: Row(
            children: [
              Icon(
                widget.selected ? widget.item.activeIcon : widget.item.icon,
                size: 17,
                color: widget.selected ? t.accent : t.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: widget.selected
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: t.textPrimary,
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

class _MacOsLiquidGlassToolbarPill extends StatelessWidget {
  final PlatformTokens tokens;
  final List<Widget> actions;

  const _MacOsLiquidGlassToolbarPill({
    required this.tokens,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: tokens.isDark ? 0.28 : 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: tokens.glassFill,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: tokens.glassBorder, width: 0.9),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: actions),
          ),
        ),
      ),
    );
  }
}

class _M3ExpressiveFloatingDock extends StatelessWidget {
  final List<NeuroNavItem> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _M3ExpressiveFloatingDock({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = PlatformTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final useBlur = PlatformTokens.appearanceNotifier.value.frostedPillBlur;
    final dockSurface = useBlur
        ? (tokens.isDark
              ? scheme.surfaceContainerHigh.withValues(alpha: 0.86)
              : scheme.surfaceContainerLow.withValues(alpha: 0.90))
        : (tokens.isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLow);

    final navBar = M3ENavigationBar(
      destinations: [
        for (final item in destinations)
          M3ENavigationBarDestination(
            icon: Icon(item.icon),
            selectedIcon: Icon(item.activeIcon),
            label: item.label,
          ),
      ],
      selectedIndex: selectedIndex,
      onDestinationSelected: onSelected,
      labelBehavior: M3ENavBarLabelBehavior.onlySelected,
      autoLayout: false,
      layout: M3ENavBarLayout.compact,
      size: M3ENavBarSize.small,
      shapeFamily: M3ENavBarShapeFamily.round,
      density: M3ENavBarDensity.compact,
      backgroundColor: dockSurface,
      elevation: 0,
      indicatorColor: scheme.secondaryContainer,
      safeArea: false,
      semanticLabel: 'Primary navigation',
    );
    const dockRadius = BorderRadius.all(Radius.circular(32));

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: dockRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: tokens.isDark ? 0.42 : 0.14),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: dockRadius,
        child: useBlur
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: navBar,
              )
            : navBar,
      ),
    );
  }
}
