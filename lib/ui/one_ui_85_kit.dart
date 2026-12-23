import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Backwards-compatible static tokens (use OneUi85Palette.of(context) for Light/Dark).
class OneUi85Tokens {
  static const Color oledBlack = Color(0xFF000000);
  static const Color ambientViolet = Color(0xFF5A249E);
  static const Color lavenderPrimary = Color(0xFFC4A2F8);
  static const Color lavenderAccent = Color(0xFFB58FF5);
  static const Color needleViolet = Color(0xFF9E7DF0);

  static const Color glassFill = Color(0xBD202026);
  static const Color glassFillStrong = Color(0xCC24242B);
  static const Color cardSurface = Color(0xBF222227);
  static const Color activeCapsule = Color(0x1FFFFFFF);

  static const Color textPrimary = Color(0xFFF6F6FA);
  static const Color textSecondary = Color(0xFFA0A0AE);
  static const Color hairline = Color(0x14FFFFFF);

  static const Curve springGlide = Cubic(0.22, 1.0, 0.36, 1.0);
  static const double navPillWidth = 256;
  static const double navPillHeight = 56;
  static const double cardRadius = 26;
}

/// Brightness-aware One UI 8.5 / 9.0 palette (Light & OLED Dark).
class OneUi85Palette {
  final bool isDark;
  final Color scaffoldBg;
  final Color scrimBg;
  final Color expandedTitle;
  final Color primaryAccent;
  final Color primaryButtonTop;
  final Color primaryButtonBottom;
  final Color needleColor;
  final Color glassFill;
  final Color glassFillStrong;
  final Color cardSurface;
  final Color cardBorder;
  final Color activeCapsule;
  final Color navActiveIcon;
  final Color navInactiveIcon;
  final Color textPrimary;
  final Color textSecondary;
  final Color hairline;
  final Color dialTop;
  final Color dialBottom;
  final Color majorTick;
  final Color minorTick;
  final Color presetFill;
  final Color presetBorder;
  final Color shadowColor;

  const OneUi85Palette({
    required this.isDark,
    required this.scaffoldBg,
    required this.scrimBg,
    required this.expandedTitle,
    required this.primaryAccent,
    required this.primaryButtonTop,
    required this.primaryButtonBottom,
    required this.needleColor,
    required this.glassFill,
    required this.glassFillStrong,
    required this.cardSurface,
    required this.cardBorder,
    required this.activeCapsule,
    required this.navActiveIcon,
    required this.navInactiveIcon,
    required this.textPrimary,
    required this.textSecondary,
    required this.hairline,
    required this.dialTop,
    required this.dialBottom,
    required this.majorTick,
    required this.minorTick,
    required this.presetFill,
    required this.presetBorder,
    required this.shadowColor,
  });

  static const OneUi85Palette dark = OneUi85Palette(
    isDark: true,
    scaffoldBg: Color(0xFF000000),
    scrimBg: Color(0xFF000000),
    expandedTitle: Color(0xFFC4A2F8),
    primaryAccent: Color(0xFFC4A2F8),
    primaryButtonTop: Color(0xFFCBB0FB),
    primaryButtonBottom: Color(0xFFB58FF5),
    needleColor: Color(0xFF9E7DF0),
    glassFill: Color(0xBD202026),
    glassFillStrong: Color(0xCC24242B),
    cardSurface: Color(0xBF222227),
    cardBorder: Color(0x12FFFFFF),
    activeCapsule: Color(0x21FFFFFF),
    navActiveIcon: Color(0xFFC4A2F8),
    navInactiveIcon: Color(0xDCF6F6FA),
    textPrimary: Color(0xFFF6F6FA),
    textSecondary: Color(0xFFA0A0AE),
    hairline: Color(0x14FFFFFF),
    dialTop: Color(0xC715171F),
    dialBottom: Color(0xAD232532),
    majorTick: Color(0xB8FFFFFF),
    minorTick: Color(0x3DFFFFFF),
    presetFill: Color(0xA61C1C22),
    presetBorder: Color(0x14FFFFFF),
    shadowColor: Color(0x6B000000),
  );

