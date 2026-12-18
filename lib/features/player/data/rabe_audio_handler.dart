/// Player — Audio service.
///
/// Wraps [just_audio] + [audio_service] + [audio_session] into a
/// clean interface the presentation layer can depend on.
///
/// Handles:
/// - Background playback (live radio + archive)
/// - Lock screen / notification controls
/// - Audio focus (ducking, interruptions)
/// - Stream quality switching
/// - Archive seeking & position tracking
library;

import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import '../../archive/domain/archive_track.dart';
import '../../settings/domain/stream_quality.dart';
import '../domain/player_state.dart' as app;

/// The RaBe live stream URLs at different bitrates.
const Map<StreamQuality, String> _streamUrls = {
  StreamQuality.low: 'https://stream.rabe.ch/livestream/rabe-low.mp3',
  StreamQuality.medium: 'https://stream.rabe.ch/livestream/rabe-mid.mp3',
  StreamQuality.high: 'https://stream.rabe.ch/livestream/rabe-hd.mp3',
};

/// Audio handler for background playback via [audio_service].
///
/// Supports two modes:
/// - **Live**: streams from rabe.ch (no seeking)
/// - **Archive**: plays archived broadcasts from archiv.rabe.ch
///   (supports seeking, position tracking)
class RabeAudioHandler extends BaseAudioHandler with SeekHandler {
  RabeAudioHandler() {
    _init();
  }

  // Interruptions are handled in [_init] (live streams must reconnect
  // fresh on resume), so just_audio's built-in handling is disabled to
  // avoid two handlers racing.
  final AudioPlayer _player = AudioPlayer(handleInterruptions: false);

  /// Emits whenever the domain state changes (player state or error).
  final _states = StreamController<app.PlayerState>.broadcast();

  /// True after a playback failure, until the next play attempt.
  bool _failed = false;

  /// True while paused by an audio interruption (e.g. phone call).
  bool _resumeAfterInterruption = false;

  /// Remote transport controls while a cast session is active.
  Future<void> Function()? _castPlay;
  Future<void> Function()? _castPause;
  StreamQuality _quality = StreamQuality.medium;

  /// Current playback mode.
  app.PlayerMode _mode = app.PlayerMode.live;

  /// When non-null, overrides the playing state reported to the OS
  /// notification / lock screen. Used during UPnP casting so the
  /// foreground service stays alive even though the local player
  /// is paused.
  bool? _castPlayingOverride;

  /// Archive metadata for display in the player.
  String? _archiveAudioUrl;
  String? _archiveTitle;
  String? _archiveShowName;
  int? _archiveBroadcastId;
  List<ArchiveTrack> _archiveTracks = const [];
  DateTime? _archiveBroadcastStartedAt;

  // ── Initialization ─────────────────────────

