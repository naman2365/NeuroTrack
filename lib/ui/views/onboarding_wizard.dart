import 'dart:ui' show ImageFilter;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../providers.dart';
import '../../theme/platform_tokens.dart';
import '../adaptive/adaptive_button.dart';
import '../adaptive/adaptive_card.dart';

class OnboardingResult {
  final String firstSubject;
  final int defaultMinutes;
  final bool strictMode;

  const OnboardingResult({
    required this.firstSubject,
    required this.defaultMinutes,
    required this.strictMode,
  });
}

class _TrackPreset {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> subjects;
  final int recommendedMinutes;

  const _TrackPreset({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.subjects,
    required this.recommendedMinutes,
  });
}

class OnboardingWizard extends ConsumerStatefulWidget {
  final ValueChanged<OnboardingResult> onComplete;

  const OnboardingWizard({
    super.key,
    required this.onComplete,
  });

  @override
  ConsumerState<OnboardingWizard> createState() => _OnboardingWizardState();
}

class _OnboardingWizardState extends ConsumerState<OnboardingWizard> {
  static const List<_TrackPreset> _tracks = [
    _TrackPreset(
      id: 'jee',
      title: 'JEE Main & Advanced',
      subtitle: 'Physics, Chemistry & Mathematics deep problem blocks',
      icon: Icons.science_rounded,
      subjects: ['Physics', 'Chemistry', 'Mathematics'],
      recommendedMinutes: 75,
    ),
    _TrackPreset(
      id: 'sat',
      title: 'Digital SAT Prep',
      subtitle: 'Reading, Writing & timed Math module sprints',
      icon: Icons.menu_book_rounded,
      subjects: ['SAT Math', 'SAT Reading & Writing'],
      recommendedMinutes: 45,
    ),
    _TrackPreset(
      id: 'coding',
      title: 'Engineering & Code',
      subtitle: 'Algorithms, Flutter, Python & systems build sessions',
      icon: Icons.code_rounded,
      subjects: ['Computer Science', 'Mathematics', 'System Design'],
      recommendedMinutes: 60,
    ),
    _TrackPreset(
      id: 'custom',
      title: 'Custom Focus Track',
      subtitle: 'Build your own subject list and block rhythm',
      icon: Icons.auto_awesome_rounded,
      subjects: ['Deep Work'],
      recommendedMinutes: 50,
    ),
  ];

  static const List<int> _rhythmOptions = [25, 45, 60, 75, 90];

  static const List<(String, String, String, IconData)> _mentorStyles = [
    (
      'socratic',
      'Socratic Coach',
      'Hints and guided nudges without spoiling full solutions.',
      Icons.psychology_rounded,
    ),
    (
      'strict',
      'Exam Drillmaster',
      'Direct, high-yield critique focused on speed and traps.',
      Icons.bolt_rounded,
    ),
    (
      'calm',
      'Concept Builder',
      'First-principles breakdowns with clear intuition.',
      Icons.spa_rounded,
    ),
  ];

  final PageController _pageController = PageController();
  final TextEditingController _customSubjectCtrl = TextEditingController();

  int _step = 0;
  String _selectedTrackId = 'jee';
  int _defaultMinutes = 75;
  bool _strictMode = true;
  String _mentorStyle = 'socratic';
  bool _saving = false;

  _TrackPreset get _activeTrack =>
      _tracks.firstWhere((t) => t.id == _selectedTrackId);

  @override
  void dispose() {
    _pageController.dispose();
    _customSubjectCtrl.dispose();
    super.dispose();
  }

