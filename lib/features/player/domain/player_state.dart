/// Player — Domain model.
///
/// Represents the state of the audio player, supporting both
/// live radio streaming and archive playback with seeking.
library;

import '../../archive/domain/archive_track.dart';

/// Possible states of the radio player.
enum PlayerStatus {
  /// Audio is currently playing.
  playing,

  /// Audio is paused.
  paused,

  /// Player is buffering / loading.
  loading,

  /// An error occurred (e.g. network failure).
  error,
}

/// Identifies whether the player is in live or archive mode.
enum PlayerMode {
  /// Playing the live RaBe radio stream.
  live,

  /// Playing an archived broadcast from the RAAR archive.
  archive,
}

/// Immutable state of the radio player.
///
/// Supports both live streaming and archive playback. In archive
/// mode, [position] and [duration] are available for seeking.
class PlayerState {
  const PlayerState({
    this.status = PlayerStatus.paused,
    this.errorMessage,
    this.mode = PlayerMode.live,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.archiveTitle,
    this.archiveShowName,
    this.archiveBroadcastId,
    this.archiveTracks = const [],
    this.archiveBroadcastStartedAt,
  });

  final PlayerStatus status;
  final String? errorMessage;

  /// Current playback mode (live or archive).
  final PlayerMode mode;

  /// Current playback position (meaningful in archive mode).
  final Duration position;

  /// Total duration of the audio (meaningful in archive mode).
  final Duration duration;

  /// Title of the currently playing archive broadcast.
  final String? archiveTitle;

  /// Show name of the currently playing archive broadcast.
  final String? archiveShowName;

  /// ID of the currently playing archive broadcast.
  final int? archiveBroadcastId;

  /// Tracks for the currently playing archive broadcast.
  final List<ArchiveTrack> archiveTracks;

  /// When the currently playing archive broadcast started airing.
  final DateTime? archiveBroadcastStartedAt;

  bool get isPlaying => status == PlayerStatus.playing;
  bool get isLoading => status == PlayerStatus.loading;
  bool get hasError => status == PlayerStatus.error;
  bool get isLive => mode == PlayerMode.live;
  bool get isArchive => mode == PlayerMode.archive;

  /// Whether seeking is supported (only in archive mode).
  bool get canSeek => isArchive && duration > Duration.zero;

  /// Returns the track currently playing based on [position],
  /// or null if no track matches the current position.
  ArchiveTrack? get currentTrack {
    if (!isArchive ||
        archiveTracks.isEmpty ||
        archiveBroadcastStartedAt == null) {
      return null;
    }
    for (final track in archiveTracks) {
      final offset = track.offsetFrom(archiveBroadcastStartedAt!);
      final endOffset = offset + track.duration;
      if (position >= offset && position < endOffset) {
        return track;
      }
    }
    return null;
  }

  PlayerState copyWith({
    PlayerStatus? status,
    String? errorMessage,
    PlayerMode? mode,
    Duration? position,
    Duration? duration,
    String? archiveTitle,
    String? archiveShowName,
    int? archiveBroadcastId,
    List<ArchiveTrack>? archiveTracks,
    DateTime? archiveBroadcastStartedAt,
  }) => PlayerState(
    status: status ?? this.status,
    errorMessage: errorMessage ?? this.errorMessage,
    mode: mode ?? this.mode,
    position: position ?? this.position,
    duration: duration ?? this.duration,
    archiveTitle: archiveTitle ?? this.archiveTitle,
    archiveShowName: archiveShowName ?? this.archiveShowName,
    archiveBroadcastId: archiveBroadcastId ?? this.archiveBroadcastId,
    archiveTracks: archiveTracks ?? this.archiveTracks,
    archiveBroadcastStartedAt:
        archiveBroadcastStartedAt ?? this.archiveBroadcastStartedAt,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlayerState &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          errorMessage == other.errorMessage &&
          mode == other.mode &&
          position == other.position &&
          duration == other.duration &&
          archiveTitle == other.archiveTitle &&
          archiveShowName == other.archiveShowName &&
          archiveBroadcastId == other.archiveBroadcastId &&
          archiveTracks == other.archiveTracks &&
          archiveBroadcastStartedAt == other.archiveBroadcastStartedAt;

  @override
  int get hashCode => Object.hash(
    status,
    errorMessage,
    mode,
    position,
    duration,
    archiveTitle,
    archiveShowName,
    archiveBroadcastId,
    archiveTracks,
    archiveBroadcastStartedAt,
  );
}