  static const OneUi85Palette light = OneUi85Palette(
    isDark: false,
    scaffoldBg: Color(0xFFEAF2FC),
    scrimBg: Color(0xFFEAF2FC),
    expandedTitle: Color(0xFF662D9E),
    primaryAccent: Color(0xFF6E35B0),
    primaryButtonTop: Color(0xFF8854D0),
    primaryButtonBottom: Color(0xFF6B32AD),
    needleColor: Color(0xFF7B42BC),
    glassFill: Color(0xF0FFFFFF),
    glassFillStrong: Color(0xF2FFFFFF),
    cardSurface: Color(0xEDFFFFFF),
    cardBorder: Color(0x120F172A),
    activeCapsule: Color(0x14000000),
    navActiveIcon: Color(0xFF6B2FA0),
    navInactiveIcon: Color(0xFF1E1E24),
    textPrimary: Color(0xFF1A1A22),
    textSecondary: Color(0xFF646474),
    hairline: Color(0x120F172A),
    dialTop: Color(0xF2FFFFFF),
    dialBottom: Color(0xDFF2F5FC),
    majorTick: Color(0xA81D1D26),
    minorTick: Color(0x381D1D26),
    presetFill: Color(0xE0FFFFFF),
    presetBorder: Color(0x140F172A),
    shadowColor: Color(0x1A1E293B),
  );

  static OneUi85Palette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

/// One UI tactile press scale (0.93 down -> spring bounce back).
class OneUiPressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool enableHaptic;

  const OneUiPressScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.93,
    this.enableHaptic = false,
  });

  @override
  State<OneUiPressScale> createState() => _OneUiPressScaleState();
}

