import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers.dart';
import '../../providers/focus_prefs_controller.dart';
import '../../services/audio_hub_service.dart';
import '../../theme/platform_tokens.dart';
import '../adaptive/adaptive_button.dart';
import '../adaptive/adaptive_card.dart';
import '../one_ui_85_kit.dart';

class FocusView extends ConsumerWidget {
  final ScrollController oneUiScrollController;
  final FocusPrefsController focusPrefs;
  final String selectedSubject;
  final int secondsRemaining;
  final int initialMinutes;
  final int currentSpills;
  final bool isRunning;
  final bool isBreakMode;
  final bool isStrictMode;
  final int graceSecondsLeft;
  final bool isStudySiteAllowed;
  final bool pendingShieldAlert;

  final ValueChanged<String> onSelectSubject;
  final VoidCallback onAddSubject;
  final void Function(int minutes, {bool isBreak}) onSetDuration;
  final VoidCallback onToggleTimer;
  final VoidCallback onCompleteSession;
  final VoidCallback onIncrementSpill;
  final ValueChanged<bool> onToggleStrictMode;
  final VoidCallback onOpenWhitelist;
  final VoidCallback onOpenMusicSettings;
  final ValueChanged<String> onLaunchUrl;

  const FocusView({
    super.key,
    required this.oneUiScrollController,
    required this.focusPrefs,
    required this.selectedSubject,
    required this.secondsRemaining,
    required this.initialMinutes,
    required this.currentSpills,
    required this.isRunning,
    required this.isBreakMode,
    required this.isStrictMode,
    required this.graceSecondsLeft,
    required this.isStudySiteAllowed,
    required this.pendingShieldAlert,
    required this.onSelectSubject,
    required this.onAddSubject,
    required this.onSetDuration,
    required this.onToggleTimer,
    required this.onCompleteSession,
    required this.onIncrementSpill,
    required this.onToggleStrictMode,
    required this.onOpenWhitelist,
    required this.onOpenMusicSettings,
    required this.onLaunchUrl,
  });

  static const List<int> _focusPresets = [25, 45, 60, 75, 90];
  static const List<int> _breakPresets = [5, 10, 15, 20];

