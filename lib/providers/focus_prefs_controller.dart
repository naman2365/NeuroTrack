import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class FocusPrefsController extends ChangeNotifier {
  static const _boxName = 'neurotrack_prefs';
  static const _kAutoRecovery = 'auto_recovery_break';
  static const _kHaptics = 'tactile_haptics';
  static const _kKeepAwake = 'keep_screen_awake';

  Box? _box;

  bool _autoRecoveryBreak = true;
  bool _hapticsEnabled = true;
  bool _keepScreenAwake = true;
  bool _timerRunning = false;

  bool get autoRecoveryBreak => _autoRecoveryBreak;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get keepScreenAwake => _keepScreenAwake;

  Future<void> init() async {
    _box = await Hive.openBox(_boxName);
    _autoRecoveryBreak = _box!.get(_kAutoRecovery, defaultValue: true) as bool;
    _hapticsEnabled = _box!.get(_kHaptics, defaultValue: true) as bool;
    _keepScreenAwake = _box!.get(_kKeepAwake, defaultValue: true) as bool;
    notifyListeners();
  }

  Future<void> setAutoRecoveryBreak(bool value) async {
    _autoRecoveryBreak = value;
    await _box?.put(_kAutoRecovery, value);
    notifyListeners();
  }

  Future<void> setHapticsEnabled(bool value) async {
    _hapticsEnabled = value;
    await _box?.put(_kHaptics, value);
    if (value) HapticFeedback.lightImpact();
    notifyListeners();
  }

  Future<void> setKeepScreenAwake(bool value) async {
    _keepScreenAwake = value;
    await _box?.put(_kKeepAwake, value);
    await _syncWakelock();
    notifyListeners();
  }

  /// Call this whenever the Focus Block starts, pauses, or finishes.
  Future<void> setTimerRunning(bool running) async {
    _timerRunning = running;
    await _syncWakelock();
  }

  /// Call this on primary timer buttons (Start / Finish / +1 Spill).
  void triggerHaptic() {
    if (_hapticsEnabled) HapticFeedback.lightImpact();
  }

  Future<void> _syncWakelock() async {
    await WakelockPlus.toggle(enable: _timerRunning && _keepScreenAwake);
  }
}