class _OneUiPressScaleState extends State<OneUiPressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null
          ? null
          : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _down = false);
              if (widget.enableHaptic) HapticFeedback.lightImpact();
              widget.onTap?.call();
            },
      child: AnimatedScale(
        scale: _down ? widget.pressedScale : 1.0,
        duration: Duration(milliseconds: _down ? 80 : 260),
        curve: _down ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Frosted glass container with Light & Dark specular border.
class OneUiGlassPill extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final Color? fillColor;
  final double glassFactor;
  final EdgeInsetsGeometry? padding;

  const OneUiGlassPill({
    super.key,
    required this.child,
    this.borderRadius = 28,
    this.blurSigma = 24,
    this.fillColor,
    this.glassFactor = 1.0,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final p = OneUi85Palette.of(context);
    final f = glassFactor.clamp(0.0, 1.0);
    if (f <= 0.01) {
      return Padding(padding: padding ?? EdgeInsets.zero, child: child);
    }

    final resolvedFill = fillColor ?? p.glassFill;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: p.shadowColor.withValues(alpha: p.shadowColor.a * f),
            blurRadius: (p.isDark ? 24 : 20) * f,
            offset: Offset(0, (p.isDark ? 8 : 6) * f),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: blurSigma * f,
            sigmaY: blurSigma * f,
          ),
          child: CustomPaint(
            foregroundPainter: _SpecularBorderPainter(
              radius: borderRadius,
              opacity: f,
              isDark: p.isDark,
            ),
            child: Container(
              padding: padding,
              color: resolvedFill.withValues(alpha: resolvedFill.a * f),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpecularBorderPainter extends CustomPainter {
  final double radius;
  final double opacity;
  final bool isDark;

  _SpecularBorderPainter({
    required this.radius,
    required this.opacity,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    ).deflate(0.5);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [
                Colors.white.withValues(alpha: 0.16 * opacity),
                Colors.white.withValues(alpha: 0.04 * opacity),
              ]
            : [
                Colors.white.withValues(alpha: 0.92 * opacity),
                const Color(0xFF0F172A).withValues(alpha: 0.08 * opacity),
              ],
      ).createShader(Offset.zero & size);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_SpecularBorderPainter old) =>
      old.radius != radius || old.opacity != opacity || old.isDark != isDark;
}

/// Brightness-aware One UI 8.5 / 9.0 scaffold with:
/// - True Light Mode pastel sky/mint canvas & OLED Dark violet spotlight
/// - Restored Samsung One UI expanded top header that collapses smoothly on scroll
/// - Crisp adaptive icon contrast in the top bar (fixes dark-on-black icons).
class OneUi85Scaffold extends StatefulWidget {
  final String title;
  final Widget? leadingStatusChip;
  final List<Widget> topActions;
  final ScrollController? scrollController;
  final Widget body;
  final Widget bottomNav;
  final bool showExpandedHeader;

  const OneUi85Scaffold({
    super.key,
    required this.title,
    required this.body,
    required this.bottomNav,
    this.scrollController,
    this.leadingStatusChip,
    this.topActions = const [],
    this.showExpandedHeader = true,
  });

  /// Top clearance below the expanded title + status/action row.
  static double expandedTopInset(BuildContext context) {
    return MediaQuery.paddingOf(context).top + 186.0;
  }

  /// Bottom clearance above the floating nav pill + system nav bar (for fixed bars like AI Mentor input).
  static double bottomBarClearance(BuildContext context) {
    return MediaQuery.paddingOf(context).bottom +
        OneUi85Tokens.navPillHeight +
        28.0;
  }

  /// Standard padding for scrollable tabs (Focus, Analytics, Mistakes).
  static EdgeInsets scrollPadding(
    BuildContext context, {
    double horizontal = 16,
  }) {
    return EdgeInsets.fromLTRB(
      horizontal,
      expandedTopInset(context),
      horizontal,
      MediaQuery.paddingOf(context).bottom + 148.0,
    );
  }

  @override
  State<OneUi85Scaffold> createState() => _OneUi85ScaffoldState();
}

class _OneUi85ScaffoldState extends State<OneUi85Scaffold> {
  double _scrollOffset = 0;

  @override
  void initState() {
    super.initState();
    widget.scrollController?.addListener(_onControllerScroll);
  }

  @override
  void didUpdateWidget(covariant OneUi85Scaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController?.removeListener(_onControllerScroll);
      widget.scrollController?.addListener(_onControllerScroll);
    }
    // Reset header state cleanly when switching tabs
    if (oldWidget.title != widget.title) {
      _scrollOffset = 0;
    }
  }

  @override
  void dispose() {
    widget.scrollController?.removeListener(_onControllerScroll);
    super.dispose();
  }

  void _onControllerScroll() {
    final c = widget.scrollController;
    if (c == null || !c.hasClients) return;
    _setOffset(c.offset);
  }

  void _setOffset(double next) {
    final clamped = next.clamp(0.0, 400.0);
    if ((clamped - _scrollOffset).abs() > 0.5) {
      setState(() => _scrollOffset = clamped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = OneUi85Palette.of(context);
    final safeTop = MediaQuery.paddingOf(context).top;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final collapseT = (_scrollOffset / 130.0).clamp(0.0, 1.0);
    final showScrollTop =
        _scrollOffset > 140.0 && (widget.scrollController?.hasClients ?? false);

    final expandedOpacity = (1.0 - collapseT * 1.45).clamp(0.0, 1.0);
    final compactTitleOpacity = ((collapseT - 0.45) / 0.55).clamp(0.0, 1.0);
    final statusChipOpacity = widget.showExpandedHeader
        ? (1.0 - collapseT * 1.8).clamp(0.0, 1.0)
        : 1.0;

    final actionBarTop = widget.showExpandedHeader
        ? safeTop + 130.0 - (collapseT * 122.0)
        : safeTop + 8.0;

    final actionIconColor = p.isDark ? p.textPrimary : p.expandedTitle;
    final topMaskColor = p.isDark
        ? OneUi85Tokens.oledBlack
        : const Color(0xFFE7F1FD);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        statusBarIconBrightness: p.isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarIconBrightness: p.isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: p.scaffoldBg,
        body: Stack(
          children: [
            // 1. Atmospheric Backdrop
            Positioned.fill(
              child: IgnorePointer(
                child: p.isDark
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0.22, 0.58),
                            radius: 0.92,
                            colors: [
                              OneUi85Tokens.ambientViolet.withValues(
                                alpha: 0.34,
                              ),
                              OneUi85Tokens.ambientViolet.withValues(
                                alpha: 0.12,
                              ),
                              OneUi85Tokens.oledBlack,
                            ],
                            stops: const [0.0, 0.45, 1.0],
                          ),
                        ),
                      )
                    : Stack(
                        children: [
                          const Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFE3EFFD),
                                    Color(0xFFEDF4FD),
                                    Color(0xFFE5EBFC),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  center: const Alignment(0.85, -0.55),
                                  radius: 0.95,
                                  colors: [
                                    const Color(0xFFF6FBE8)
                                        .withValues(alpha: 0.92),
                                    const Color(0xFFF6FBE8)
                                        .withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            // 2. Scrollable Body (auto-tracks vertical scroll from ANY tab!)
            Positioned.fill(
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
                    _setOffset(n.metrics.pixels);
                  }
                  return false;
                },
                child: widget.body,
              ),
            ),

            // 3. TOP FADE MASK — stops scrolled cards from bleeding into status bar & Focus Studio
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: safeTop + 72,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        topMaskColor,
                        topMaskColor.withValues(alpha: 0.92),
                        topMaskColor.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.62, 1.0],
                    ),
                  ),
                ),
              ),
            ),

            // 4. Expanded Centered Title
            if (widget.showExpandedHeader && expandedOpacity > 0.01)
              Positioned(
                top: safeTop + 56.0 - (collapseT * 36.0),
                left: 24,
                right: 24,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: expandedOpacity,
                    child: Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.expandedTitle,
                        fontSize: 32,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                ),
              ),

            // 5. Adaptive Action Row
            Positioned(
              top: actionBarTop,
              left: 16,
              right: 16,
              child: Theme(
                data: Theme.of(context).copyWith(
                  iconTheme: IconThemeData(color: actionIconColor, size: 22),
                  iconButtonTheme: IconButtonThemeData(
                    style: IconButton.styleFrom(
                      foregroundColor: actionIconColor,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          if (widget.leadingStatusChip != null &&
                              statusChipOpacity > 0.01)
                            IgnorePointer(
                              ignoring: statusChipOpacity < 0.2,
                              child: Opacity(
                                opacity: statusChipOpacity,
                                child: OneUiGlassPill(
                                  borderRadius: 20,
                                  glassFactor: p.isDark ? 0.55 : 0.92,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  child: DefaultTextStyle.merge(
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    child: widget.leadingStatusChip!,
                                  ),
                                ),
                              ),
                            ),
                          if (widget.showExpandedHeader &&
                              compactTitleOpacity > 0.01)
                            Opacity(
                              opacity: compactTitleOpacity,
                              child: Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.expandedTitle,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (widget.topActions.isNotEmpty)
                      OneUiGlassPill(
                        borderRadius: 22,
                        glassFactor: collapseT,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: widget.topActions,
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // 6. Bottom Fade Scrim
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: safeBottom + 112,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        p.scrimBg.withValues(alpha: 0.0),
                        p.scrimBg.withValues(alpha: 0.88),
                        p.scrimBg,
                      ],
                      stops: const [0.0, 0.62, 1.0],
                    ),
                  ),
                ),
              ),
            ),

            // 7. Scroll-to-Top Chevron
            Positioned(
              left: 0,
              right: 0,
              bottom: safeBottom + OneUi85Tokens.navPillHeight + 26,
              child: Center(
                child: AnimatedScale(
                  scale: showScrollTop ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 220),
                  curve: OneUi85Tokens.springGlide,
                  child: AnimatedOpacity(
                    opacity: showScrollTop ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 180),
                    child: OneUiPressScale(
                      enableHaptic: false,
                      onTap: () => widget.scrollController?.animateTo(
                        0,
                        duration: const Duration(milliseconds: 380),
                        curve: OneUi85Tokens.springGlide,
                      ),
                      child: OneUiGlassPill(
                        borderRadius: 18,
                        blurSigma: 20,
                        padding: const EdgeInsets.all(7),
                        child: Icon(
                          Icons.keyboard_arrow_up_rounded,
                          size: 20,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // 8. Floating Nav Bar
            Positioned(
              left: 0,
              right: 0,
              bottom: safeBottom + 12,
              child: Center(child: widget.bottomNav),
            ),
          ],
        ),
      ),
    );
  }
}