  Future<void> _init() async {
    // Configure audio session for music streaming.
    final session = await AudioSession.instance;
    await session.configure(
      const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playback,
        avAudioSessionMode: AVAudioSessionMode.defaultMode,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.music,
          usage: AndroidAudioUsage.media,
        ),
        androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
        androidWillPauseWhenDucked: true,
      ),
    );

    // Handle audio interruptions.
    session.interruptionEventStream.listen((event) {
      if (event.begin) {
        if (_player.playing) {
          _resumeAfterInterruption = true;
          _player.pause();
        }
      } else {
        // Only resume what the interruption itself paused.
        if (_resumeAfterInterruption &&
            event.type == AudioInterruptionType.pause) {
          _playLocal();
        }
        _resumeAfterInterruption = false;
      }
    });

    // Handle becoming noisy (e.g. headphones unplugged).
    session.becomingNoisyEventStream.listen((_) => _player.pause());

    // Domain state: player state changes + playback errors.
    _player.playerStateStream.listen((_) => _states.add(currentState));
    _player.errorStream.listen((_) => _fail());

    // Broadcast playback state changes.
    // Using listen + add instead of pipe so that manual
    // playbackState.add() calls (e.g. from super.stop())
    // don't conflict with an exclusive addStream lock.
    _player.playbackEventStream
        .map(_transformPlaybackEvent)
        .listen(
          (state) => playbackState.add(state),
          onError: playbackState.addError,
        );

    // Set initial media item for lock screen.
    mediaItem.add(
      const MediaItem(id: 'rabe-live', title: 'RaBe Radio', artist: 'Live'),
    );
  }

  // ── Public API ─────────────────────────────

  /// Current playback mode (live or archive).
  app.PlayerMode get mode => _mode;

  /// The URL of the currently playing archive audio, if any.
  String? get archiveAudioUrl => _archiveAudioUrl;

  /// Current player state mapped to the domain model.
  app.PlayerState get currentState {
    final status = _mapStatus();
    return app.PlayerState(
      status: status,
      mode: _mode,
      position: _player.position,
      duration: _player.duration ?? Duration.zero,
      archiveTitle: _archiveTitle,
      archiveShowName: _archiveShowName,
      archiveBroadcastId: _archiveBroadcastId,
      archiveTracks: _archiveTracks,
      archiveBroadcastStartedAt: _archiveBroadcastStartedAt,
    );
  }

  /// Stream of domain [PlayerState] changes.
  ///
  /// Combines player state, position, and duration updates
  /// for comprehensive UI updates.
  Stream<app.PlayerState> get playerStateStream async* {
    yield currentState;
    yield* _states.stream;
  }

  /// Stream of position updates for seek bar UI.
  ///
  /// Emits periodically during archive playback.
  Stream<Duration> get positionStream => _player.positionStream;

  /// Stream of duration updates.
  Stream<Duration?> get durationStream => _player.durationStream;

  /// Switch stream quality. Re-starts playback if currently playing.
  Future<void> setQuality(StreamQuality quality) async {
    if (_quality == quality) return;
    _quality = quality;
    if (_mode == app.PlayerMode.live) {
      final wasPlaying = _player.playing;
      if (wasPlaying) {
        await _player.stop();
        await _playLocal();
      }
    }
  }

  /// Update the lock screen / notification metadata.
  @override
  Future<void> updateMediaItem(MediaItem item) async {
    mediaItem.add(item);
  }

  /// Convenience to update metadata with individual fields.
  ///
  /// Also re-emits the current [playbackState] so the Android
  /// notification is rebuilt with the new metadata. Without this,
  /// `mediaItem.add()` alone only updates the [MediaSession]
  /// metadata but does not refresh the notification UI.
  void updateNowPlayingMetadata({required String title, String? artist}) {
    mediaItem.add(
      MediaItem(
        id: _mode == app.PlayerMode.live ? 'rabe-live' : 'rabe-archive',
        title: title,
        artist: artist ?? 'RaBe Radio',
        duration: _mode == app.PlayerMode.archive ? _player.duration : null,
      ),
    );
    // Force the Android notification to refresh by re-emitting the
    // current playback state. audio_service only rebuilds the
    // notification on playbackState changes — mediaItem changes
    // alone update MediaSession metadata but don't trigger a
    // notification rebuild.
    playbackState.add(_transformPlaybackEvent(_player.playbackEvent));
  }

  // ── Cast notification override ─────────────

  /// Whether a cast session is driving the notification.
  bool get isCastActive => _castPlayingOverride != null;

  /// Override the OS notification playback state for casting.
  ///
  /// While active the notification reports [isPlaying] instead of
  /// the local player's real state, keeping the foreground service
  /// alive and showing the correct play/pause icon. Notification /
  /// lock screen play and pause are forwarded to [onPlay] / [onPause]
  /// so they control the cast device, not the local player.
  void setCastNotificationState({
    required bool isPlaying,
    required Future<void> Function() onPlay,
    required Future<void> Function() onPause,
  }) {
    _castPlayingOverride = isPlaying;
    _castPlay = onPlay;
    _castPause = onPause;
    // Re-emit so the notification updates immediately.
    playbackState.add(_transformPlaybackEvent(_player.playbackEvent));
  }

  /// Remove the cast override and restore normal behaviour.
  void clearCastNotificationState() {
    _castPlayingOverride = null;
    _castPlay = null;
    _castPause = null;
    playbackState.add(_transformPlaybackEvent(_player.playbackEvent));
  }

  // ── Archive playback ──────────────────────

  /// Start playing an archived broadcast.
  ///
  /// Stops any current playback (live or archive) and begins
  /// streaming the given [audioUrl]. Sets the player to archive
  /// mode with seeking support.
  Future<void> playArchive({
    required String audioUrl,
    required String title,
    required String showName,
    int? broadcastId,
    List<ArchiveTrack> tracks = const [],
    DateTime? broadcastStartedAt,
  }) async {
    _mode = app.PlayerMode.archive;
    _archiveAudioUrl = audioUrl;
    _archiveTitle = title;
    _archiveShowName = showName;
    _archiveBroadcastId = broadcastId;
    _archiveTracks = tracks;
    _archiveBroadcastStartedAt = broadcastStartedAt;
    _failed = false;

    try {
      await _player.stop();
      await _player.setAudioSource(AudioSource.uri(Uri.parse(audioUrl)));

      // Update lock screen / notification with archive info.
      mediaItem.add(
        MediaItem(
          id: 'rabe-archive',
          title: title,
          artist: showName,
          duration: _player.duration,
        ),
      );

      await _player.play();
    } on PlayerInterruptedException {
      // Superseded by a newer load — not an error.
    } catch (_) {
      _fail();
    }
  }

  /// Switch back to live radio mode.
  ///
  /// Stops archive playback and prepares for live streaming.
  /// Does not automatically start playing — the user must press
  /// play to begin the live stream.
  Future<void> switchToLive() async {
    _mode = app.PlayerMode.live;
    _archiveAudioUrl = null;
    _archiveTitle = null;
    _archiveShowName = null;
    _archiveBroadcastId = null;
    _archiveTracks = const [];
    _archiveBroadcastStartedAt = null;
    _failed = false;
    await _player.stop();

    mediaItem.add(
      const MediaItem(id: 'rabe-live', title: 'RaBe Radio', artist: 'Live'),
    );
  }

  // ── BaseAudioHandler overrides ─────────────

  @override
  Future<void> play() async {
    if (isCastActive) return _castPlay?.call();
    await _playLocal();
  }

  Future<void> _playLocal() async {
    _failed = false;
    try {
      if (_mode == app.PlayerMode.live) {
        // Live mode: always set URL fresh for live streams.
        final url = _streamUrls[_quality]!;
        await _player.setAudioSource(AudioSource.uri(Uri.parse(url)));
      }
      await _player.play();
    } on PlayerInterruptedException {
      // Superseded by a newer load — not an error.
    } catch (_) {
      _fail();
    }
  }

  @override
  Future<void> pause() async {
    if (isCastActive) return _castPause?.call();
    await _player.pause();
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  /// Called when the user swipes the app away from Android recents.
  ///
  /// Stops the stream and tears down the foreground service so
  /// playback does not continue after the app is killed.
  @override
  Future<void> onTaskRemoved() async {
    await stop();
  }

  @override
  Future<void> seek(Duration position) async {
    await _player.seek(position);
  }

  // ── Private helpers ────────────────────────

  /// Marks the current playback attempt as failed and notifies the UI.
  void _fail() {
    _failed = true;
    _states.add(currentState);
  }

  app.PlayerStatus _mapStatus() {
    if (_failed) return app.PlayerStatus.error;
    // An archive broadcast that reached its end is no longer playing,
    // even though just_audio keeps `playing` true.
    if (_player.processingState == ProcessingState.completed) {
      return app.PlayerStatus.paused;
    }
    if (_player.playing) return app.PlayerStatus.playing;
    if (_player.processingState == ProcessingState.loading ||
        _player.processingState == ProcessingState.buffering) {
      return app.PlayerStatus.loading;
    }
    return app.PlayerStatus.paused;
  }

  PlaybackState _transformPlaybackEvent(PlaybackEvent event) {
    final isArchive = _mode == app.PlayerMode.archive;
    final isPlaying = _castPlayingOverride ?? _player.playing;
    return PlaybackState(
      controls: [if (isPlaying) MediaControl.pause else MediaControl.play],
      systemActions: {
        MediaAction.play,
        MediaAction.pause,
        if (isArchive) MediaAction.seek,
        if (isArchive) MediaAction.seekForward,
        if (isArchive) MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0],
      processingState: _castPlayingOverride != null
          ? AudioProcessingState.ready
          : switch (_player.processingState) {
              ProcessingState.idle => AudioProcessingState.idle,
              ProcessingState.loading => AudioProcessingState.loading,
              ProcessingState.buffering => AudioProcessingState.buffering,
              ProcessingState.ready => AudioProcessingState.ready,
              ProcessingState.completed => AudioProcessingState.completed,
            },
      playing: isPlaying,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
    );
  }

  /// Dispose underlying player.
  Future<void> disposePlayer() async {
    await _player.dispose();
  }
}
