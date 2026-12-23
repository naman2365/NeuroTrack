import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;

class NeuroCloudAuthService extends ChangeNotifier {
  static const String kCloudBaseUrl =
      'https://neurosuite-auth-sync.mohantypratyush37.workers.dev';
  static const String kCallbackScheme = 'neurotrack';
  static const String kRedirectUri = '$kCallbackScheme://auth';

  Box? _box;
  String? _token;
  String _userName = 'NeuroTrack User';
  String _email = '';
  String _picture = '';
  String _provider = '';
  String _syncStatus = 'Not signed in';
  bool _syncing = false;

  bool get isSignedIn => _token != null && _token!.isNotEmpty;
  bool get isSyncing => _syncing;
  String get userName => isSignedIn ? _userName : 'NeuroTrack User';
  String get email => _email;
  String get pictureUrl => _picture;
  String get provider => _provider;
  bool get isGoogleSignedIn => isSignedIn && _provider.toLowerCase() == 'google';
  String get initials =>
      userName.trim().isNotEmpty ? userName.trim()[0].toUpperCase() : 'N';

  String get accountSubtitle => isSignedIn
      ? (_syncing
            ? 'Syncing with Cloudflare D1...'
            : '$_email \u2022 $_syncStatus')
      : 'Sign in with Google to enable Cloud Sync';

  Future<void> init() async {
    _box = await Hive.openBox('neuro_auth');
    _token = _box!.get('token') as String?;
    _userName = (_box!.get('name') as String?) ?? 'NeuroTrack User';
    _email = (_box!.get('email') as String?) ?? '';
    _picture = (_box!.get('picture') as String?) ?? '';
    _provider = (_box!.get('provider') as String?) ?? '';
    if (isSignedIn && _provider.isEmpty) {
      _provider = 'google';
    }

    if (isSignedIn) {
      _syncStatus = 'Synced (Cloudflare D1)';
      notifyListeners();
      // Validate stored session in the background without blocking startup.
      await verifySession();
    } else {
      notifyListeners();
    }
  }

  /// Signs in via Google ('google') or GitHub ('github') through your Worker.
  Future<void> signInWithOAuth({String provider = 'google'}) async {
    final clientState = _randomState(24);
    final authUrl = Uri.parse(
      '$kCloudBaseUrl/api/auth/oauth/$provider/start',
    ).replace(
      queryParameters: {
        'redirect_uri': kRedirectUri,
        'state': clientState,
      },
    );

    final callbackUrl = await FlutterWebAuth2.authenticate(
      url: authUrl.toString(),
      callbackUrlScheme: kCallbackScheme,
    );

    final uri = Uri.parse(callbackUrl);
    final returnedState = uri.queryParameters['state'];
    if (returnedState != null &&
        returnedState.isNotEmpty &&
        returnedState != clientState) {
      throw Exception('OAuth state mismatch. Please try signing in again.');
    }

    final token = uri.queryParameters['token'];
    if (token == null || token.isEmpty) {
      throw Exception('Sign-in did not return a session token.');
    }

    _token = token;
    _userName = uri.queryParameters['name']?.trim().isNotEmpty == true
        ? uri.queryParameters['name']!.trim()
        : 'NeuroSuite User';
    _email = uri.queryParameters['email']?.trim() ?? '';
    _picture = uri.queryParameters['picture']?.trim() ?? '';
    _provider = provider.toLowerCase();
    _syncStatus = 'Synced (Cloudflare D1)';

    await _persist();
    notifyListeners();
  }

  /// Checks GET /api/auth/me to confirm the saved token is still valid in D1.
  Future<bool> verifySession() async {
    if (!isSignedIn) return false;
    try {
      final res = await http.get(
        Uri.parse('$kCloudBaseUrl/api/auth/me'),
        headers: {'Authorization': 'Bearer $_token'},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final user = data['user'] as Map<String, dynamic>?;
        if (user != null) {
          _userName = (user['displayName'] as String?) ?? _userName;
          _email = (user['email'] as String?) ?? _email;
          await _persist();
          notifyListeners();
        }
        return true;
      }
      if (res.statusCode == 401) {
        await _clearLocalSession();
        return false;
      }
    } catch (_) {
      // Offline — keep cached local session active.
    }
    return isSignedIn;
  }

  /// Merges NeuroTrack study logs with Cloudflare D1 via POST /api/sync.
  /// Returns the merged server payload on success, or null if offline/failed.
  Future<Map<String, dynamic>?> syncNow({
    List<Map<String, dynamic>> logs = const [],
    String avatarColor = '#7C4DFF',
  }) async {
    if (!isSignedIn) return null;
    final canonicalLogs = logs.map((log) {
      int readInt(Object? value, int fallback) {
        if (value is num) return value.toInt();
        return int.tryParse(value?.toString() ?? '') ?? fallback;
      }

      return <String, dynamic>{
        'id': log['id']?.toString() ?? '',
        'subject': log['subject']?.toString() ?? 'Physics',
        'durationMinutes': readInt(log['durationMinutes'], 75),
        'fatigueScore': readInt(log['fatigueScore'], 3),
        'memorySpills': readInt(log['memorySpills'], 0),
        'breadcrumb': log['breadcrumb']?.toString() ?? '',
        'timestamp': log['timestamp']?.toString() ??
            DateTime.now().toIso8601String(),
      };
    }).toList();
    _syncing = true;
    notifyListeners();

    try {
      final res = await http.post(
        Uri.parse('$kCloudBaseUrl/api/sync'),
        headers: {
          'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'profileKey': 'default',
          'profileName': _userName,
          'avatarColor': avatarColor,
          'logs': canonicalLogs,
        }),
      );

      if (res.statusCode == 200) {
        _syncStatus = 'Synced just now';
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      if (res.statusCode == 401) {
        await _clearLocalSession();
        return null;
      }
      _syncStatus = 'Sync error (${res.statusCode})';
      return null;
    } catch (_) {
      _syncStatus = 'Offline \u2022 Local Hive';
      return null;
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  /// Revokes the session in Cloudflare D1 via POST /api/auth/logout and clears Hive.
  Future<void> signOut() async {
    final token = _token;
    await _clearLocalSession();
    if (token != null && token.isNotEmpty) {
      try {
        await http.post(
          Uri.parse('$kCloudBaseUrl/api/auth/logout'),
          headers: {'Authorization': 'Bearer $token'},
        );
      } catch (_) {}
    }
  }

  Future<void> _persist() async {
    await _box?.put('token', _token);
    await _box?.put('name', _userName);
    await _box?.put('email', _email);
    await _box?.put('picture', _picture);
    await _box?.put('provider', _provider);
  }

  Future<void> _clearLocalSession() async {
    _token = null;
    _userName = 'NeuroTrack User';
    _email = '';
    _picture = '';
    _provider = '';
    _syncStatus = 'Not signed in';
    await _box?.clear();
    notifyListeners();
  }

  String _randomState(int length) {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rng = Random.secure();
    return List.generate(length, (_) => chars[rng.nextInt(chars.length)])
        .join();
  }
}