/// One UI 8.5 / 9.0 Floating Frosted Nav Pill with real SpringSimulation physics:
/// - Zero haptic feedback
/// - Underdamped spring glide with velocity-driven liquid glass stretch
/// - Interactive drag-to-scrub across tabs with rubber-band edge resistance
/// - Subtle outer-pill momentum impulse on tab switch.
class OneUi85FloatingNavBar extends StatefulWidget {
  final int currentIndex;
  final List<IconData> icons;
  final List<IconData> activeIcons;
  final ValueChanged<int> onChanged;

  const OneUi85FloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.icons,
    required this.activeIcons,
    required this.onChanged,
  });

  @override
  State<OneUi85FloatingNavBar> createState() => _OneUi85FloatingNavBarState();
}

class _OneUi85FloatingNavBarState extends State<OneUi85FloatingNavBar>
    with TickerProviderStateMixin {
  static const double _innerPad = 6.0;
  static const SpringDescription _capsuleSpring = SpringDescription(
    mass: 1.0,
    stiffness: 350.0,
    damping: 23.5,
  );
  static const SpringDescription _nudgeSpring = SpringDescription(
    mass: 1.0,
    stiffness: 260.0,
    damping: 17.5,
  );

  late final AnimationController _posCtrl;
  late final AnimationController _nudgeCtrl;
  bool _isDragging = false;
  int? _pressedIndex;

  double get _innerWidth => OneUi85Tokens.navPillWidth - (_innerPad * 2);
  double get _slotWidth => _innerWidth / widget.icons.length;

  @override
  void initState() {
    super.initState();
    _posCtrl = AnimationController.unbounded(vsync: this)
      ..value = widget.currentIndex.toDouble();
    _nudgeCtrl = AnimationController.unbounded(vsync: this)..value = 0.0;
  }

  @override
  void didUpdateWidget(covariant OneUi85FloatingNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex && !_isDragging) {
      final dir = (widget.currentIndex - oldWidget.currentIndex).sign
          .toDouble();
      _springToIndex(widget.currentIndex);
      if (dir != 0) _triggerOuterNudge(dir);
    }
  }

  @override
  void dispose() {
    _posCtrl.dispose();
    _nudgeCtrl.dispose();
    super.dispose();
  }

  void _springToIndex(int target, {double velocity = 0.0}) {
    final sim = SpringSimulation(
      _capsuleSpring,
      _posCtrl.value,
      target.toDouble(),
      velocity,
    );
    _posCtrl.animateWith(sim);
  }

  void _triggerOuterNudge(double direction) {
    final sim = SpringSimulation(
      _nudgeSpring,
      _nudgeCtrl.value,
      0.0,
      direction * 42.0,
    );
    _nudgeCtrl.animateWith(sim);
  }

  double _rubberBand(double rawIdx) {
    final maxIdx = (widget.icons.length - 1).toDouble();
    if (rawIdx < 0) return rawIdx * 0.24;
    if (rawIdx > maxIdx) return maxIdx + (rawIdx - maxIdx) * 0.24;
    return rawIdx;
  }

  void _handleDragStart(DragStartDetails details) {
    _posCtrl.stop();
    setState(() {
      _isDragging = true;
      _pressedIndex = null;
    });
    _updateDragPos(details.localPosition.dx);
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    _updateDragPos(details.localPosition.dx);
  }

  void _updateDragPos(double localDx) {
    final rawIdx = ((localDx - _innerPad) / _slotWidth) - 0.5;
    _posCtrl.value = _rubberBand(rawIdx);
  }

  void _handleDragEnd(DragEndDetails details) {
    final count = widget.icons.length;
    final idxVel = (details.velocity.pixelsPerSecond.dx / _slotWidth).clamp(
      -12.0,
      12.0,
    );
    final projected = (_posCtrl.value + idxVel * 0.075).round().clamp(
      0,
      count - 1,
    );
    final dir = (projected - widget.currentIndex).sign.toDouble();

    setState(() => _isDragging = false);
    _springToIndex(projected, velocity: idxVel);
    if (dir != 0) _triggerOuterNudge(dir);
    if (projected != widget.currentIndex) {
      widget.onChanged(projected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = OneUi85Palette.of(context);
    final count = widget.icons.length;
    final innerH = OneUi85Tokens.navPillHeight - (_innerPad * 2);

    return AnimatedBuilder(
      animation: Listenable.merge([_posCtrl, _nudgeCtrl]),
      builder: (context, _) {
        final pos = _posCtrl.value;
        final speed = _isDragging ? 2.4 : _posCtrl.velocity.abs();
        final stretch = (speed * 0.024).clamp(0.0, 0.24);

        final capsuleW = _slotWidth * (1.0 + stretch);
        final capsuleH = innerH * (1.0 - stretch * 0.16);
        final centerX = (pos + 0.5) * _slotWidth;
        final left = (centerX - capsuleW / 2).clamp(
          -2.0,
          _innerWidth - capsuleW + 2.0,
        );
        final top = (innerH - capsuleH) / 2;

        return Transform.translate(
          offset: Offset(_nudgeCtrl.value.clamp(-5.0, 5.0), 0),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: _handleDragStart,
            onHorizontalDragUpdate: _handleDragUpdate,
            onHorizontalDragEnd: _handleDragEnd,
            child: OneUiGlassPill(
              borderRadius: 28,
              blurSigma: 26,
              fillColor: p.glassFill,
              child: SizedBox(
                width: OneUi85Tokens.navPillWidth,
                height: OneUi85Tokens.navPillHeight,
                child: Padding(
                  padding: const EdgeInsets.all(_innerPad),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Physics-driven liquid glass active capsule
                      Positioned(
                        left: left,
                        top: top,
                        width: capsuleW,
                        height: capsuleH,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: p.activeCapsule,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: p.isDark
                                  ? Colors.white.withValues(
                                      alpha: 0.08 + stretch * 0.25,
                                    )
                                  : Colors.black.withValues(alpha: 0.04),
                              width: 0.8,
                            ),
                          ),
                        ),
                      ),
                      // Tab icons (no haptics, proximity-reactive scale & tint)
                      Row(
                        children: List.generate(count, (i) {
                          final proximity = (1.0 - (pos - i).abs()).clamp(
                            0.0,
                            1.0,
                          );
                          final isPressed = _pressedIndex == i;
                          final scale = isPressed
                              ? 0.86
                              : (1.0 + proximity * 0.08);
                          final iconColor = Color.lerp(
                            p.navInactiveIcon,
                            p.navActiveIcon,
                            proximity,
                          )!;
                          final showFilled = proximity > 0.5;

                          return Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapDown: (_) =>
                                  setState(() => _pressedIndex = i),
                              onTapCancel: () =>
                                  setState(() => _pressedIndex = null),
                              onTapUp: (_) {
                                setState(() => _pressedIndex = null);
                                if (i != widget.currentIndex) {
                                  final dir = (i - widget.currentIndex).sign
                                      .toDouble();
                                  _springToIndex(i);
                                  _triggerOuterNudge(dir);
                                  widget.onChanged(i);
                                } else {
                                  _springToIndex(i, velocity: 0.0);
                                }
                              },
                              child: Center(
                                child: AnimatedScale(
                                  scale: scale,
                                  duration: Duration(
                                    milliseconds: isPressed ? 75 : 180,
                                  ),
                                  curve: Curves.easeOutBack,
                                  child: Icon(
                                    showFilled
                                        ? widget.activeIcons[i]
                                        : widget.icons[i],
                                    size: 22,
                                    color: iconColor,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One UI 8.5 Focus Dial with Light/Dark frosted glass disc, 60 ticks,
/// and outer bezel sweep pointer (never cuts through the 60:00 text).
class OneUi85FocusDial extends StatelessWidget {
  final String formattedTime;
  final String subject;
  final int spills;
  final double progress;
  final double size;

  const OneUi85FocusDial({
    super.key,
    required this.formattedTime,
    required this.subject,
    required this.spills,
    required this.progress,
    this.size = 264,
  });

  @override
  Widget build(BuildContext context) {
    final p = OneUi85Palette.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _OneUiDialPainter(progress: progress, palette: p),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formattedTime,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 44,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -1.0,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$subject \u2022 $spills spills',
                style: TextStyle(
                  color: p.textSecondary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OneUiDialPainter extends CustomPainter {
  final double progress;
  final OneUi85Palette palette;

  _OneUiDialPainter({required this.progress, required this.palette});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outerR = size.width / 2;
    final discR = outerR - 22;

    for (int i = 0; i < 60; i++) {
      final isMajor = i % 5 == 0;
      final angle = (i / 60) * math.pi * 2 - math.pi / 2;
      final startR = outerR - (isMajor ? 13.5 : 8.5);
      final endR = outerR - 2.0;

      canvas.drawLine(
        Offset(
          c.dx + math.cos(angle) * startR,
          c.dy + math.sin(angle) * startR,
        ),
        Offset(c.dx + math.cos(angle) * endR, c.dy + math.sin(angle) * endR),
        Paint()
          ..color = isMajor ? palette.majorTick : palette.minorTick
          ..strokeWidth = isMajor ? 1.6 : 1.1
          ..strokeCap = StrokeCap.round,
      );
    }

    if (!palette.isDark) {
      canvas.drawCircle(
        c.translate(0, 6),
        discR,
        Paint()
          ..color = const Color(0x141E293B)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      );
    }

    final discRect = Rect.fromCircle(center: c, radius: discR);
    canvas.drawCircle(
      c,
      discR,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.dialTop, palette.dialBottom],
        ).createShader(discRect),
    );

    canvas.drawCircle(
      c,
      discR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: palette.isDark
              ? [
                  Colors.white.withValues(alpha: 0.14),
                  Colors.white.withValues(alpha: 0.04),
                ]
              : [
                  Colors.white.withValues(alpha: 0.95),
                  const Color(0xFF0F172A).withValues(alpha: 0.08),
                ],
        ).createShader(discRect),
    );

    if (progress > 0.002) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: discR),
        -math.pi / 2,
        progress * math.pi * 2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round
          ..color = palette.needleColor.withValues(alpha: 0.85),
      );
    }

    // Outer bezel pointer only — stays clear of the central 60:00 digits
    final needleAngle = progress * math.pi * 2 - math.pi / 2;
    canvas.drawLine(
      Offset(
        c.dx + math.cos(needleAngle) * (discR - 6),
        c.dy + math.sin(needleAngle) * (discR - 6),
      ),
      Offset(
        c.dx + math.cos(needleAngle) * (outerR - 2),
        c.dy + math.sin(needleAngle) * (outerR - 2),
      ),
      Paint()
        ..color = palette.needleColor
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(
        c.dx + math.cos(needleAngle) * (outerR - 10),
        c.dy + math.sin(needleAngle) * (outerR - 10),
      ),
      4.0,
      Paint()..color = palette.needleColor,
    );
  }

  @override
  bool shouldRepaint(_OneUiDialPainter old) =>
      old.progress != progress || old.palette.isDark != palette.isDark;
}

/// 84dp circular One UI action button (Light & Dark).
class OneUi85CircleButton extends StatelessWidget {
  final String label;
  final bool primary;
  final VoidCallback? onTap;
  final double diameter;

  const OneUi85CircleButton({
    super.key,
    required this.label,
    this.primary = false,
    this.onTap,
    this.diameter = 84,
  });

  @override
  Widget build(BuildContext context) {
    final p = OneUi85Palette.of(context);
    return OneUiPressScale(
      enableHaptic: true,
      onTap: onTap,
      child: Container(
        width: diameter,
        height: diameter,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: primary
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [p.primaryButtonTop, p.primaryButtonBottom],
                )
              : null,
          color: primary ? null : p.glassFillStrong,
          border: primary ? null : Border.all(color: p.cardBorder, width: 0.9),
          boxShadow: [
            BoxShadow(
              color: primary
                  ? p.primaryAccent.withValues(alpha: p.isDark ? 0.28 : 0.30)
                  : p.shadowColor.withValues(alpha: p.isDark ? 0.25 : 0.10),
              blurRadius: primary ? 22 : 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: primary ? Colors.white : p.textPrimary,
            fontSize: 15.5,
            fontWeight: primary ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// Low-profile One UI timer preset capsule (Light & Dark).
class OneUi85PresetPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const OneUi85PresetPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = OneUi85Palette.of(context);
    return OneUiPressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: OneUi85Tokens.springGlide,
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: selected
              ? p.primaryAccent.withValues(alpha: p.isDark ? 0.22 : 0.14)
              : p.presetFill,
          border: Border.all(
            color: selected
                ? p.primaryAccent.withValues(alpha: p.isDark ? 0.48 : 0.40)
                : p.presetBorder,
            width: 0.9,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? p.primaryAccent : p.textSecondary,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

/// Unified One UI grouped glass sheet (26dp radius, Light & Dark).
class OneUi85UnifiedCard extends StatelessWidget {
  final List<Widget> children;

  const OneUi85UnifiedCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final p = OneUi85Palette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.cardSurface,
        borderRadius: BorderRadius.circular(OneUi85Tokens.cardRadius),
        border: Border.all(color: p.cardBorder, width: 0.8),
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: p.shadowColor.withValues(alpha: 0.07),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(OneUi85Tokens.cardRadius),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < children.length; i++) ...[
              children[i],
              if (i < children.length - 1)
                Divider(
                  height: 0.6,
                  thickness: 0.6,
                  indent: 20,
                  endIndent: 20,
                  color: p.hairline,
                ),
            ],
          ],
        ),
      ),
    );
  }
}
