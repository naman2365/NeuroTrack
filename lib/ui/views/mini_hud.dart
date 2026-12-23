import 'dart:ui' show ImageFilter;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';
import '../../services/audio_hub_service.dart';
import '../../theme/platform_tokens.dart';
import '../adaptive/adaptive_button.dart';

class MiniHudView extends ConsumerWidget {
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
  final VoidCallback onToggleTimer;
  final VoidCallback onIncrementSpill;
  final VoidCallback onCompleteSession;
  final VoidCallback onExpand;

  const MiniHudView({
    super.key,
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
    required this.onToggleTimer,
    required this.onIncrementSpill,
    required this.onCompleteSession,
    required this.onExpand,
  });

  String _formatTime(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = PlatformTokens.of(context);
    final audio = ref.watch(audioHubProvider);
    final audioCtrl = ref.read(audioHubProvider.notifier);

    final accentColor = isBreakMode ? tokens.accentSecondary : tokens.accent;
    final isSpillWarning =
        !isStudySiteAllowed && pendingShieldAlert && graceSecondsLeft > 0;

    final Color statusColor = isStudySiteAllowed
        ? Colors.greenAccent
        : (isSpillWarning
            ? Colors.redAccent
            : (graceSecondsLeft > 0 ? Colors.deepOrangeAccent : accentColor));

    final String shieldLabel = isStudySiteAllowed
        ? 'STUDY OK'
        : (isSpillWarning
            ? 'SPILL • ${graceSecondsLeft}s'
            : (graceSecondsLeft > 0 ? '${graceSecondsLeft}s' : 'SHIELD'));

    final Color badgeBg = isStudySiteAllowed
        ? Colors.green.withValues(alpha: 0.28)
        : (isSpillWarning
            ? Colors.redAccent.withValues(alpha: 0.30)
            : (graceSecondsLeft > 0
                ? Colors.deepOrange.withValues(alpha: 0.32)
                : Colors.white.withValues(alpha: 0.07)));

    final Color badgeFg = isStudySiteAllowed
        ? Colors.greenAccent
        : (isSpillWarning
            ? Colors.redAccent
            : (graceSecondsLeft > 0 ? Colors.orangeAccent : tokens.accent));

    final totalSecs = initialMinutes * 60;
    final progress = totalSecs > 0
        ? ((totalSecs - secondsRemaining) / totalSecs).clamp(0.0, 1.0)
        : 0.0;
    final timeStr = _formatTime(secondsRemaining);

    return Scaffold(
      backgroundColor: tokens.surfaceBg,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onPanStart: (_) {
          if (isDesktopOS) windowManager.startDragging();
        },
        child: Container(
          decoration: BoxDecoration(
            color: tokens.surfaceBg,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [tokens.surfaceElevated, tokens.scaffoldBg],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Native 2px top status indicator strip
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 2,
                width: double.infinity,
                color: (isStudySiteAllowed || graceSecondsLeft > 0)
                    ? statusColor.withValues(alpha: 0.9)
                    : Colors.white.withValues(alpha: 0.06),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isRunning ? statusColor : Colors.white38,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              isBreakMode ? 'Recovery' : selectedSubject,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                          if (isStrictMode && !isBreakMode) ...[
                            const SizedBox(width: 7),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              transitionBuilder: (child, anim) {
                                return AnimatedBuilder(
                                  animation: anim,
                                  builder: (context, inner) {
                                    final blur = (1.0 - anim.value) * 1.8;
                                    return ImageFiltered(
                                      imageFilter: ImageFilter.blur(
                                        sigmaX: blur,
                                        sigmaY: blur * 0.5,
                                      ),
                                      child: FadeTransition(
                                        opacity: anim,
                                        child: inner,
                                      ),
                                    );
                                  },
                                  child: child,
                                );
                              },
                              child: Container(
                                key: ValueKey(shieldLabel),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeBg,
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                    color: badgeFg.withValues(alpha: 0.35),
                                    width: 0.7,
                                  ),
                                ),
                                child: Text(
                                  shieldLabel,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: badgeFg,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AdaptiveIconButton(
                          icon: Icons.skip_previous,
                          size: 28,
                          tooltip: 'Previous Track',
                          onPressed: () => audioCtrl.skipTrack(-1),
                        ),
                        const SizedBox(width: 4),
                        AdaptiveIconButton(
                          icon: audio.isPlaying
                              ? Icons.music_note
                              : Icons.music_off_outlined,
                          size: 28,
                          color: audio.isPlaying
                              ? tokens.accent
                              : tokens.textSecondary,
                          tooltip: audio.isPlaying ? 'Pause Music' : 'Play Music',
                          onPressed: audioCtrl.togglePlayPause,
                        ),
                        const SizedBox(width: 4),
                        AdaptiveIconButton(
                          icon: Icons.skip_next,
                          size: 28,
                          tooltip: 'Next Track',
                          onPressed: () => audioCtrl.skipTrack(1),
                        ),
                        const SizedBox(width: 6),
                        AdaptiveIconButton(
                          icon: Icons.open_in_full,
                          size: 28,
                          color: tokens.textPrimary,
                          tooltip: 'Expand Dashboard',
                          onPressed: onExpand,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 190),
                transitionBuilder: (child, anim) {
                  return AnimatedBuilder(
                    animation: anim,
                    builder: (context, inner) {
                      final blur = (1.0 - anim.value) * 1.8;
                      return ImageFiltered(
                        imageFilter: ImageFilter.blur(
                          sigmaX: 0.2,
                          sigmaY: blur,
                        ),
                        child: FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween(
                              begin: const Offset(0, 0.08),
                              end: Offset.zero,
                            ).animate(CurvedAnimation(
                              parent: anim,
                              curve: Curves.easeOutCubic,
                            )),
                            child: inner,
                          ),
                        ),
                      );
                    },
                    child: child,
                  );
                },
                child: Text(
                  timeStr,
                  key: ValueKey(timeStr),
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.0,
                    color: isBreakMode
                        ? tokens.accentSecondary
                        : tokens.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: AdaptiveButton(
                        label: isRunning ? 'Pause' : 'Start',
                        icon: isRunning ? Icons.pause : Icons.play_arrow,
                        compact: true,
                        expand: true,
                        variant: AdaptiveButtonVariant.primary,
                        onPressed: onToggleTimer,
                      ),
                    ),
                    if (!isBreakMode) ...[
                      const SizedBox(width: 8),
                      AdaptiveButton(
                        label: 'Spill ($currentSpills)',
                        icon: Icons.warning_amber_rounded,
                        compact: true,
                        variant: AdaptiveButtonVariant.secondary,
                        onPressed: onIncrementSpill,
                      ),
                    ],
                    const SizedBox(width: 8),
                    AdaptiveIconButton(
                      icon: Icons.check_circle_outline,
                      size: 30,
                      color: tokens.accent,
                      tooltip: 'Finish & Log Block',
                      onPressed: onCompleteSession,
                    ),
                  ],
                ),
              ),
              LinearProgressIndicator(
                value: progress,
                minHeight: 3,
                backgroundColor: Colors.white.withValues(alpha: 0.06),
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}