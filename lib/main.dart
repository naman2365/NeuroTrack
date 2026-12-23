import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
// ignore: deprecated_member_use
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;
import 'package:media_kit/media_kit.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:window_manager/window_manager.dart';

import 'models.dart';
import 'providers.dart';
import 'providers/focus_prefs_controller.dart';
import 'services/focus_shield_service.dart';
import 'services/neuro_cloud_auth_service.dart';
import 'theme/platform_tokens.dart';
import 'ui/adaptive/adaptive_button.dart';
import 'ui/adaptive/adaptive_card.dart';
import 'ui/adaptive/adaptive_shell.dart';
import 'ui/views/analytics_view.dart';
import 'ui/views/focus_view.dart';
import 'ui/views/mentor_view.dart';
import 'ui/views/mini_hud.dart';
import 'ui/views/mistake_notebook_view.dart';
import 'ui/views/onboarding_wizard.dart';
import 'ui/views/settings/settings_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (isDesktopOS) {
    MediaKit.ensureInitialized();
  }

  await Hive.initFlutter();
  await Hive.openBox('study_logs_box');
  await Hive.openBox('settings_box');
  final cloudAuth = NeuroCloudAuthService();
  await cloudAuth.init();
  PlatformTokens.loadSavedAppearance();

  if (!kIsWeb && Platform.isAndroid) {
    final dynColors = await FocusShieldService.getAndroidDynamicColors();
    PlatformTokens.setDynamicColors(dynColors);

    final isSamsung = await FocusShieldService.isSamsungDevice();
    PlatformTokens.androidSkinNotifier.value = isSamsung
        ? AndroidDesignSkin.oneUi9
        : AndroidDesignSkin.material3Expressive;
  }

  if (isDesktopOS) {
    await windowManager.ensureInitialized();
    const windowOptions = WindowOptions(
      size: Size(1180, 780),
      minimumSize: Size(420, 620),
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.normal,
      windowButtonVisibility: true,
    );
    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
      await windowManager.setTitleBarStyle(
        TitleBarStyle.normal,
        windowButtonVisibility: true,
      );
      Win32NativeHelper.applyWindows11Style(isHud: false);
    });
  }

  if (!kIsWeb && Platform.isAndroid) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
  }

  runApp(ProviderScope(child: NeuroTrackApp(cloudAuth: cloudAuth)));
}

Widget wrapIfMaterial3Expressive({
  required NeuroPlatformSkin skin,
  required Brightness brightness,
  required Color seedColor,
  required Widget child,
}) {
  if (skin != NeuroPlatformSkin.material3Expressive) return child;
  final themeData = brightness == Brightness.dark
      ? M3EThemeData.dark(seedColor: seedColor)
      : M3EThemeData.light(seedColor: seedColor);
  return M3ETheme(data: themeData, child: child);
}

class NeuroTrackApp extends StatelessWidget {
  final NeuroCloudAuthService cloudAuth;

  const NeuroTrackApp({super.key, required this.cloudAuth});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        PlatformTokens.androidSkinNotifier,
        PlatformTokens.appearanceNotifier,
      ]),
      builder: (_, _) {
        final prefs = PlatformTokens.appearanceNotifier.value;
        final app = MaterialApp(
          title: 'NeuroTrack',
          debugShowCheckedModeBanner: false,
          themeMode: prefs.themeMode,
          theme: PlatformTokens.buildThemeData(brightness: Brightness.light),
          darkTheme: PlatformTokens.buildThemeData(brightness: Brightness.dark),
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(textScaler: TextScaler.linear(prefs.fontScale)),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: NeuroTrackWorkstation(cloudAuth: cloudAuth),
        );

        if (!kIsWeb && Platform.isWindows) {
          return ExcludeSemantics(child: app);
        }
        return app;
      },
    );
  }
}

class NeuroTrackWorkstation extends ConsumerStatefulWidget {
  final NeuroCloudAuthService cloudAuth;

  const NeuroTrackWorkstation({super.key, required this.cloudAuth});

  @override
  ConsumerState<NeuroTrackWorkstation> createState() =>
      _NeuroTrackWorkstationState();
}

class _NeuroTrackWorkstationState extends ConsumerState<NeuroTrackWorkstation> {
  static const List<NeuroNavItem> _destinations = [
    NeuroNavItem(
      label: 'Focus Studio',
      icon: Icons.timer_outlined,
      activeIcon: Icons.timer_rounded,
    ),
    NeuroNavItem(
      label: 'Analytics',
      icon: Icons.insights_outlined,
      activeIcon: Icons.insights_rounded,
    ),
    NeuroNavItem(
      label: 'AI Mentor',
      icon: Icons.auto_awesome_outlined,
      activeIcon: Icons.auto_awesome_rounded,
    ),
    NeuroNavItem(
      label: 'Mistakes',
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
    ),
  ];

