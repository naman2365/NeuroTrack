import 'dart:core';
import 'dart:ffi';
import 'dart:io' show Platform, Process;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';

typedef DynamicColorMap = Map<String, int>;
class FocusShieldService {
  static const MethodChannel _androidChannel =
      MethodChannel('com.neuroflow/focus_shield');

  static const List<String> _builtInStudyKeywords = [
    'neurotrack',
    'khan academy',
    'ncert',
    'jee',
    'sat',
    'college board',
    'physics wallah',
    'unacademy',
    'vedantu',
    'marks app',
    'toppr',
    'wolfram',
    'desmos',
    'wikipedia',
    'brilliant',
    'coursera',
    'mit ocw',
    'stackoverflow',
    'github',
    'visual studio code',
    'vs code',
    'android studio',
    'flutter',
    'python',
    'notion',
    'obsidian',
    'anki',
    'onenote',
    'pdf',
    'acrobat',
    'calculator',
  ];

  static const List<String> _distractionKeywords = [
    'instagram',
    'tiktok',
    'snapchat',
    'netflix',
    'prime video',
    'hotstar',
    'disney+',
    'reddit',
    'twitter',
    'x.com',
    'facebook',
    'whatsapp',
    'discord',
    'twitch',
    'steam',
    'bgmi',
    'valorant',
    'gta',
    'shorts',
  ];

  final Box _settingsBox = Hive.box('settings_box');

  /// Strictly detects Samsung OEMs to lock the native One UI interface
  static Future<bool> isSamsungDevice() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final manufacturer =
          await _androidChannel.invokeMethod<String>('getDeviceManufacturer');
      return (manufacturer ?? '').toLowerCase().contains('samsung');
    } catch (_) {
      return false;
    }
  }

  /// Reads the device's system Color Palette (Android 12+ / One UI dynamic theme)
  static Future<DynamicColorMap?> getAndroidDynamicColors() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      final raw = await _androidChannel
          .invokeMapMethod<String, dynamic>('getSystemAccentColors');
      if (raw == null) return null;
      return raw.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return null;
    }
  }

  List<String> loadCustomKeywords() {
    final raw = _settingsBox.get('custom_whitelist_keywords');
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim().toLowerCase())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return [];
  }

  Future<List<String>> saveCustomKeywords(String rawCommaSeparated) async {
    final parsed = rawCommaSeparated
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();
    await _settingsBox.put('custom_whitelist_keywords', parsed);
    return parsed;
  }

  Future<bool> hasAndroidUsagePermission() async {
    if (kIsWeb || !Platform.isAndroid) return true;
    try {
      final res =
          await _androidChannel.invokeMethod<bool>('hasUsagePermission');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> requestAndroidUsagePermission() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _androidChannel.invokeMethod('requestUsagePermission');
    } catch (_) {}
  }

  Future<bool> hasAndroidNotificationPermission() async {
    if (kIsWeb || !Platform.isAndroid) return true;
    try {
      final res =
          await _androidChannel.invokeMethod<bool>('hasNotificationPermission');
      return res ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> requestAndroidNotificationPermission() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _androidChannel.invokeMethod('requestNotificationPermission');
    } catch (_) {}
  }

  /// Listens for Pause/Resume, +1 Spill, Finish, and swipe-dismiss events from Android notifications
  void setNotificationActionHandler(void Function(String action) onAction) {
    if (kIsWeb || !Platform.isAndroid) return;
    _androidChannel.setMethodCallHandler((call) async {
      if (call.method == 'onNotificationAction') {
        final action = call.arguments?.toString() ?? '';
        if (action.isNotEmpty) onAction(action);
      }
    });
  }

  /// Sends the live countdown, chronometer end timestamp, and action state to FocusTimerService
  Future<void> updateAndroidTimerNotification({
    required String title,
    required String body,
    String shortText = '',
    required int progress,
    required int max,
    required bool isRunning,
    required bool isBreakMode,
    required int endTimeMillis,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _androidChannel.invokeMethod('updateTimerNotification', {
        'title': title,
        'body': body,
        'shortText': shortText,
        'progress': progress,
        'max': max,
        'isRunning': isRunning,
        'isBreakMode': isBreakMode,
        'endTimeMillis': endTimeMillis,
      });
    } catch (_) {}
  }

  Future<void> cancelAndroidTimerNotification() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _androidChannel.invokeMethod('cancelTimerNotification');
    } catch (_) {}
  }

  Future<String> getActiveWindowTitle() async {
    if (kIsWeb) return '';

    if (Platform.isAndroid) {
      try {
        final app =
            await _androidChannel.invokeMethod<String>('getForegroundApp');
        return app ?? '';
      } catch (_) {
        return '';
      }
    }

    if (Platform.isWindows) {
      try {
        const script = r'''
Add-Type @"
using System;
using System.Runtime.InteropServices;
using System.Text;
public class WinTitle {
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder text, int count);
}
"@
$h = [WinTitle]::GetForegroundWindow()
$sb = New-Object System.Text.StringBuilder 256
[void][WinTitle]::GetWindowText($h, $sb, 256)
$sb.ToString()
''';
        final res = await Process.run(
          'powershell',
          ['-NoProfile', '-NonInteractive', '-Command', script],
        );
        return res.stdout.toString().trim();
      } catch (_) {
        return '';
      }
    }

    if (Platform.isMacOS) {
      try {
        final res = await Process.run('osascript', [
          '-e',
          'tell application "System Events" to get name of first application process whose frontmost is true',
        ]);
        return res.stdout.toString().trim();
      } catch (_) {
        return '';
      }
    }

    if (Platform.isLinux) {
      try {
        final res =
            await Process.run('xdotool', ['getactivewindow', 'getwindowname']);
        return res.stdout.toString().trim();
      } catch (_) {
        return '';
      }
    }

    return '';
  }

  bool isAllowedStudyWindow({
    required String rawTitle,
    required String selectedSubject,
    required List<String> customKeywords,
  }) {
    final lower = rawTitle.trim().toLowerCase();
    if (lower.isEmpty || lower.contains('neurotrack')) return true;

    for (final bad in _distractionKeywords) {
      if (lower.contains(bad)) return false;
    }

    final subjTokens = selectedSubject
        .toLowerCase()
        .split(RegExp(r'[\s/]+'))
        .where((t) => t.length >= 3);
    for (final token in subjTokens) {
      if (lower.contains(token)) return true;
    }

    for (final kw in customKeywords) {
      if (kw.isNotEmpty && lower.contains(kw)) return true;
    }

    for (final kw in _builtInStudyKeywords) {
      if (lower.contains(kw)) return true;
    }

    return false;
  }
}

