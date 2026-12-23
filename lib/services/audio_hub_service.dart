import 'dart:async';
import 'dart:io'
    show HttpClient, HttpHeaders, HttpRequest, HttpServer, InternetAddress, Platform;
import 'package:audioplayers/audioplayers.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:media_kit/media_kit.dart' as mk;

bool get _isDesktopAudio =>
    !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

class LocalAudioTrack {
  final String path;
  final String name;

  const LocalAudioTrack({required this.path, required this.name});

  Map<String, String> toMap() => {'path': path, 'name': name};
}

/// Lightweight local HTTP proxy so Desktop libmpv never hits Windows TLS/SSL
/// handshake failures on HTTPS stations or live radio streams.
class _LocalAudioProxy {
  HttpServer? _server;
  String? _targetUrl;
  int _seq = 0;

  Future<String> registerUrl(String targetUrl) async {
    _targetUrl = targetUrl;
    if (_server == null) {
      _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      _server!.listen(_handleRequest, onError: (Object e) {
        debugPrint('[AUDIO_PROXY ERR] $e');
      });
    }
    _seq++;
    return 'http://127.0.0.1:${_server!.port}/stream?v=$_seq';
  }

  Future<void> _handleRequest(HttpRequest req) async {
    final target = _targetUrl;
    if (target == null || target.isEmpty) {
      req.response.statusCode = 404;
      await req.response.close();
      return;
    }

    final client = HttpClient()
      ..autoUncompress = false
      ..connectionTimeout = const Duration(seconds: 12);

    try {
      final upstreamReq = await client.getUrl(Uri.parse(target));
      upstreamReq.followRedirects = true;
      upstreamReq.maxRedirects = 5;
      upstreamReq.headers.set(
        HttpHeaders.userAgentHeader,
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
      );
      upstreamReq.headers.set(HttpHeaders.acceptHeader, '*/*');

      final range = req.headers.value(HttpHeaders.rangeHeader);
      if (range != null && range.isNotEmpty) {
        upstreamReq.headers.set(HttpHeaders.rangeHeader, range);
      }

      final upstreamRes = await upstreamReq.close();
      req.response.statusCode = upstreamRes.statusCode;

      final contentType = upstreamRes.headers.value(HttpHeaders.contentTypeHeader);
      if (contentType != null) {
        req.response.headers.set(HttpHeaders.contentTypeHeader, contentType);
      }
      final contentRange = upstreamRes.headers.value(HttpHeaders.contentRangeHeader);
      if (contentRange != null) {
        req.response.headers.set(HttpHeaders.contentRangeHeader, contentRange);
      }
      final acceptRanges = upstreamRes.headers.value(HttpHeaders.acceptRangesHeader);
      if (acceptRanges != null) {
        req.response.headers.set(HttpHeaders.acceptRangesHeader, acceptRanges);
      }
      if (upstreamRes.contentLength >= 0) {
        req.response.contentLength = upstreamRes.contentLength;
      }

      await upstreamRes.pipe(req.response);
    } catch (e) {
      debugPrint('[AUDIO_PROXY PIPE] $e');
      try {
        req.response.statusCode = 502;
        await req.response.close();
      } catch (_) {}
    } finally {
      client.close(force: true);
    }
  }

  Future<void> dispose() async {
    await _server?.close(force: true);
    _server = null;
  }
}

class AudioHubState {
  final bool isPlaying;
  final bool isLoading;
  final bool isLoopOne;
  final bool isSeeking;
  final double volume;
  final String selectedStation;
  final List<LocalAudioTrack> localPlaylist;
  final int currentLocalIndex;
  final Duration duration;
  final Duration position;
  final String? lastError;

  const AudioHubState({
    this.isPlaying = false,
    this.isLoading = false,
    this.isLoopOne = false,
    this.isSeeking = false,
    this.volume = 0.6,
    this.selectedStation = 'Lofi Focus Beats',
    this.localPlaylist = const [],
    this.currentLocalIndex = 0,
    this.duration = Duration.zero,
    this.position = Duration.zero,
    this.lastError,
  });

  bool get isLiveRadioStream => selectedStation == '24/7 Live Lofi Radio';

  bool get canSeek =>
      !isLiveRadioStream && duration.inSeconds >= 2 && duration.inSeconds <= 86400;

  String get activeTrackLabel {
    if (selectedStation == 'Local Audio Playlist') {
      if (localPlaylist.isEmpty) return 'Local Audio Playlist (Pick Files)';
      final idx = currentLocalIndex.clamp(0, localPlaylist.length - 1);
      return '${localPlaylist[idx].name} (${idx + 1}/${localPlaylist.length})';
    }
    return selectedStation;
  }