  final FocusShieldService _shieldService = FocusShieldService();
  final ScrollController _oneUiScrollController = ScrollController();
  final FocusPrefsController focusPrefs = FocusPrefsController();

  int _selectedNavIndex = 0;
  bool _showOnboarding = false;
  bool _isMiniHud = false;

  // Timer & Focus Shield State
  String _selectedSubject = 'Physics';
  int _initialMinutes = 75;
  int _secondsRemaining = 75 * 60;
  int _currentSpills = 0;
  bool _isRunning = false;
  bool _isBreakMode = false;
  bool _isStrictMode = true;
  int _graceSecondsLeft = 0;
  bool _isStudySiteAllowed = false;
  bool _pendingShieldAlert = false;
  List<String> _customWhitelist = [];

  Timer? _sessionTimer;
  Timer? _shieldTimer;
  Timer? _syncCooldownTimer;
  String _syncButtonLabel = 'Sync now';
  bool _checkingWindow = false;
  bool _notificationDismissedByUser = false;

  @override
  void initState() {
    super.initState();
    unawaited(focusPrefs.init());
    _initUserDefaults();
    _shieldService.setNotificationActionHandler(_handleNotificationAction);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndroidStartupPermissions();
      if (widget.cloudAuth.isSignedIn) {
        unawaited(syncBearerNow());
      }
    });
  }

  void _handleNotificationAction(String action) {
    if (!mounted) return;
    switch (action) {
      case 'toggle_pause':
        _toggleTimer();
        break;
      case 'add_spill':
        if (!_isBreakMode) {
          setState(() => _currentSpills++);
          _pushLiveTimerNotification(force: true);
        }
        break;
      case 'finish':
        _handleSessionComplete();
        break;
      case 'dismissed':
        _notificationDismissedByUser = true;
        break;
    }
  }

  void _initUserDefaults() {
    final settingsBox = Hive.box('settings_box');
    final logsBox = Hive.box('study_logs_box');

    final completed =
        settingsBox.get('onboarding_completed', defaultValue: false) == true;
    _showOnboarding = !completed && logsBox.isEmpty;

    final savedMins =
        settingsBox.get('default_block_minutes', defaultValue: 75) as int;
    _initialMinutes = savedMins;
    _secondsRemaining = savedMins * 60;
    _isStrictMode =
        settingsBox.get('default_strict_mode', defaultValue: true) == true;
    _customWhitelist = _shieldService.loadCustomKeywords();

    final subjects = ref.read(subjectsProvider);
    if (subjects.isNotEmpty) {
      _selectedSubject = subjects.first;
    }
  }

  Future<void> _checkAndroidStartupPermissions() async {
    if (kIsWeb || !Platform.isAndroid || _showOnboarding || !mounted) return;

    bool hasNotif = await _shieldService.hasAndroidNotificationPermission();
    bool hasUsage = await _shieldService.hasAndroidUsagePermission();
    if ((hasNotif && hasUsage) || !mounted) return;

    final tokens = PlatformTokens.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: tokens.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.borderColor),
          ),
          title: Row(
            children: [
              Icon(
                Icons.verified_user_outlined,
                color: tokens.accent,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(child: Text('Permissions Needed')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Enable the remaining permissions below so NeuroTrack can show Android 16 Live Timer notifications and detect app-switch spills:',
                style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
              ),
              const SizedBox(height: 14),
              if (!hasNotif)
                AdaptiveCard(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      Icon(
                        Icons.notifications_active_outlined,
                        color: tokens.accent,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Live Timer Notifications',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: tokens.textPrimary,
                              ),
                            ),
                            Text(
                              'Keep your countdown visible in the status bar.',
                              style: TextStyle(
                                fontSize: 11,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      AdaptiveButton(
                        label: 'Allow',
                        compact: true,
                        variant: AdaptiveButtonVariant.primary,
                        onPressed: () async {
                          await _shieldService
                              .requestAndroidNotificationPermission();
                          await Future.delayed(
                            const Duration(milliseconds: 500),
                          );
                          final granted = await _shieldService
                              .hasAndroidNotificationPermission();
                          if (ctx.mounted) {
                            setDialogState(() => hasNotif = granted);
                            if (hasNotif && hasUsage) Navigator.of(ctx).pop();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              if (!hasNotif && !hasUsage) const SizedBox(height: 10),
              if (!hasUsage)
                AdaptiveCard(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        color: tokens.accent,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Focus Shield (Usage Access)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: tokens.textPrimary,
                              ),
                            ),
                            Text(
                              'Detect distracting app switches during blocks.',
                              style: TextStyle(
                                fontSize: 11,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      AdaptiveButton(
                        label: 'Grant',
                        compact: true,
                        variant: AdaptiveButtonVariant.primary,
                        onPressed: () async {
                          await _shieldService.requestAndroidUsagePermission();
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                      ),
                    ],
                  ),
                ),
            ],
          ),
          actions: [
            AdaptiveButton(
              label: 'Later',
              compact: true,
              variant: AdaptiveButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    _shieldTimer?.cancel();
    _syncCooldownTimer?.cancel();
    unawaited(focusPrefs.setTimerRunning(false));
    _shieldService.cancelAndroidTimerNotification();
    _oneUiScrollController.dispose();
    focusPrefs.dispose();
    super.dispose();
  }

  String _formatClock(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _pushLiveTimerNotification({bool force = false}) {
    if (kIsWeb || !Platform.isAndroid) return;
    if (_notificationDismissedByUser && !force) return;

    final totalSecs = _initialMinutes * 60;
    final elapsed = (totalSecs - _secondsRemaining).clamp(0, totalSecs);
    final clock = _formatClock(_secondsRemaining);
    final endTimeMillis = _isRunning
        ? DateTime.now().millisecondsSinceEpoch + (_secondsRemaining * 1000)
        : 0;

    final title = _isBreakMode
        ? (_isRunning ? 'Recovery Break' : 'Break Paused • $clock')
        : (_isRunning
              ? '$_selectedSubject Focus'
              : '$_selectedSubject Paused • $clock');
    final body = _isBreakMode
        ? 'Step away from screens and reset working memory.'
        : 'Shield: ${_isStrictMode ? "ON" : "OFF"} • Memory Spills: $_currentSpills';

    _shieldService.updateAndroidTimerNotification(
      title: title,
      body: body,
      shortText: _isRunning ? clock : 'Paused',
      progress: elapsed,
      max: totalSecs,
      isRunning: _isRunning,
      isBreakMode: _isBreakMode,
      endTimeMillis: endTimeMillis,
    );
  }

  void _setDuration(int minutes, {bool isBreak = false}) {
    _stopTimers();
    unawaited(focusPrefs.setTimerRunning(false));
    setState(() {
      _isBreakMode = isBreak;
      _initialMinutes = minutes;
      _secondsRemaining = minutes * 60;
      _isRunning = false;
      _graceSecondsLeft = 0;
      _isStudySiteAllowed = false;
      _pendingShieldAlert = false;
    });
  }

  void _stopTimers({bool cancelNotification = true}) {
    _sessionTimer?.cancel();
    _sessionTimer = null;
    _shieldTimer?.cancel();
    _shieldTimer = null;
    if (cancelNotification) {
      _shieldService.cancelAndroidTimerNotification();
    }
  }

  void _toggleTimer() {
    if (_isRunning) {
      _stopTimers(cancelNotification: false);
      unawaited(focusPrefs.setTimerRunning(false));
      setState(() {
        _isRunning = false;
        _graceSecondsLeft = 0;
        _isStudySiteAllowed = false;
        _pendingShieldAlert = false;
      });
      _pushLiveTimerNotification(force: true);
      return;
    }

    _notificationDismissedByUser = false;
    unawaited(focusPrefs.setTimerRunning(true));
    setState(() => _isRunning = true);
    _pushLiveTimerNotification(force: true);

    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsRemaining > 1) {
        setState(() => _secondsRemaining--);
      } else {
        _stopTimers();
        unawaited(focusPrefs.setTimerRunning(false));
        setState(() {
          _secondsRemaining = 0;
          _isRunning = false;
        });
        SystemSound.play(SystemSoundType.alert);
        if (!_isBreakMode && focusPrefs.autoRecoveryBreak) {
          final recoveryMinutes = ref.read(recommendedBreakProvider);
          setState(() {
            _isBreakMode = true;
            _initialMinutes = recoveryMinutes;
            _secondsRemaining = recoveryMinutes * 60;
            _graceSecondsLeft = 0;
            _isStudySiteAllowed = false;
            _pendingShieldAlert = false;
          });
        } else {
          _handleSessionComplete();
        }
      }
    });

    if ((isDesktopOS || (!kIsWeb && Platform.isAndroid)) &&
        _isStrictMode &&
        !_isBreakMode) {
      _startShieldPolling();
    }
  }

  void _startShieldPolling() {
    _shieldTimer?.cancel();
    _shieldTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted || !_isRunning || _isBreakMode || !_isStrictMode) return;
      if (_checkingWindow) return;
      _checkingWindow = true;

      try {
        final rawTitle = await _shieldService.getActiveWindowTitle();
        if (!mounted || !_isRunning) return;

        final lower = rawTitle.trim().toLowerCase();
        if (lower.isEmpty || lower.contains('neurotrack')) {
          if (_graceSecondsLeft != 0 ||
              _isStudySiteAllowed ||
              _pendingShieldAlert) {
            setState(() {
              _graceSecondsLeft = 0;
              _isStudySiteAllowed = false;
              _pendingShieldAlert = false;
            });
          }
          return;
        }

        final allowed = _shieldService.isAllowedStudyWindow(
          rawTitle: rawTitle,
          selectedSubject: _selectedSubject,
          customKeywords: _customWhitelist,
        );

        if (allowed) {
          if (!_isStudySiteAllowed ||
              _graceSecondsLeft != 0 ||
              _pendingShieldAlert) {
            setState(() {
              _isStudySiteAllowed = true;
              _graceSecondsLeft = 0;
              _pendingShieldAlert = false;
            });
          }
        } else {
          setState(() {
            _isStudySiteAllowed = false;
            if (_graceSecondsLeft <= 0) {
              _graceSecondsLeft = 30;
            } else if (_graceSecondsLeft > 1) {
              _graceSecondsLeft--;
            } else {
              _currentSpills++;
              _pendingShieldAlert = true;
              _graceSecondsLeft = 30;
              SystemSound.play(SystemSoundType.alert);
              _pushLiveTimerNotification();
            }
          });
        }
      } finally {
        _checkingWindow = false;
      }
    });
  }

  Future<void> _toggleMiniHud(bool enable) async {
    if (!isDesktopOS) return;
    if (enable == _isMiniHud) return;

    setState(() => _isMiniHud = enable);

    if (enable) {
      if (await windowManager.isMaximized()) {
        await windowManager.unmaximize();
      }
      await windowManager.setMinimumSize(const Size(300, 175));
      await windowManager.setSize(const Size(330, 186));
      await windowManager.setResizable(false);
      await windowManager.setAlwaysOnTop(true);
      Win32NativeHelper.applyWindows11Style(isHud: true);
    } else {
      await windowManager.setAlwaysOnTop(false);
      await windowManager.setResizable(true);
      await windowManager.setMinimumSize(const Size(420, 620));
      await windowManager.setSize(const Size(1180, 780));
      await windowManager.center();
      Win32NativeHelper.applyWindows11Style(isHud: false);
    }
  }

  Future<void> _handleSessionComplete() async {
    _stopTimers();
    unawaited(focusPrefs.setTimerRunning(false));
    setState(() {
      _isRunning = false;
      _graceSecondsLeft = 0;
      _isStudySiteAllowed = false;
      _pendingShieldAlert = false;
    });

    if (_isMiniHud) {
      await _toggleMiniHud(false);
    }

    if (_isBreakMode) {
      final nextMins = ref.read(recommendedDurationProvider);
      _setDuration(nextMins, isBreak: false);
      return;
    }

    if (!mounted) return;
    await _showLogBlockDialog();
  }

  Future<void> _showLogBlockDialog() async {
    final tokens = PlatformTokens.of(context);
    final elapsedSecs = (_initialMinutes * 60) - _secondsRemaining;
    final loggedMins = elapsedSecs >= 60
        ? (elapsedSecs / 60).round()
        : _initialMinutes;

    int fatigueScore = 3;
    final breadcrumbCtrl = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: tokens.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.borderColor),
          ),
          title: Text('Log $_selectedSubject Block (${loggedMins}m)'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cognitive Fatigue Score: $fatigueScore / 5',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
                Slider(
                  value: fatigueScore.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  label: '$fatigueScore',
                  onChanged: (v) =>
                      setDialogState(() => fatigueScore = v.round()),
                ),
                Text(
                  'Memory Spills recorded: $_currentSpills',
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: breadcrumbCtrl,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: '5-Word Breadcrumb',
                    hintText: 'e.g., Finished Q14, start integration by parts',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            AdaptiveButton(
              label: 'Discard',
              compact: true,
              variant: AdaptiveButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            AdaptiveButton(
              label: 'Save & Start Break',
              compact: true,
              variant: AdaptiveButtonVariant.primary,
              onPressed: () async {
                final log = StudyBlockLog(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  subject: _selectedSubject,
                  durationMinutes: loggedMins,
                  fatigueScore: fatigueScore,
                  memorySpills: _currentSpills,
                  breadcrumb: breadcrumbCtrl.text.trim(),
                  timestamp: DateTime.now(),
                );
                await ref.read(studyLogsProvider.notifier).addLog(log);
                if (widget.cloudAuth.isSignedIn) {
                  unawaited(syncBearerNow());
                }
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              },
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;
    setState(() => _currentSpills = 0);

    if (saved == true) {
      final breakMins = ref.read(recommendedBreakProvider);
      _setDuration(breakMins, isBreak: true);
    } else {
      _setDuration(_initialMinutes, isBreak: false);
    }
  }

  Future<void> _showAddSubjectDialog() async {
    final tokens = PlatformTokens.of(context);
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: tokens.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.borderColor),
        ),
        title: const Text('Add Custom Subject'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'e.g., Organic Chemistry, SAT Reading',
          ),
        ),
        actions: [
          AdaptiveButton(
            label: 'Cancel',
            compact: true,
            variant: AdaptiveButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          AdaptiveButton(
            label: 'Add',
            compact: true,
            variant: AdaptiveButtonVariant.primary,
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) {
                await ref.read(subjectsProvider.notifier).addSubject(name);
                if (mounted) setState(() => _selectedSubject = name);
              }
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showWhitelistDialog() async {
    final tokens = PlatformTokens.of(context);
    final ctrl = TextEditingController(text: _customWhitelist.join(', '));
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: tokens.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.borderColor),
        ),
        title: const Text('Allowed Study Keywords'),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Built-in study sites & subject-relevant YouTube lectures are already allowed. Add extra comma-separated keywords below:',
                style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'e.g., anki, wolfram, jee main, mit ocw',
                ),
              ),
            ],
          ),
        ),
        actions: [
          AdaptiveButton(
            label: 'Cancel',
            compact: true,
            variant: AdaptiveButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          AdaptiveButton(
            label: 'Save Whitelist',
            compact: true,
            variant: AdaptiveButtonVariant.primary,
            onPressed: () async {
              final updated = await _shieldService.saveCustomKeywords(
                ctrl.text,
              );
              if (mounted) setState(() => _customWhitelist = updated);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showMusicSettingsDialog() async {
    final tokens = PlatformTokens.of(context);
    final current = ref.read(musicSettingsProvider);
    final spCtrl = TextEditingController(text: current.spotifyUrl);
    final ytCtrl = TextEditingController(text: current.ytMusicUrl);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: tokens.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.borderColor),
        ),
        title: const Text('External Music Shortcuts'),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: spCtrl,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Spotify Playlist URL',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ytCtrl,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'YouTube Music URL',
                ),
              ),
            ],
          ),
        ),
        actions: [
          AdaptiveButton(
            label: 'Cancel',
            compact: true,
            variant: AdaptiveButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          AdaptiveButton(
            label: 'Save',
            compact: true,
            variant: AdaptiveButtonVariant.primary,
            onPressed: () async {
              await ref
                  .read(musicSettingsProvider.notifier)
                  .updateUrls(spCtrl.text, ytCtrl.text);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showCloudSyncDialog() async {
    final tokens = PlatformTokens.of(context);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: tokens.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.borderColor),
        ),
        title: const Text('Google Account Sync'),
        content: Text(
          widget.cloudAuth.isSignedIn
              ? 'Signed in as ${widget.cloudAuth.email.isEmpty ? widget.cloudAuth.userName : widget.cloudAuth.email}. Sync study logs across NeuroSuite.'
              : 'Sign in with Google to sync study logs across NeuroSuite.',
        ),
        actions: [
          AdaptiveButton(
            label: 'Close',
            compact: true,
            variant: AdaptiveButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          AdaptiveButton(
            label: widget.cloudAuth.isSignedIn ? 'Sync Now' : 'Sign in',
            compact: true,
            variant: AdaptiveButtonVariant.primary,
            onPressed: () async {
              Navigator.of(ctx).pop();
              if (!widget.cloudAuth.isSignedIn) {
                await widget.cloudAuth.signInWithOAuth(provider: 'google');
              } else {
                await syncBearerNow(manual: true);
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showSettingsAndFeedbackDialog() async {
    final tokens = PlatformTokens.of(context);
    final senderCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    String category = 'Feature Idea';
    int rating = 5;
    bool sending = false;
    String? statusMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: tokens.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.borderColor),
          ),
          title: const Text('Setup & Feedback'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AdaptiveCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.auto_fix_high_rounded,
                          color: tokens.accent,
                          size: 19,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Re-run Course Setup Wizard',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              Text(
                                'Update track presets, block rhythm & mentor style.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AdaptiveButton(
                          label: 'Open',
                          compact: true,
                          variant: AdaptiveButtonVariant.secondary,
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            setState(() => _showOnboarding = true);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Send Feedback to Developer',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: senderCtrl,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                      labelText: 'Your Name (Optional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                      labelText: 'Category',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Feature Idea',
                        child: Text('Feature Idea'),
                      ),
                      DropdownMenuItem(
                        value: 'Bug Report',
                        child: Text('Bug Report'),
                      ),
                      DropdownMenuItem(
                        value: 'UI / UX',
                        child: Text('UI / UX'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: msgCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Message',
                      hintText: 'Share a bug or idea...',
                    ),
                  ),
                  if (statusMsg != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      statusMsg!,
                      style: TextStyle(fontSize: 12, color: tokens.accent),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            AdaptiveButton(
              label: 'Close',
              compact: true,
              variant: AdaptiveButtonVariant.ghost,
              onPressed: sending ? null : () => Navigator.of(ctx).pop(),
            ),
            AdaptiveButton(
              label: sending ? 'Sending...' : 'Submit Feedback',
              compact: true,
              variant: AdaptiveButtonVariant.primary,
              onPressed: sending
                  ? null
                  : () async {
                      if (msgCtrl.text.trim().isEmpty) return;
                      setDialogState(() {
                        sending = true;
                        statusMsg = null;
                      });
                      final ok = await ref
                          .read(studyLogsProvider.notifier)
                          .submitFeedbackToCloud(
                            sender: senderCtrl.text,
                            category: category,
                            rating: rating,
                            message: msgCtrl.text,
                          );
                      if (ctx.mounted) {
                        setDialogState(() {
                          sending = false;
                          statusMsg = ok
                              ? 'Feedback sent! Thank you.'
                              : 'Could not reach server. Try again later.';
                          if (ok) msgCtrl.clear();
                        });
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _launchExternalUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  NeuroPlatformSkin _currentSettingsSkin(BuildContext context) {
    final tokens = PlatformTokens.of(context);
    if (tokens.isOneUi) return NeuroPlatformSkin.oneUi;
    if (tokens.isWindows) return NeuroPlatformSkin.windowsFluent;
    if (tokens.isMacOS) return NeuroPlatformSkin.macOs;
    return NeuroPlatformSkin.material3Expressive;
  }

  NeuroSettingsData _buildCurrentSettingsData(BuildContext context) {
    final appearance = PlatformTokens.appearanceNotifier.value;
    final tokens = PlatformTokens.of(context);
    final harmonyIndex = switch (appearance.paletteHarmony) {
      PaletteHarmony.nativeMatch => 0,
      PaletteHarmony.vibrant => 1,
      PaletteHarmony.expressive => 2,
    };

    return NeuroSettingsData(
      userName: widget.cloudAuth.userName,
      accountSubtitle: widget.cloudAuth.accountSubtitle,
      accountEmail: widget.cloudAuth.email,
      avatarInitials: widget.cloudAuth.initials,
      avatarUrl: widget.cloudAuth.pictureUrl,
      syncButtonLabel: _syncButtonLabel,
      isSignedIn: widget.cloudAuth.isSignedIn,
      isGoogleSignedIn: widget.cloudAuth.isGoogleSignedIn,
      appVersion: '2.0.0',
      buildLabel: 'NeuroTrack 2.0',
      platformLabel: tokens.isOneUi
          ? 'Samsung One UI'
          : tokens.isWindows
          ? 'Windows'
          : tokens.isMacOS
          ? 'macOS'
          : 'Android',
      themeMode: appearance.themeMode,
      syncDevicePalette: appearance.syncDeviceAccent,
      accentColor: appearance.customAccentColor,
      frostedFloatingPill: appearance.frostedPillBlur,
      textSizeIndex: appearance.fontScale < 0.96
          ? 0
          : appearance.fontScale > 1.04
          ? 2
          : 1,
      colorHarmonyIndex: harmonyIndex,
      autoRecoveryBreak: focusPrefs.autoRecoveryBreak,
      hapticsEnabled: focusPrefs.hapticsEnabled,
      keepScreenAwake: focusPrefs.keepScreenAwake,
    );
  }

  Future<void> syncBearerNow({bool manual = false}) async {
    if (!mounted || (manual &&
        (_syncButtonLabel == 'Syncing...' ||
            _syncButtonLabel == 'Synced'))) {
      return;
    }
    setState(() => _syncButtonLabel = 'Syncing...');
    final logs = ref
        .read(studyLogsProvider)
        .map((log) => log.toMap())
        .toList();
    final result = await widget.cloudAuth.syncNow(logs: logs);

    if (!mounted) return;
    final remoteLogs = result?['logs'];
    if (remoteLogs is List) {
      await Hive.box('study_logs_box').clear();
      for (final row in remoteLogs) {
        if (row is Map) {
          final log = StudyBlockLog.fromMap(
            Map<String, dynamic>.from(row),
          );
          await Hive.box('study_logs_box').put(log.id, log.toMap());
        }
      }
      ref.read(studyLogsProvider.notifier).reloadLocalLogs();
    }
    ref.read(syncStatusProvider.notifier).state = result == null
        ? 'Offline (Local Hive)'
        : 'Synced just now';
    if (!mounted) return;
    setState(() {
      _syncButtonLabel = result == null ? 'Sync failed' : 'Synced';
    });
    _syncCooldownTimer?.cancel();
    _syncCooldownTimer = Timer(const Duration(minutes: 1), () {
      if (mounted) {
        setState(() => _syncButtonLabel = 'Sync now');
      }
    });
  }

  NeuroSettingsCallbacks _buildSettingsCallbacks() {
    void updateAppearance(
      AppearanceSettings Function(AppearanceSettings) update,
    ) {
      unawaited(
        PlatformTokens.updateAppearance(
          update(PlatformTokens.appearanceNotifier.value),
        ),
      );
    }

    return NeuroSettingsCallbacks(
      onThemeModeChanged: (themeMode) => updateAppearance(
        (appearance) => appearance.copyWith(
          themeMode: switch (themeMode) {
            ThemeMode.system => ThemeMode.system,
            ThemeMode.light => ThemeMode.light,
            ThemeMode.dark => ThemeMode.dark,
          },
        ),
      ),
      onSyncDevicePaletteChanged: (enabled) => updateAppearance(
        (appearance) => appearance.copyWith(syncDeviceAccent: enabled),
      ),
      onAccentColorChanged: (color) => updateAppearance(
        (appearance) => appearance.copyWith(customAccentArgb: color.toARGB32()),
      ),
      onFrostedPillChanged: (enabled) => updateAppearance(
        (appearance) => appearance.copyWith(frostedPillBlur: enabled),
      ),
      onTextSizeChanged: (index) {
        const fontScales = [0.9, 1.0, 1.12];
        updateAppearance(
          (appearance) => appearance.copyWith(fontScale: fontScales[index]),
        );
      },
      onColorHarmonyChanged: (index) {
        final harmony = PaletteHarmony.values[index];
        updateAppearance(
          (appearance) => appearance.copyWith(paletteHarmony: harmony),
        );
      },
      onAutoRecoveryChanged: focusPrefs.setAutoRecoveryBreak,
      onHapticsChanged: focusPrefs.setHapticsEnabled,
      onKeepAwakeChanged: focusPrefs.setKeepScreenAwake,
      onSyncNow: () => unawaited(syncBearerNow(manual: true)),
      onSignOutOrIn: () => widget.cloudAuth.isSignedIn
          ? unawaited(widget.cloudAuth.signOut())
          : unawaited(widget.cloudAuth.signInWithOAuth(provider: 'google')),
    );
  }

  Map<String, dynamic> exportLocalHiveData() {
    final settings = Map<String, dynamic>.from(Hive.box('settings_box').toMap())
      ..removeWhere((key, _) {
        final normalized = key.toString().toLowerCase();
        return normalized.contains('key') ||
            normalized.contains('pin') ||
            normalized.contains('token') ||
            normalized.contains('password') ||
            normalized.contains('secret') ||
            normalized.contains('credential') ||
            normalized == 'cloudflare_sync_id' ||
            normalized == 'local_audio_queue';
      });

    return {
      'logs': Hive.box('study_logs_box').values.toList(),
      'settings': settings,
    };
  }

  void _openSettings(BuildContext context) {
    final currentSkin = _currentSettingsSkin(context);
    final route = currentSkin == NeuroPlatformSkin.oneUi
        ? OneUiPageRoute(
            builder: (_) => ValueListenableBuilder<AppearanceSettings>(
              valueListenable: PlatformTokens.appearanceNotifier,
              builder: (context, _, _) => ListenableBuilder(
                listenable: widget.cloudAuth,
                builder: (context, _) => NeuroSettingsPage(
                  skin: currentSkin,
                  data: _buildCurrentSettingsData(context),
                  callbacks: _buildSettingsCallbacks(),
                ),
              ),
            ),
          )
        : MaterialPageRoute(
            builder: (_) => ValueListenableBuilder<AppearanceSettings>(
              valueListenable: PlatformTokens.appearanceNotifier,
              builder: (context, _, _) => ListenableBuilder(
                listenable: widget.cloudAuth,
                builder: (context, _) => NeuroSettingsPage(
                  skin: currentSkin,
                  data: _buildCurrentSettingsData(context),
                  callbacks: _buildSettingsCallbacks(),
                ),
              ),
            ),
          );
    Navigator.of(context).push(route);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = PlatformTokens.of(context);
    final syncStatus = ref.watch(syncStatusProvider);

    if (_showOnboarding) {
      return OnboardingWizard(
        onComplete: (result) {
          setState(() {
            _showOnboarding = false;
            _selectedSubject = result.firstSubject;
            _initialMinutes = result.defaultMinutes;
            _secondsRemaining = result.defaultMinutes * 60;
            _isStrictMode = result.strictMode;
            _customWhitelist = _shieldService.loadCustomKeywords();
          });
          _checkAndroidStartupPermissions();
        },
      );
    }

    if (_isMiniHud && isDesktopOS) {
      return MiniHudView(
        selectedSubject: _selectedSubject,
        secondsRemaining: _secondsRemaining,
        initialMinutes: _initialMinutes,
        currentSpills: _currentSpills,
        isRunning: _isRunning,
        isBreakMode: _isBreakMode,
        isStrictMode: _isStrictMode,
        graceSecondsLeft: _graceSecondsLeft,
        isStudySiteAllowed: _isStudySiteAllowed,
        pendingShieldAlert: _pendingShieldAlert,
        onToggleTimer: _toggleTimer,
        onIncrementSpill: () => setState(() => _currentSpills++),
        onCompleteSession: _handleSessionComplete,
        onExpand: () => _toggleMiniHud(false),
      );
    }

    Widget activeBody;
    switch (_selectedNavIndex) {
      case 1:
        activeBody = const AnalyticsView();
        break;
      case 2:
        activeBody = MentorView(
          initialSubject: _selectedSubject,
          onApplyStudyBlock: (subject, minutes) async {
            final subjects = ref.read(subjectsProvider);
            if (!subjects.contains(subject)) {
              await ref.read(subjectsProvider.notifier).addSubject(subject);
            }
            if (!mounted) return;
            setState(() {
              _selectedSubject = subject;
              _selectedNavIndex = 0;
            });
            _setDuration(minutes, isBreak: false);
          },
        );
        break;
      case 3:
        activeBody = MistakeNotebookView(
          onDrillMistake: (subject, topic, trap) {
            setState(() {
              _selectedSubject = subject;
              _selectedNavIndex = 2;
            });
            ref
                .read(aiCoachProvider.notifier)
                .askAssistant(
                  userMessage:
                      'Re-drill me on my past mistake in $topic (Trap: $trap). '
                      'Give me a fresh, tricky JEE Advanced problem targeting this exact weak spot. Do not spoil the answer.',
                  currentSubject: subject,
                );
          },
        );
        break;
      default:
        activeBody = FocusView(
          oneUiScrollController: _oneUiScrollController,
          focusPrefs: focusPrefs,
          selectedSubject: _selectedSubject,
          secondsRemaining: _secondsRemaining,
          initialMinutes: _initialMinutes,
          currentSpills: _currentSpills,
          isRunning: _isRunning,
          isBreakMode: _isBreakMode,
          isStrictMode: _isStrictMode,
          graceSecondsLeft: _graceSecondsLeft,
          isStudySiteAllowed: _isStudySiteAllowed,
          pendingShieldAlert: _pendingShieldAlert,
          onSelectSubject: (s) => setState(() => _selectedSubject = s),
          onAddSubject: _showAddSubjectDialog,
          onSetDuration: _setDuration,
          onToggleTimer: _toggleTimer,
          onCompleteSession: _handleSessionComplete,
          onIncrementSpill: () {
            setState(() => _currentSpills++);
            _pushLiveTimerNotification();
          },
          onToggleStrictMode: (v) async {
            if (v && !kIsWeb && Platform.isAndroid) {
              final messenger = ScaffoldMessenger.of(context);
              final hasPerm = await _shieldService.hasAndroidUsagePermission();
              if (!hasPerm) {
                await _shieldService.requestAndroidUsagePermission();
                if (!mounted) return;
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Grant Usage Access to NeuroTrack, then toggle Strict Shield ON.',
                    ),
                  ),
                );
                return;
              }
            }
            setState(() => _isStrictMode = v);
            Hive.box('settings_box').put('default_strict_mode', v);
            if (v &&
                _isRunning &&
                !_isBreakMode &&
                (isDesktopOS || (!kIsWeb && Platform.isAndroid))) {
              _startShieldPolling();
            } else {
              _shieldTimer?.cancel();
            }
            _pushLiveTimerNotification();
          },
          onOpenWhitelist: _showWhitelistDialog,
          onOpenMusicSettings: _showMusicSettingsDialog,
          onLaunchUrl: _launchExternalUrl,
        );
    }

    final syncPill = InkWell(
      onTap: _showCloudSyncDialog,
      borderRadius: BorderRadius.circular(tokens.chipRadius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: tokens.glassFill,
          borderRadius: BorderRadius.circular(tokens.chipRadius),
          border: Border.all(color: tokens.glassBorder, width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              syncStatus.startsWith('Synced')
                  ? Icons.cloud_done_outlined
                  : Icons.cloud_off_outlined,
              size: 13,
              color: syncStatus.startsWith('Synced')
                  ? tokens.accent
                  : tokens.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                syncStatus,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return wrapIfMaterial3Expressive(
      skin: _currentSettingsSkin(context),
      brightness: tokens.brightness,
      seedColor: tokens.accent,
      child: AdaptiveShell(
        destinations: _destinations,
        selectedIndex: _selectedNavIndex,
        onDestinationSelected: (i) => setState(() => _selectedNavIndex = i),
        statusPill: syncPill,
        reserveBottomDockSpace: _selectedNavIndex == 3,
        oneUiScrollController: _oneUiScrollController,
        headerActions: [
          if (isDesktopOS)
            AdaptiveIconButton(
              icon: Icons.picture_in_picture_alt_rounded,
              size: 30,
              framed: false,
              tooltip: 'Pin Mini-HUD',
              onPressed: () => _toggleMiniHud(true),
            ),
          AdaptiveIconButton(
            icon: Icons.cloud_sync_outlined,
            size: 30,
            framed: false,
            tooltip: 'Cloud Sync Settings',
            onPressed: _showCloudSyncDialog,
          ),
          AdaptiveIconButton(
            icon: Icons.tune_rounded,
            size: 30,
            framed: false,
            tooltip: 'Setup Wizard & Feedback',
            onPressed: _showSettingsAndFeedbackDialog,
          ),
          AdaptiveIconButton(
            icon: Icons.settings_outlined,
            tooltip: 'Settings',
            framed: false,
            onPressed: () => _openSettings(context),
          ),
        ],
        body: activeBody,
      ),
    );
  }
}