/// Applies native Windows 11 DWM rounded corners, light/dark titlebar, and border styling.
class Win32NativeHelper {
  static const int _dwmwaUseImmersiveDarkMode = 20;
  static const int _dwmwaWindowCornerPreference = 33;
  static const int _dwmwaBorderColor = 34;
  static const int _dwmwaCaptionColor = 35;

  static const int _dwmwcpRound = 2;
  static const int _dwmwcpRoundSmall = 3;
  static const int _dwmColorDefault = 0xFFFFFFFF;
  static const int _lptr = 0x0040;

  static bool? _appliedDark;
  static bool? _appliedHud;

  static void applyWindows11Style({bool isHud = false, bool isDark = true}) {
    if (kIsWeb || !Platform.isWindows) return;
    if (_appliedDark == isDark && _appliedHud == isHud) return;

    try {
      final user32 = DynamicLibrary.open('user32.dll');
      final dwmapi = DynamicLibrary.open('dwmapi.dll');
      final kernel32 = DynamicLibrary.open('kernel32.dll');

      final getActiveWindow = user32.lookupFunction<IntPtr Function(),
          int Function()>('GetActiveWindow');
      final getForegroundWindow = user32.lookupFunction<IntPtr Function(),
          int Function()>('GetForegroundWindow');

      final dwmSetWindowAttribute = dwmapi.lookupFunction<
          Int32 Function(IntPtr hwnd, Uint32 dwAttribute,
              Pointer<Uint32> pvAttribute, Uint32 cbAttribute),
          int Function(int hwnd, int dwAttribute, Pointer<Uint32> pvAttribute,
              int cbAttribute)>('DwmSetWindowAttribute');

      final localAlloc = kernel32.lookupFunction<
          Pointer<Uint32> Function(Uint32 uFlags, IntPtr uBytes),
          Pointer<Uint32> Function(int uFlags, int uBytes)>('LocalAlloc');
      final localFree = kernel32.lookupFunction<
          Pointer<Void> Function(Pointer<Uint32> hMem),
          Pointer<Void> Function(Pointer<Uint32> hMem)>('LocalFree');

      int hwnd = getActiveWindow();
      if (hwnd == 0) hwnd = getForegroundWindow();
      if (hwnd == 0) return;

      final attrPtr = localAlloc(_lptr, 4);
      if (attrPtr == nullptr) return;

      try {
        attrPtr.value = isDark ? 1 : 0;
        dwmSetWindowAttribute(hwnd, _dwmwaUseImmersiveDarkMode, attrPtr, 4);

        attrPtr.value = _dwmColorDefault;
        dwmSetWindowAttribute(hwnd, _dwmwaCaptionColor, attrPtr, 4);

        attrPtr.value = isHud ? _dwmwcpRoundSmall : _dwmwcpRound;
        dwmSetWindowAttribute(
          hwnd,
          _dwmwaWindowCornerPreference,
          attrPtr,
          4,
        );

        attrPtr.value = isDark ? 0x002E2E2E : 0x00E0E0E0;
        dwmSetWindowAttribute(hwnd, _dwmwaBorderColor, attrPtr, 4);

        _appliedDark = isDark;
        _appliedHud = isHud;
      } finally {
        localFree(attrPtr);
      }
    } catch (_) {}
  }
}