  AudioHubState copyWith({
    bool? isPlaying,
    bool? isLoading,
    bool? isLoopOne,
    bool? isSeeking,
    double? volume,
    String? selectedStation,
    List<LocalAudioTrack>? localPlaylist,
    int? currentLocalIndex,
    Duration? duration,
    Duration? position,
    String? lastError,
    bool clearError = false,
  }) {
    return AudioHubState(
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      isLoopOne: isLoopOne ?? this.isLoopOne,
      isSeeking: isSeeking ?? this.isSeeking,
      volume: volume ?? this.volume,
      selectedStation: selectedStation ?? this.selectedStation,
      localPlaylist: localPlaylist ?? this.localPlaylist,
      currentLocalIndex: currentLocalIndex ?? this.currentLocalIndex,
      duration: duration ?? this.duration,
      position: position ?? this.position,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

final audioHubProvider =
    StateNotifierProvider<AudioHubNotifier, AudioHubState>((ref) {
  return AudioHubNotifier();
});

class AudioHubNotifier extends StateNotifier<AudioHubState> {
  static const Map<String, String> directStations = {
    'Lofi Focus Beats':
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
    'Chillhop Study Groove':
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
    'Synthwave Coding':
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
    'Deep Ambient Flow':
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3',
    'Cyberpunk Matrix':
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-8.mp3',
    'Acoustic Guitar Study':
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-6.mp3',
    'Classical Piano Focus':
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-9.mp3',
    'Deep Space Horizon':
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-10.mp3',
    '24/7 Live Lofi Radio': 'https://streams.ilovemusic.de/iloveradio17.mp3',
    'Local Audio Playlist': 'local',
  };

  final _LocalAudioProxy _proxy = _LocalAudioProxy();
  mk.Player? _desktopPlayer;
  AudioPlayer? _mobileWebPlayer;
  final List<StreamSubscription> _subs = [];

  AudioHubNotifier() : super(const AudioHubState()) {
    _loadSavedLocalQueue();
  }

  void _loadSavedLocalQueue() {
    final settingsBox = Hive.box('settings_box');
    final savedQueue = settingsBox.get('local_audio_queue');
    if (savedQueue is Iterable) {
      final loaded = <LocalAudioTrack>[];
      for (final item in savedQueue) {
        if (item is Map) {
          final path = item['path']?.toString() ?? '';
          final name = item['name']?.toString() ?? 'Track';
          if (path.isNotEmpty) {
            loaded.add(LocalAudioTrack(path: path, name: name));
          }
        }
      }
      if (loaded.isNotEmpty) {
        state = state.copyWith(localPlaylist: loaded);
      }
    }
  }

  mk.Player _ensureDesktopPlayer() {
    if (_desktopPlayer != null) return _desktopPlayer!;
    final p = mk.Player();

    _subs.add(p.stream.error.listen((err) {
      debugPrint('[DESKTOP_AUDIO ERR] $err');
      if (mounted && err.trim().isNotEmpty) {
        state = state.copyWith(lastError: err, isLoading: false);
      }
    }));

    _subs.add(p.stream.duration.listen((d) {
      if (mounted && d.inSeconds >= 1) {
        state = state.copyWith(duration: d);
      }
    }));

    _subs.add(p.stream.position.listen((pos) {
      if (mounted &&
          !state.isSeeking &&
          pos.inSeconds != state.position.inSeconds) {
        state = state.copyWith(position: pos);
      }
    }));

    _subs.add(p.stream.completed.listen((done) {
      if (!mounted || !done || state.isLiveRadioStream) return;
      if (state.isLoopOne) {
        playCurrentSelection();
      } else {
        skipTrack(1);
      }
    }));

    _desktopPlayer = p;
    return p;
  }

  AudioPlayer _ensureMobileWebPlayer() {
    if (_mobileWebPlayer != null) return _mobileWebPlayer!;
    final p = AudioPlayer();

    _subs.add(p.onDurationChanged.listen((d) {
      if (mounted && d.inSeconds >= 1) {
        state = state.copyWith(duration: d);
      }
    }));

    _subs.add(p.onPositionChanged.listen((pos) {
      if (mounted &&
          !state.isSeeking &&
          pos.inSeconds != state.position.inSeconds) {
        state = state.copyWith(position: pos);
      }
    }));

    _subs.add(p.onPlayerComplete.listen((_) {
      if (!mounted) return;
      if (state.isLoopOne) {
        playCurrentSelection();
      } else {
        skipTrack(1);
      }
    }));

    _mobileWebPlayer = p;
    return p;
  }

  Future<bool> pickLocalAudioFiles() async {
    if (kIsWeb) return false;
    const audioGroup = XTypeGroup(
      label: 'Audio Files',
      extensions: ['mp3', 'wav', 'm4a', 'flac', 'ogg', 'aac'],
    );
    final files = await openFiles(acceptedTypeGroups: [audioGroup]);
    if (files.isEmpty) return false;

    final newTracks = files
        .map((f) => LocalAudioTrack(path: f.path, name: f.name))
        .toList();
    await Hive.box('settings_box').put(
      'local_audio_queue',
      newTracks.map((t) => t.toMap()).toList(),
    );
    state = state.copyWith(
      localPlaylist: newTracks,
      currentLocalIndex: 0,
      selectedStation: 'Local Audio Playlist',
      clearError: true,
    );
    await playCurrentSelection();
    return true;
  }

  Future<void> playCurrentSelection() async {
    state = state.copyWith(
      isLoading: true,
      position: Duration.zero,
      duration: Duration.zero,
      clearError: true,
    );

    try {
      String targetUri = '';
      bool isLocal = false;

      if (state.selectedStation == 'Local Audio Playlist') {
        if (state.localPlaylist.isEmpty) {
          state = state.copyWith(isLoading: false);
          await pickLocalAudioFiles();
          return;
        }
        final idx =
            state.currentLocalIndex.clamp(0, state.localPlaylist.length - 1);
        targetUri = state.localPlaylist[idx].path;
        isLocal = true;
      } else {
        targetUri = directStations[state.selectedStation] ?? '';
      }

      if (targetUri.isEmpty) {
        state = state.copyWith(isLoading: false, isPlaying: false);
        return;
      }

      if (_isDesktopAudio) {
        final player = _ensureDesktopPlayer();
        await player.setVolume(state.volume * 100.0);
        final resolvedUri =
            isLocal ? targetUri : await _proxy.registerUrl(targetUri);
        await player.open(mk.Media(resolvedUri), play: true);
      } else {
        final player = _ensureMobileWebPlayer();
        await player.setVolume(state.volume);
        if (isLocal) {
          await player.play(DeviceFileSource(targetUri));
        } else {
          await player.play(UrlSource(targetUri));
        }
      }

      if (mounted) {
        state = state.copyWith(isPlaying: true, isLoading: false);
      }
    } catch (e) {
      if (mounted) {
        state = state.copyWith(
          isPlaying: false,
          isLoading: false,
          lastError: e.toString(),
        );
      }
    }
  }

  Future<void> togglePlayPause() async {
    if (state.isLoading) return;
    try {
      if (state.isPlaying) {
        if (_isDesktopAudio) {
          await _desktopPlayer?.pause();
        } else {
          await _mobileWebPlayer?.pause();
        }
        state = state.copyWith(isPlaying: false);
      } else {
        if (state.position.inSeconds >= 1 && !state.isLiveRadioStream) {
          if (_isDesktopAudio) {
            await _desktopPlayer?.play();
          } else {
            await _mobileWebPlayer?.resume();
          }
          state = state.copyWith(isPlaying: true);
        } else {
          await playCurrentSelection();
        }
      }
    } catch (_) {
      await playCurrentSelection();
    }
  }

  Future<void> stop() async {
    try {
      if (_isDesktopAudio) {
        await _desktopPlayer?.stop();
      } else {
        await _mobileWebPlayer?.stop();
      }
    } catch (_) {}
    if (mounted) {
      state = state.copyWith(
        isPlaying: false,
        isLoading: false,
        position: Duration.zero,
      );
    }
  }

  Future<void> skipTrack(int direction) async {
    HapticFeedback.selectionClick();
    if (state.selectedStation == 'Local Audio Playlist' &&
        state.localPlaylist.isNotEmpty) {
      int next =
          (state.currentLocalIndex + direction) % state.localPlaylist.length;
      if (next < 0) next = state.localPlaylist.length - 1;
      state = state.copyWith(currentLocalIndex: next);
      await playCurrentSelection();
    } else {
      final stationNames = directStations.keys
          .where((k) => k != 'Local Audio Playlist')
          .toList();
      final currentIdx = stationNames.indexOf(state.selectedStation);
      int nextIdx = (currentIdx + direction) % stationNames.length;
      if (nextIdx < 0) nextIdx = stationNames.length - 1;
      state = state.copyWith(selectedStation: stationNames[nextIdx]);
      await playCurrentSelection();
    }
  }

  Future<void> changeStation(String station) async {
    state = state.copyWith(selectedStation: station);
    if (station == 'Local Audio Playlist' && state.localPlaylist.isEmpty) {
      await pickLocalAudioFiles();
      return;
    }
    await playCurrentSelection();
  }

  Future<void> seekTo(Duration target) async {
    if (!state.canSeek) return;
    final clamped = Duration(
      seconds: target.inSeconds.clamp(0, state.duration.inSeconds - 1),
    );
    state = state.copyWith(position: clamped, isSeeking: false);
    if (_isDesktopAudio) {
      await _desktopPlayer?.seek(clamped);
    } else {
      await _mobileWebPlayer?.seek(clamped);
    }
  }

  Future<void> seekRelative(int secondsDelta) async {
    if (!state.canSeek) return;
    await seekTo(Duration(seconds: state.position.inSeconds + secondsDelta));
  }

  void setSeekingPreview(Duration previewPos) {
    state = state.copyWith(isSeeking: true, position: previewPos);
  }

  void setVolume(double val) {
    final v = val.clamp(0.0, 1.0);
    state = state.copyWith(volume: v);
    if (_isDesktopAudio) {
      _desktopPlayer?.setVolume(v * 100.0);
    } else {
      _mobileWebPlayer?.setVolume(v);
    }
  }

  void toggleLoopMode() {
    state = state.copyWith(isLoopOne: !state.isLoopOne);
  }

  static String formatDuration(Duration d) {
    if (d.inSeconds <= 0 || d.inHours >= 24) return '00:00';
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _desktopPlayer?.dispose();
    _mobileWebPlayer?.dispose();
    _proxy.dispose();
    super.dispose();
  }
}