  void _goToStep(int target) {
    setState(() => _step = target);
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _finishOnboarding() async {
    if (_saving) return;
    setState(() => _saving = true);

    final settingsBox = Hive.box('settings_box');
    final subjectsNotifier = ref.read(subjectsProvider.notifier);
    final existingSubjects = ref.read(subjectsProvider);

    final customName = _customSubjectCtrl.text.trim();
    final trackSubjects = _selectedTrackId == 'custom' && customName.isNotEmpty
        ? [customName]
        : _activeTrack.subjects;

    for (final s in trackSubjects) {
      if (!existingSubjects.contains(s)) {
        await subjectsNotifier.addSubject(s);
      }
    }

    await settingsBox.put('onboarding_completed', true);
    await settingsBox.put('study_track', _selectedTrackId);
    await settingsBox.put('default_block_minutes', _defaultMinutes);
    await settingsBox.put('default_strict_mode', _strictMode);
    await settingsBox.put('mentor_style', _mentorStyle);

    if (!mounted) return;
    widget.onComplete(
      OnboardingResult(
        firstSubject: trackSubjects.first,
        defaultMinutes: _defaultMinutes,
        strictMode: _strictMode,
      ),
    );
  }

  Color _onAccent(Color accent) =>
      accent.computeLuminance() > 0.5 ? const Color(0xFF0A0D12) : Colors.white;

  @override
  Widget build(BuildContext context) {
    final tokens = PlatformTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.scaffoldBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (tokens.isOneUi) _OneUiOnboardingMesh(tokens: tokens),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header & Spring-Animated Progress Pills
                      Row(
                        children: [
                          _ExpressiveHeroBadge(
                            icon: Icons.hourglass_top_rounded,
                            accent: tokens.accent,
                            container: tokens.accentContainer,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'NeuroTrack',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Step ${_step + 1} of 3',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: List.generate(3, (i) {
                              final active = i == _step;
                              final done = i < _step;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutBack,
                                margin: const EdgeInsets.only(left: 6),
                                height: 10,
                                width: active ? 32 : 10,
                                decoration: BoxDecoration(
                                  color: active || done
                                      ? tokens.accent
                                      : tokens.surfaceElevated,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      // Multi-Step Pages
                      Expanded(
                        child: PageView(
                          controller: _pageController,
                          physics: const NeverScrollableScrollPhysics(),
                          children: [
                            _buildTrackStep(tokens),
                            _buildRhythmStep(tokens),
                            _buildMentorStep(tokens),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Bottom Action Dock
                      Row(
                        children: [
                          if (_step > 0) ...[
                            AdaptiveButton(
                              label: 'Back',
                              icon: Icons.arrow_back_rounded,
                              variant: AdaptiveButtonVariant.secondary,
                              onPressed:
                                  _saving ? null : () => _goToStep(_step - 1),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: AdaptiveButton(
                              label: _step < 2
                                  ? 'Continue'
                                  : (_saving
                                      ? 'Setting up...'
                                      : 'Launch NeuroTrack'),
                              icon: _step < 2
                                  ? Icons.arrow_forward_rounded
                                  : Icons.rocket_launch_rounded,
                              variant: AdaptiveButtonVariant.primary,
                              expand: true,
                              onPressed: _saving
                                  ? null
                                  : () {
                                      if (_step < 2) {
                                        _goToStep(_step + 1);
                                      } else {
                                        _finishOnboarding();
                                      }
                                    },
                            ),
                          ),
                        ],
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

  Widget _buildTrackStep(PlatformTokens tokens) {
    return ListView(
      physics: tokens.scrollPhysics,
      children: [
        Text(
          'Choose your\nstudy track.',
          style: TextStyle(
            fontSize: 34,
            height: 1.08,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
            color: tokens.isOneUi ? tokens.accent : tokens.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'We preload your subjects and tune session durations to match your exam rhythm.',
          style: TextStyle(fontSize: 14, color: tokens.textSecondary),
        ),
        const SizedBox(height: 20),
        for (final track in _tracks) ...[
          _ExpressiveSelectCard(
            title: track.title,
            subtitle: track.subtitle,
            icon: track.icon,
            selected: _selectedTrackId == track.id,
            badgeText: '${track.recommendedMinutes}m',
            onTap: () {
              setState(() {
                _selectedTrackId = track.id;
                _defaultMinutes = track.recommendedMinutes;
              });
            },
          ),
          const SizedBox(height: 10),
        ],
        if (_selectedTrackId == 'custom') ...[
          const SizedBox(height: 4),
          AdaptiveCard(
            elevated: true,
            padding: const EdgeInsets.all(14),
            child: TextField(
              controller: _customSubjectCtrl,
              style: TextStyle(color: tokens.textPrimary),
              decoration: InputDecoration(
                labelText: 'First Subject Name',
                hintText: 'e.g., Organic Chemistry, Calculus',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRhythmStep(PlatformTokens tokens) {
    final onAccent = _onAccent(tokens.accent);

    return ListView(
      physics: tokens.scrollPhysics,
      children: [
        Text(
          'Tune your\nfocus rhythm.',
          style: TextStyle(
            fontSize: 34,
            height: 1.08,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
            color: tokens.isOneUi ? tokens.accent : tokens.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Pick your default deep-work block length and Focus Shield behavior.',
          style: TextStyle(fontSize: 14, color: tokens.textSecondary),
        ),
        const SizedBox(height: 22),

        AdaptiveCard(
          elevated: true,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Default Block',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Text(
                      '$_defaultMinutes min',
                      key: ValueKey(_defaultMinutes),
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: tokens.accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _rhythmOptions.map((mins) {
                  final active = _defaultMinutes == mins;
                  final radius = tokens.isM3Expressive
                      ? (active ? 14.0 : 999.0)
                      : 999.0;

                  return GestureDetector(
                    onTap: () => setState(() => _defaultMinutes = mins),
                    child: AnimatedContainer(
                      duration: tokens.motionDuration,
                      curve: tokens.motionCurve,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? tokens.accent
                            : (tokens.isOneUi
                                ? tokens.glassFill
                                : tokens.surface),
                        borderRadius: BorderRadius.circular(radius),
                        border: Border.all(
                          color: active
                              ? tokens.accent
                              : (tokens.isOneUi
                                  ? tokens.glassBorder
                                  : tokens.borderColor),
                        ),
                      ),
                      child: Text(
                        '${mins}m',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: active ? onAccent : tokens.textPrimary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        AdaptiveCard(
          elevated: true,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          onTap: () => setState(() => _strictMode = !_strictMode),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _strictMode ? tokens.accentContainer : tokens.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.shield_rounded,
                  color: _strictMode ? tokens.accent : tokens.textSecondary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Strict Focus Shield',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tracks distracting app switches and logs memory spills.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _strictMode,
                onChanged: (v) => setState(() => _strictMode = v),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMentorStep(PlatformTokens tokens) {
    return ListView(
      physics: tokens.scrollPhysics,
      children: [
        Text(
          'Personalize\nyour mentor.',
          style: TextStyle(
            fontSize: 34,
            height: 1.08,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
            color: tokens.isOneUi ? tokens.accent : tokens.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Pick how Groq AI guides you through tough doubts and mistake drills.',
          style: TextStyle(fontSize: 14, color: tokens.textSecondary),
        ),
        const SizedBox(height: 18),
        for (final style in _mentorStyles) ...[
          _ExpressiveSelectCard(
            title: style.$2,
            subtitle: style.$3,
            icon: style.$4,
            selected: _mentorStyle == style.$1,
            onTap: () => setState(() => _mentorStyle = style.$1),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// Ambient multi-orb backdrop for Samsung One UI onboarding
class _OneUiOnboardingMesh extends StatelessWidget {
  final PlatformTokens tokens;

  const _OneUiOnboardingMesh({required this.tokens});

  @override
  Widget build(BuildContext context) {
    final isDark = tokens.isDark;
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(color: tokens.canvas),
          Positioned(
            top: -110,
            left: -80,
            width: 340,
            height: 340,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    tokens.meshOrb1.withValues(alpha: isDark ? 0.45 : 0.65),
                    tokens.meshOrb1.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 140,
            right: -90,
            width: 320,
            height: 360,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    tokens.meshOrb3.withValues(alpha: isDark ? 0.32 : 0.55),
                    tokens.meshOrb3.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -90,
            left: -40,
            right: -40,
            height: 340,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.1, 0.4),
                  radius: 0.95,
                  colors: [
                    tokens.meshOrb2.withValues(alpha: isDark ? 0.36 : 0.72),
                    tokens.meshOrb2.withValues(alpha: 0.0),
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

class _ExpressiveHeroBadge extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final Color container;

  const _ExpressiveHeroBadge({
    required this.icon,
    required this.accent,
    required this.container,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: container,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.35), width: 1.2),
      ),
      child: Icon(icon, color: accent, size: 24),
    );
  }
}

/// Shape-morphing M3 Expressive card / Frosted Glass One UI card
class _ExpressiveSelectCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final String? badgeText;
  final VoidCallback onTap;

  const _ExpressiveSelectCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    this.badgeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = PlatformTokens.of(context);
    final onAccent = tokens.accent.computeLuminance() > 0.5
        ? const Color(0xFF0A0D12)
        : Colors.white;

    final double radius = tokens.isM3Expressive
        ? (selected ? 18.0 : 28.0)
        : tokens.cardRadius;

    final innerContent = AnimatedContainer(
      duration: tokens.motionDuration,
      curve: tokens.motionCurve,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: selected
            ? tokens.accentContainer
            : (tokens.isOneUi ? tokens.glassFill : tokens.surface),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: selected
              ? tokens.accent
              : (tokens.isOneUi ? tokens.glassBorder : tokens.borderColor),
          width: selected ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: tokens.motionDuration,
            curve: tokens.motionCurve,
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: selected ? tokens.accent : tokens.surfaceElevated,
              borderRadius: BorderRadius.circular(
                tokens.isM3Expressive ? (selected ? 14 : 999) : 16,
              ),
            ),
            child: Icon(
              icon,
              size: 22,
              color: selected ? onAccent : tokens.textSecondary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (badgeText != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: selected
                    ? tokens.accent.withValues(alpha: 0.22)
                    : tokens.surfaceElevated,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badgeText!,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? tokens.accent : tokens.textSecondary,
                ),
              ),
            ),
          ],
          const SizedBox(width: 8),
          AnimatedScale(
            scale: selected ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutBack,
            child: Icon(
              Icons.check_circle_rounded,
              color: tokens.accent,
              size: 22,
            ),
          ),
        ],
      ),
    );

    return GestureDetector(
      onTap: onTap,
      child: tokens.isOneUi
          ? ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: innerContent,
              ),
            )
          : innerContent,
    );
  }
}