  String _formatClock(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  double get _progress {
    final total = (initialMinutes * 60).clamp(1, 999999);
    final elapsed = (total - secondsRemaining).clamp(0, total);
    return elapsed / total;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = PlatformTokens.of(context);
    final subjects = ref.watch(subjectsProvider);
    final recommendedFocus = ref.watch(recommendedDurationProvider);
    final recommendedBreak = ref.watch(recommendedBreakProvider);
    final musicSettings = ref.watch(musicSettingsProvider);
    final logs = ref.watch(studyLogsProvider);

    final lastBreadcrumb = logs
        .where((l) => l.subject == selectedSubject && l.breadcrumb.isNotEmpty)
        .map((l) => l.breadcrumb)
        .firstOrNull;

    if (!tokens.isAndroid) {
      return _buildDesktopLayout(
        context: context,
        tokens: tokens,
        subjects: subjects,
        recommendedFocus: recommendedFocus,
        recommendedBreak: recommendedBreak,
        spotifyUrl: musicSettings.spotifyUrl,
        ytMusicUrl: musicSettings.ytMusicUrl,
        lastBreadcrumb: lastBreadcrumb,
      );
    }

    if (tokens.isOneUi) {
      return _buildOneUi9Layout(
        context: context,
        tokens: tokens,
        subjects: subjects,
        recommendedFocus: recommendedFocus,
        recommendedBreak: recommendedBreak,
        spotifyUrl: musicSettings.spotifyUrl,
        ytMusicUrl: musicSettings.ytMusicUrl,
        lastBreadcrumb: lastBreadcrumb,
      );
    }

    return _buildM3ExpressiveLayout(
      context: context,
      tokens: tokens,
      subjects: subjects,
      recommendedFocus: recommendedFocus,
      recommendedBreak: recommendedBreak,
      spotifyUrl: musicSettings.spotifyUrl,
      ytMusicUrl: musicSettings.ytMusicUrl,
      lastBreadcrumb: lastBreadcrumb,
    );
  }

  // ---------------------------------------------------------------------------
  // 1. SAMSUNG ONE UI â€” Tick Dial + Frosted Preset Pills + Circular Actions
  // ---------------------------------------------------------------------------
  Widget _buildOneUi9Layout({
    required BuildContext context,
    required PlatformTokens tokens,
    required List<String> subjects,
    required int recommendedFocus,
    required int recommendedBreak,
    required String spotifyUrl,
    required String ytMusicUrl,
    required String? lastBreadcrumb,
  }) {
    final quickPresets = isBreakMode ? const [5, 10, 15] : const [45, 60, 75];

    return SingleChildScrollView(
      controller: oneUiScrollController,
      physics: tokens.scrollPhysics,
      padding: OneUi85Scaffold.scrollPadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: OneUi85FocusDial(
              formattedTime: _formatClock(secondsRemaining),
              subject: selectedSubject,
              spills: currentSpills,
              progress: _progress,
              size: 260,
            ),
          ),

          const SizedBox(height: 12),
          Row(
            children: quickPresets.map((mins) {
              final selected = initialMinutes == mins;
              final formatted = '${mins.toString().padLeft(2, '0')}:00';
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: OneUi85PresetPill(
                    label: formatted,
                    selected: selected,
                    onTap: () => onSetDuration(mins, isBreak: isBreakMode),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              OneUi85CircleButton(
                label: isBreakMode ? 'Reset' : '+1 Spill',
                diameter: 76,
                onTap: isBreakMode
                    ? () {
                        focusPrefs.triggerHaptic();
                        onSetDuration(initialMinutes, isBreak: true);
                      }
                    : () {
                        focusPrefs.triggerHaptic();
                        onIncrementSpill();
                      },
              ),
              OneUi85CircleButton(
                label: isRunning ? 'Pause' : 'Start',
                primary: true,
                diameter: 84,
                onTap: () {
                  focusPrefs.triggerHaptic();
                  onToggleTimer();
                },
              ),
              OneUi85CircleButton(
                label: isBreakMode ? 'Skip' : 'Finish',
                diameter: 76,
                onTap: () {
                  focusPrefs.triggerHaptic();
                  onCompleteSession();
                },
              ),
            ],
          ),

          const SizedBox(height: 12),
          Center(
            child: _buildModeTogglePills(
              context: context,
              tokens: tokens,
              recommendedFocus: recommendedFocus,
              recommendedBreak: recommendedBreak,
            ),
          ),

          if (_hasShieldBanner) ...[
            const SizedBox(height: 12),
            Center(child: _buildShieldBanner(tokens)),
          ],

          const SizedBox(height: 18),

          if (lastBreadcrumb != null && !isBreakMode) ...[
            _buildBreadcrumbCard(tokens, lastBreadcrumb),
            const SizedBox(height: 10),
          ],

          _buildSubjectCard(tokens, subjects),
          const SizedBox(height: 10),
          _FocusAudioHubCard(
            spotifyUrl: spotifyUrl,
            ytMusicUrl: ytMusicUrl,
            onOpenMusicSettings: onOpenMusicSettings,
            onLaunchUrl: onLaunchUrl,
          ),
          const SizedBox(height: 10),
          _buildShieldCard(tokens),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. ANDROID 16/17 MATERIAL 3 EXPRESSIVE â€” Bold Typography + Shape Morphing
  // ---------------------------------------------------------------------------
  Widget _buildM3ExpressiveLayout({
    required BuildContext context,
    required PlatformTokens tokens,
    required List<String> subjects,
    required int recommendedFocus,
    required int recommendedBreak,
    required String spotifyUrl,
    required String ytMusicUrl,
    required String? lastBreadcrumb,
  }) {
    final ringColor = isBreakMode ? tokens.accentSecondary : tokens.accent;

    return SingleChildScrollView(
      physics: tokens.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 124),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdaptiveCard(
            elevated: false,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
            child: Column(
              children: [
                _buildModeTogglePills(
                  context: context,
                  tokens: tokens,
                  recommendedFocus: recommendedFocus,
                  recommendedBreak: recommendedBreak,
                ),
                const SizedBox(height: 20),
                _ExpressiveTimerDial(
                  clockText: _formatClock(secondsRemaining),
                  subtitle: isBreakMode
                      ? 'Recovery Break'
                      : '$selectedSubject \u2022 $currentSpills spills',
                  progress: _progress,
                  accent: ringColor,
                  trackColor: ringColor.withValues(
                    alpha: tokens.isDark ? 0.22 : 0.16,
                  ),
                  isRunning: isRunning,
                  isOneUi: false,
                  size: 244,
                ),
                const SizedBox(height: 20),
                if (_hasShieldBanner) ...[
                  _buildShieldBanner(tokens),
                  const SizedBox(height: 14),
                ],
                Row(
                  children: [
                    if (!isBreakMode) ...[
                      _ExpressiveMiniAction(
                        icon: Icons.bubble_chart_rounded,
                        label: '$currentSpills',
                        tooltip: 'Log Memory Spill',
                        tokens: tokens,
                        onTap: () {
                          focusPrefs.triggerHaptic();
                          onIncrementSpill();
                        },
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: _HeroActionButton(
                        isRunning: isRunning,
                        isBreakMode: isBreakMode,
                        tokens: tokens,
                        onPressed: () {
                          focusPrefs.triggerHaptic();
                          onToggleTimer();
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    _ExpressiveMiniAction(
                      icon: Icons.check_rounded,
                      label: isBreakMode ? 'Skip' : 'Done',
                      tooltip: isBreakMode ? 'Skip Break' : 'Finish & Log',
                      tokens: tokens,
                      onTap: () {
                        focusPrefs.triggerHaptic();
                        onCompleteSession();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (lastBreadcrumb != null && !isBreakMode) ...[
            _buildBreadcrumbCard(tokens, lastBreadcrumb),
            const SizedBox(height: 12),
          ],

          _buildSubjectCard(tokens, subjects),
          const SizedBox(height: 12),
          _buildDurationCard(tokens),
          const SizedBox(height: 12),
          _FocusAudioHubCard(
            spotifyUrl: spotifyUrl,
            ytMusicUrl: ytMusicUrl,
            onOpenMusicSettings: onOpenMusicSettings,
            onLaunchUrl: onLaunchUrl,
          ),
          const SizedBox(height: 12),
          _buildShieldCard(tokens),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. DESKTOP WORKSTATION â€” Balanced 2-Column Split
  // ---------------------------------------------------------------------------
  Widget _buildDesktopLayout({
    required BuildContext context,
    required PlatformTokens tokens,
    required List<String> subjects,
    required int recommendedFocus,
    required int recommendedBreak,
    required String spotifyUrl,
    required String ytMusicUrl,
    required String? lastBreadcrumb,
  }) {
    final ringColor = isBreakMode ? tokens.accentSecondary : tokens.accent;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 820;

        final timerColumn = AdaptiveCard(
          elevated: true,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildModeTogglePills(
                context: context,
                tokens: tokens,
                recommendedFocus: recommendedFocus,
                recommendedBreak: recommendedBreak,
              ),
              const SizedBox(height: 24),
              _ExpressiveTimerDial(
                clockText: _formatClock(secondsRemaining),
                subtitle: isBreakMode
                    ? 'Recovery Break'
                    : '$selectedSubject \u2022 $currentSpills spills',
                progress: _progress,
                accent: ringColor,
                trackColor: Colors.white.withValues(alpha: 0.08),
                isRunning: isRunning,
                isOneUi: false,
                size: 248,
              ),
              const SizedBox(height: 20),
              if (_hasShieldBanner) ...[
                _buildShieldBanner(tokens),
                const SizedBox(height: 14),
              ],
              Row(
                children: [
                  Expanded(
                    child: _HeroActionButton(
                      isRunning: isRunning,
                      isBreakMode: isBreakMode,
                      tokens: tokens,
                      onPressed: () {
                        focusPrefs.triggerHaptic();
                        onToggleTimer();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (!isBreakMode) ...[
                    AdaptiveButton(
                      label: '+1 Spill',
                      icon: Icons.bubble_chart_outlined,
                      variant: AdaptiveButtonVariant.secondary,
                      onPressed: () {
                        focusPrefs.triggerHaptic();
                        onIncrementSpill();
                      },
                    ),
                    const SizedBox(width: 10),
                  ],
                  AdaptiveButton(
                    label: isBreakMode ? 'Skip' : 'Finish',
                    icon: Icons.check_rounded,
                    variant: AdaptiveButtonVariant.secondary,
                    onPressed: () {
                      focusPrefs.triggerHaptic();
                      onCompleteSession();
                    },
                  ),
                ],
              ),
            ],
          ),
        );

        final controlsColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (lastBreadcrumb != null && !isBreakMode) ...[
              _buildBreadcrumbCard(tokens, lastBreadcrumb),
              const SizedBox(height: 12),
            ],
            _buildSubjectCard(tokens, subjects),
            const SizedBox(height: 12),
            _buildDurationCard(tokens),
            const SizedBox(height: 12),
            _FocusAudioHubCard(
              spotifyUrl: spotifyUrl,
              ytMusicUrl: ytMusicUrl,
              onOpenMusicSettings: onOpenMusicSettings,
              onLaunchUrl: onLaunchUrl,
            ),
            const SizedBox(height: 12),
            _buildShieldCard(tokens),
          ],
        );

        return SingleChildScrollView(
          physics: tokens.scrollPhysics,
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: timerColumn),
                    const SizedBox(width: 16),
                    Expanded(flex: 5, child: controlsColumn),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    timerColumn,
                    const SizedBox(height: 14),
                    controlsColumn,
                  ],
                ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // SHARED ADAPTIVE SECTIONS
  // ---------------------------------------------------------------------------
  bool get _hasShieldBanner =>
      pendingShieldAlert ||
      graceSecondsLeft > 0 ||
      isStudySiteAllowed ||
      (isRunning && isStrictMode && !isBreakMode);

  Widget _buildModeTogglePills({
    required BuildContext context,
    required PlatformTokens tokens,
    required int recommendedFocus,
    required int recommendedBreak,
  }) {
    final oneUiPalette = OneUi85Palette.of(context);
    final focusAccent = tokens.isOneUi
        ? OneUi85Tokens.lavenderPrimary
        : tokens.accent;
    final recoveryAccent = tokens.isOneUi
        ? OneUi85Tokens.lavenderPrimary
        : tokens.accentSecondary;
    final segments = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SegmentedPill(
          label: 'Focus Block',
          icon: Icons.bolt_rounded,
          selected: !isBreakMode,
          accent: focusAccent,
          selectedFill: tokens.isOneUi
              ? oneUiPalette.primaryAccent.withValues(alpha: 0.16)
              : null,
          tokens: tokens,
          onTap: () => onSetDuration(recommendedFocus, isBreak: false),
        ),
        const SizedBox(width: 4),
        _SegmentedPill(
          label: 'Recovery',
          icon: Icons.spa_rounded,
          selected: isBreakMode,
          accent: recoveryAccent,
          selectedFill: tokens.isOneUi
              ? oneUiPalette.primaryAccent.withValues(alpha: 0.16)
              : null,
          tokens: tokens,
          onTap: () => onSetDuration(recommendedBreak, isBreak: true),
        ),
      ],
    );

    if (tokens.isOneUi) {
      return OneUiGlassPill(
        borderRadius: 999,
        blurSigma: 16,
        fillColor: oneUiPalette.cardSurface,
        padding: const EdgeInsets.all(3),
        child: segments,
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: tokens.surfaceBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.borderColor, width: 0.9),
      ),
      child: segments,
    );
  }

  Widget _buildShieldBanner(PlatformTokens tokens) {
    Color tint;
    IconData icon;
    String text;

    if (pendingShieldAlert) {
      tint = const Color(0xFFEF4444);
      icon = Icons.warning_amber_rounded;
      text = 'Distraction detected â€” +1 Memory Spill logged.';
    } else if (graceSecondsLeft > 0) {
      tint = const Color(0xFFF59E0B);
      icon = Icons.timelapse_rounded;
      text = 'Return to NeuroTrack or study app within ${graceSecondsLeft}s.';
    } else if (isStudySiteAllowed) {
      tint = tokens.accent;
      icon = Icons.verified_rounded;
      text = 'Whitelisted study resource active â€” Focus Shield paused.';
    } else {
      tint = tokens.accent;
      icon = Icons.shield_rounded;
      text = 'Focus Shield active â€” monitoring distractions.';
    }

    return AnimatedContainer(
      duration: tokens.motionDuration,
      curve: tokens.motionCurve,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(tokens.isAndroid ? 20 : 10),
        border: Border.all(color: tint.withValues(alpha: 0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: tint),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreadcrumbCard(PlatformTokens tokens, String breadcrumb) {
    return AdaptiveCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      color: tokens.accentContainer.withValues(alpha: 0.45),
      borderColor: tokens.accent.withValues(alpha: 0.3),
      child: Row(
        children: [
          Icon(Icons.bookmark_rounded, size: 18, color: tokens.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Resume $selectedSubject \u2022 \u2022 from:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: tokens.accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  breadcrumb,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectCard(PlatformTokens tokens, List<String> subjects) {
    final heading = Row(
      children: [
        Text(
          'Active Subject',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: tokens.textPrimary,
          ),
        ),
        const Spacer(),
        AdaptiveButton(
          label: 'Add',
          icon: Icons.add_rounded,
          compact: true,
          variant: AdaptiveButtonVariant.ghost,
          onPressed: onAddSubject,
        ),
      ],
    );
    final subjectChips = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: subjects.map((subject) {
        final selected = subject == selectedSubject;
        return _MorphChip(
          label: subject,
          selected: selected,
          accent: tokens.accent,
          tokens: tokens,
          onTap: () => onSelectSubject(subject),
        );
      }).toList(),
    );

    if (tokens.isOneUi) {
      return OneUi85UnifiedCard(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: heading,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: subjectChips,
          ),
        ],
      );
    }

    return AdaptiveCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [heading, const SizedBox(height: 10), subjectChips],
      ),
    );
  }

  Widget _buildDurationCard(PlatformTokens tokens) {
    final presets = isBreakMode ? _breakPresets : _focusPresets;
    final tint = isBreakMode ? tokens.accentSecondary : tokens.accent;

    return AdaptiveCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                isBreakMode ? 'Recovery Length' : 'Session Rhythm',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '${initialMinutes}m',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: tint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: presets.map((mins) {
              final selected = initialMinutes == mins;
              return _MorphChip(
                label: '${mins}m',
                selected: selected,
                accent: tint,
                tokens: tokens,
                onTap: () => onSetDuration(mins, isBreak: isBreakMode),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildShieldCard(PlatformTokens tokens) {
    return AdaptiveCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isStrictMode
                      ? tokens.accentContainer
                      : tokens.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.shield_rounded,
                  size: 20,
                  color: isStrictMode ? tokens.accent : tokens.textSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Strict Focus Shield',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                    ),
                    Text(
                      'Auto-detects non-study app switches',
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(value: isStrictMode, onChanged: onToggleStrictMode),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: AdaptiveButton(
              label: 'Edit Allowed Keywords',
              icon: Icons.tune_rounded,
              compact: true,
              variant: AdaptiveButtonVariant.secondary,
              onPressed: onOpenWhitelist,
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// BUILT-IN FOCUS AUDIO HUB (STATIONS + LOCAL PLAYLIST + SCRUBBER + SHORTCUTS)
// =============================================================================
class _FocusAudioHubCard extends ConsumerWidget {
  final String spotifyUrl;
  final String ytMusicUrl;
  final VoidCallback onOpenMusicSettings;
  final ValueChanged<String> onLaunchUrl;

  const _FocusAudioHubCard({
    required this.spotifyUrl,
    required this.ytMusicUrl,
    required this.onOpenMusicSettings,
    required this.onLaunchUrl,
  });

  Color _onColor(Color bg) =>
      bg.computeLuminance() > 0.5 ? const Color(0xFF0A0D12) : Colors.white;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = PlatformTokens.of(context);
    final audio = ref.watch(audioHubProvider);
    final notifier = ref.read(audioHubProvider.notifier);

    final stationKeys = AudioHubNotifier.directStations.keys.toList();
    final safeStation = stationKeys.contains(audio.selectedStation)
        ? audio.selectedStation
        : stationKeys.first;

    final maxSecs = audio.canSeek ? audio.duration.inSeconds.toDouble() : 1.0;
    final posSecs = audio.canSeek
        ? audio.position.inSeconds.toDouble().clamp(0.0, maxSecs)
        : 0.0;

    final playBg = tokens.isOneUi ? tokens.accentButton : tokens.accent;
    final playFg = _onColor(playBg);

    final statusLabel = audio.isLoading
        ? 'BUFFERING'
        : (audio.isLiveRadioStream && audio.isPlaying
              ? 'LIVE RADIO'
              : (audio.isPlaying ? 'PLAYING' : 'PAUSED'));

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header Row
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: audio.isPlaying
                    ? tokens.accentContainer
                    : tokens.surfaceElevated,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                audio.isPlaying
                    ? Icons.graphic_eq_rounded
                    : Icons.headphones_rounded,
                size: 19,
                color: audio.isPlaying ? tokens.accent : tokens.textSecondary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Focus Audio Hub',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: audio.isPlaying
                              ? tokens.accentContainer
                              : tokens.surfaceElevated,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: audio.isPlaying
                                ? tokens.accent
                                : tokens.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    audio.activeTrackLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            AdaptiveIconButton(
              icon: Icons.folder_open_rounded,
              size: 34,
              framed: false,
              tooltip: 'Pick Local Audio Files',
              onPressed: notifier.pickLocalAudioFiles,
            ),
            AdaptiveIconButton(
              icon: Icons.edit_outlined,
              size: 34,
              framed: false,
              tooltip: 'Configure Spotify / YT Music URLs',
              onPressed: onOpenMusicSettings,
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Station / Playlist Picker
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          decoration: BoxDecoration(
            color: tokens.isOneUi ? tokens.glassFill : tokens.surfaceElevated,
            borderRadius: BorderRadius.circular(tokens.isAndroid ? 18 : 10),
            border: Border.all(
              color: tokens.isOneUi ? tokens.glassBorder : tokens.borderColor,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: safeStation,
              isExpanded: true,
              dropdownColor: tokens.surfaceElevated,
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: tokens.textSecondary,
              ),
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary,
              ),
              items: stationKeys.map((station) {
                final isLocal = station == 'Local Audio Playlist';
                final isLive = station == '24/7 Live Lofi Radio';
                return DropdownMenuItem<String>(
                  value: station,
                  child: Row(
                    children: [
                      Icon(
                        isLocal
                            ? Icons.library_music_rounded
                            : (isLive
                                  ? Icons.radio_rounded
                                  : Icons.music_note_rounded),
                        size: 16,
                        color: station == safeStation
                            ? tokens.accent
                            : tokens.textSecondary,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          station,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) notifier.changeStation(val);
              },
            ),
          ),
        ),

        if (audio.selectedStation == 'Local Audio Playlist') ...[
          const SizedBox(height: 8),
          AdaptiveButton(
            label: audio.localPlaylist.isEmpty
                ? 'Pick Local Audio Files'
                : 'Change Playlist (${audio.localPlaylist.length} tracks)',
            icon: Icons.audio_file_rounded,
            compact: true,
            expand: true,
            variant: AdaptiveButtonVariant.secondary,
            onPressed: notifier.pickLocalAudioFiles,
          ),
        ],

        if (audio.lastError != null && audio.lastError!.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFEF4444).withValues(alpha: 0.35),
              ),
            ),
            child: Text(
              audio.lastError!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: Color(0xFFFCA5A5)),
            ),
          ),
        ],

        const SizedBox(height: 10),

        // Scrubber or Live Radio Indicator
        if (audio.isLiveRadioStream)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: tokens.accentContainer.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: tokens.accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '24/7 Live Lofi Stream \u2022 Continuous Broadcast',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: tokens.accent,
                  ),
                ),
              ],
            ),
          )
        else
          Column(
            children: [
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3.5,
                  activeTrackColor: tokens.accent,
                  inactiveTrackColor: tokens.textSecondary.withValues(
                    alpha: 0.2,
                  ),
                  thumbColor: tokens.accent,
                  overlayColor: tokens.accent.withValues(alpha: 0.16),
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6.5,
                  ),
                ),
                child: Slider(
                  value: posSecs,
                  min: 0.0,
                  max: maxSecs,
                  onChanged: audio.canSeek
                      ? (v) => notifier.setSeekingPreview(
                          Duration(seconds: v.round()),
                        )
                      : null,
                  onChangeEnd: audio.canSeek
                      ? (v) => notifier.seekTo(Duration(seconds: v.round()))
                      : null,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AudioHubNotifier.formatDuration(audio.position),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: tokens.textSecondary,
                      ),
                    ),
                    Text(
                      AudioHubNotifier.formatDuration(audio.duration),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

        const SizedBox(height: 10),

        // Transport Controls Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _AudioMiniIcon(
              icon: audio.isLoopOne
                  ? Icons.repeat_one_rounded
                  : Icons.repeat_rounded,
              tooltip: audio.isLoopOne ? 'Loop One: ON' : 'Loop One: OFF',
              color: audio.isLoopOne ? tokens.accent : tokens.textSecondary,
              onTap: notifier.toggleLoopMode,
            ),
            _AudioMiniIcon(
              icon: Icons.skip_previous_rounded,
              tooltip: 'Previous Station / Track',
              color: tokens.textPrimary,
              onTap: () => notifier.skipTrack(-1),
            ),
            _AudioMiniIcon(
              icon: Icons.replay_10_rounded,
              tooltip: 'Back 10s',
              color: audio.canSeek
                  ? tokens.textPrimary
                  : tokens.textSecondary.withValues(alpha: 0.4),
              onTap: audio.canSeek ? () => notifier.seekRelative(-10) : null,
            ),
            GestureDetector(
              onTap: notifier.togglePlayPause,
              child: AnimatedContainer(
                duration: tokens.motionDuration,
                curve: tokens.motionCurve,
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: playBg,
                  borderRadius: BorderRadius.circular(
                    tokens.isM3Expressive
                        ? (audio.isPlaying ? 16.0 : 999.0)
                        : 999.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: playBg.withValues(alpha: 0.32),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Center(
                  child: audio.isLoading
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: playFg,
                          ),
                        )
                      : Icon(
                          audio.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 28,
                          color: playFg,
                        ),
                ),
              ),
            ),
            _AudioMiniIcon(
              icon: Icons.forward_10_rounded,
              tooltip: 'Forward 10s',
              color: audio.canSeek
                  ? tokens.textPrimary
                  : tokens.textSecondary.withValues(alpha: 0.4),
              onTap: audio.canSeek ? () => notifier.seekRelative(10) : null,
            ),
            _AudioMiniIcon(
              icon: Icons.skip_next_rounded,
              tooltip: 'Next Station / Track',
              color: tokens.textPrimary,
              onTap: () => notifier.skipTrack(1),
            ),
            _AudioMiniIcon(
              icon: Icons.stop_rounded,
              tooltip: 'Stop Audio',
              color: audio.isPlaying
                  ? const Color(0xFFEF4444)
                  : tokens.textSecondary,
              onTap: notifier.stop,
            ),
          ],
        ),

        const SizedBox(height: 8),

        // Volume Slider Row
        Row(
          children: [
            Icon(
              audio.volume <= 0.01
                  ? Icons.volume_off_rounded
                  : (audio.volume < 0.5
                        ? Icons.volume_down_rounded
                        : Icons.volume_up_rounded),
              size: 18,
              color: tokens.textSecondary,
            ),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3.0,
                  activeTrackColor: tokens.accent,
                  inactiveTrackColor: tokens.textSecondary.withValues(
                    alpha: 0.2,
                  ),
                  thumbColor: tokens.accent,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 5.5,
                  ),
                ),
                child: Slider(
                  value: audio.volume.clamp(0.0, 1.0),
                  min: 0.0,
                  max: 1.0,
                  onChanged: notifier.setVolume,
                ),
              ),
            ),
            SizedBox(
              width: 36,
              child: Text(
                '${(audio.volume * 100).round()}%',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: tokens.textSecondary,
                ),
              ),
            ),
          ],
        ),

        if (tokens.isOneUi)
          const Divider(
            height: 0.6,
            thickness: 0.6,
            indent: 20,
            endIndent: 20,
            color: OneUi85Tokens.hairline,
          )
        else
          Divider(height: 18, color: tokens.borderColor),

        // External Streaming Shortcuts
        Row(
          children: [
            Expanded(
              child: AdaptiveButton(
                label: 'Spotify',
                icon: Icons.music_note_rounded,
                compact: true,
                expand: true,
                variant: AdaptiveButtonVariant.secondary,
                onPressed: () {
                  if (spotifyUrl.trim().isEmpty) {
                    onOpenMusicSettings();
                  } else {
                    onLaunchUrl(spotifyUrl);
                  }
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AdaptiveButton(
                label: 'YT Music',
                icon: Icons.play_circle_outline_rounded,
                compact: true,
                expand: true,
                variant: AdaptiveButtonVariant.secondary,
                onPressed: () {
                  if (ytMusicUrl.trim().isEmpty) {
                    onOpenMusicSettings();
                  } else {
                    onLaunchUrl(ytMusicUrl);
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );

    if (tokens.isOneUi) {
      return OneUi85UnifiedCard(
        children: [Padding(padding: const EdgeInsets.all(16), child: content)],
      );
    }

    return AdaptiveCard(padding: const EdgeInsets.all(16), child: content);
  }
}

class _AudioMiniIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback? onTap;

  const _AudioMiniIcon({
    required this.icon,
    required this.tooltip,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(icon, size: 22, color: color),
        ),
      ),
    );
  }
}

// =============================================================================
// EXPRESSIVE & DESKTOP TIMER DIAL
// =============================================================================
class _ExpressiveTimerDial extends StatelessWidget {
  final String clockText;
  final String subtitle;
  final double progress;
  final Color accent;
  final Color trackColor;
  final bool isRunning;
  final bool isOneUi;
  final double size;

  const _ExpressiveTimerDial({
    required this.clockText,
    required this.subtitle,
    required this.progress,
    required this.accent,
    required this.trackColor,
    required this.isRunning,
    required this.isOneUi,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = PlatformTokens.of(context);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _RingPainter(
              progress: progress,
              accent: accent,
              trackColor: trackColor,
              strokeWidth: isOneUi ? 9.0 : 13.0,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isRunning
                        ? accent.withValues(alpha: 0.16)
                        : tokens.surfaceElevated,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    isRunning ? 'LIVE' : 'READY',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: isRunning ? accent : tokens.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    clockText,
                    style: TextStyle(
                      fontSize: isOneUi ? 60 : 54,
                      height: 1.0,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.4,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: tokens.textSecondary,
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

class _RingPainter extends CustomPainter {
  final double progress;
  final Color accent;
  final Color trackColor;
  final double strokeWidth;

  const _RingPainter({
    required this.progress,
    required this.accent,
    required this.trackColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    final sweep = (progress.clamp(0.0, 1.0)) * 2 * math.pi;
    if (sweep <= 0.001) return;

    final activePaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accent != accent ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.strokeWidth != strokeWidth;
}

// =============================================================================
// SHAPE-MORPHING HERO PLAY/PAUSE BUTTON & CHIPS
// =============================================================================
class _HeroActionButton extends StatefulWidget {
  final bool isRunning;
  final bool isBreakMode;
  final PlatformTokens tokens;
  final VoidCallback onPressed;

  const _HeroActionButton({
    required this.isRunning,
    required this.isBreakMode,
    required this.tokens,
    required this.onPressed,
  });

  @override
  State<_HeroActionButton> createState() => _HeroActionButtonState();
}

class _HeroActionButtonState extends State<_HeroActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final tint = widget.isBreakMode ? t.accentSecondary : t.accent;
    final bg = widget.isRunning
        ? (t.isM3Expressive ? t.accentContainer : tint.withValues(alpha: 0.2))
        : tint;
    final fg = widget.isRunning
        ? tint
        : (tint.computeLuminance() > 0.5
              ? const Color(0xFF061314)
              : Colors.white);

    final double radius = t.isM3Expressive
        ? ((widget.isRunning || _pressed) ? 20.0 : 999.0)
        : (t.isOneUi ? 999.0 : t.controlRadius);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          height: t.isAndroid ? 56 : 46,
          duration: t.motionDuration,
          curve: t.motionCurve,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(radius),
            border: widget.isRunning
                ? Border.all(color: tint.withValues(alpha: 0.5), width: 1.4)
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.isRunning
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                size: 24,
                color: fg,
              ),
              const SizedBox(width: 8),
              Text(
                widget.isRunning
                    ? 'Pause'
                    : (widget.isBreakMode ? 'Start Break' : 'Start Focus'),
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpressiveMiniAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final PlatformTokens tokens;
  final VoidCallback onTap;

  const _ExpressiveMiniAction({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.tokens,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: tokens.borderColor),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 19, color: tokens.textPrimary),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentedPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color accent;
  final Color? selectedFill;
  final PlatformTokens tokens;
  final VoidCallback onTap;

  const _SegmentedPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.accent,
    this.selectedFill,
    required this.tokens,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: tokens.motionDuration,
        curve: tokens.motionCurve,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? (selectedFill ?? accent.withValues(alpha: 0.2))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? accent : tokens.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? accent : tokens.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MorphChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final PlatformTokens tokens;
  final VoidCallback onTap;

  const _MorphChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.tokens,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = tokens.isM3Expressive
        ? (selected ? 13.0 : 999.0)
        : (tokens.isOneUi ? 999.0 : tokens.chipRadius);
    final onAccent = accent.computeLuminance() > 0.5
        ? const Color(0xFF061314)
        : Colors.white;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: tokens.motionDuration,
        curve: tokens.motionCurve,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? accent
              : (tokens.isOneUi ? tokens.glassFill : tokens.surfaceElevated),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: selected
                ? accent
                : (tokens.isOneUi ? tokens.glassBorder : tokens.borderColor),
            width: 0.9,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? onAccent : tokens.textPrimary,
          ),
        ),
      ),
    );
  }
}
