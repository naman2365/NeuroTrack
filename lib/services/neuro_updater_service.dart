import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

class NeuroReleaseInfo {
  final String latestVersion;
  final String currentVersion;
  final bool hasUpdate;
  final String notes;
  final String? downloadUrl;

  const NeuroReleaseInfo({
    required this.latestVersion,
    required this.currentVersion,
    required this.hasUpdate,
    required this.notes,
    this.downloadUrl,
  });
}

class NeuroUpdaterService {
  static const _channel = MethodChannel('neurotrack/updater');
  static const _endpoint =
      'https://neurosuite-auth-sync.mohantypratyush37.workers.dev/api/updates/neurotrack';

  Future<NeuroReleaseInfo> checkForUpdate() async {
    final pkg = await PackageInfo.fromPlatform();
    final current = pkg.version;

    final platformKey = Platform.isMacOS
        ? 'macos'
        : Platform.isLinux
            ? 'linux'
            : Platform.isWindows
                ? 'windows'
                : 'android';

    final res = await http
        .get(Uri.parse('$_endpoint?platform=$platformKey'));
    if (res.statusCode != 200) {
      return NeuroReleaseInfo(
        latestVersion: current,
        currentVersion: current,
        hasUpdate: false,
        notes: 'Unable to reach update server.',
      );
    }

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final latest = (data['version'] as String? ?? current).trim();
    final assets = (data['assets'] as List? ?? const [])
      .cast<Map<String, dynamic>>();

    String? assetUrl;
    if (Platform.isAndroid) {
      final abi =
          await _channel.invokeMethod<String>('getPrimaryAbi') ?? 'arm64-v8a';
      assetUrl = _pickAsset(assets, [abi, 'arm64-v8a', '.apk']);
    } else if (Platform.isWindows) {
      // Prefer Inno Setup .exe installer over raw .zip archives
      assetUrl = _pickAsset(assets, ['setup', '.exe', 'windows', '.msix']);
    } else if (Platform.isMacOS) {
      assetUrl = _pickAsset(assets, ['macos', '.dmg']);
    } else if (Platform.isLinux) {
      assetUrl = _pickAsset(assets, ['.appimage', 'linux', '.deb', '.tar.gz']);
    }

    return NeuroReleaseInfo(
      latestVersion: latest,
      currentVersion: current,
      hasUpdate: _isNewer(latest, current) && assetUrl != null,
      notes: (data['notes'] as String?) ?? '',
      downloadUrl: assetUrl,
    );
  }

  /// Downloads the platform-matched package with progress (0.0 -> 1.0)
  /// and hands off to the native Android or Windows installer.
  /// Returns: 'launched' | 'permission_required' | 'launched_windows' | 'opened_folder'
  Future<String> downloadAndInstall(
    String downloadUrl, {
    required void Function(double progress) onProgress,
  }) async {
    final client = http.Client();
    try {
      final uri = Uri.parse(downloadUrl);
      final req = http.Request('GET', uri);
      final streamed = await client.send(req);
      if (streamed.statusCode != 200) {
        throw Exception('Download failed (HTTP ${streamed.statusCode})');
      }

      final total = streamed.contentLength ?? 0;
      final dir = await getTemporaryDirectory();
      final fallbackName = Platform.isWindows
          ? 'NeuroTrack-Update.exe'
          : Platform.isMacOS
              ? 'NeuroTrack-Update.dmg'
              : 'neurotrack_update.apk';
      final rawName =
          uri.pathSegments.isNotEmpty ? uri.pathSegments.last : fallbackName;
      final safeName =
          rawName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final updateFile = File('${dir.path}${Platform.pathSeparator}$safeName');

      final sink = updateFile.openWrite();
      int received = 0;
      await for (final chunk in streamed.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) onProgress((received / total).clamp(0.0, 1.0));
      }
      await sink.flush();
      await sink.close();

      if (Platform.isAndroid) {
        final status = await _channel.invokeMethod<String>('installApk', {
          'path': updateFile.path,
        });
        return status ?? 'launched';
      }

      if (Platform.isWindows) {
        if (updateFile.path.toLowerCase().endsWith('.exe')) {
          await Process.start(
            updateFile.path,
            ['/SILENT', '/CLOSEAPPLICATIONS', '/NORESTART'],
            mode: ProcessStartMode.detached,
          );
          // Give the UI a moment to paint "Installing..." then exit to free DLL locks.
          Future<void>.delayed(const Duration(milliseconds: 450), () {
            exit(0);
          });
          return 'launched_windows';
        }
        await Process.start(
          'explorer.exe',
          ['/select,', updateFile.path],
          mode: ProcessStartMode.detached,
        );
        return 'opened_folder';
      }

      if (Platform.isMacOS) {
        await Process.start(
          'open',
          [updateFile.path],
          mode: ProcessStartMode.detached,
        );
        return 'launched_macos';
      }

      return 'downloaded';
    } finally {
      client.close();
    }
  }

  String? _pickAsset(List<Map<String, dynamic>> assets, List<String> hints) {
    for (final hint in hints) {
      for (final a in assets) {
        final name = (a['name'] as String? ?? '').toLowerCase();
        if (name.contains(hint.toLowerCase())) return a['url'] as String?;
      }
    }
    return null;
  }

  bool _isNewer(String latest, String current) {
    final l = latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final c = current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    while (l.length < 3) {
      l.add(0);
    }
    while (c.length < 3) {
      c.add(0);
    }
    for (int i = 0; i < 3; i++) {
      if (l[i] != c[i]) return l[i] > c[i];
    }
    return false;
  }
}