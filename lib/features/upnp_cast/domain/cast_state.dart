/// UPnP Cast — Cast session state.
///
/// Tracks the current state of UPnP device discovery and
/// active casting session.
library;

import '../../archive/domain/archive_track.dart';
import 'upnp_device.dart';

/// The playback mode of the active cast session.
enum CastPlaybackMode {
  /// Streaming the live RaBe radio.
  live,

  /// Streaming archived content.
  archive,
}

/// The current state of UPnP device discovery.
enum DiscoveryStatus {
  /// Not currently scanning for devices.
  idle,

  /// Actively scanning the network for UPnP renderers.
  scanning,

  /// An error occurred during discovery.
  error,
}

/// The state of the active cast connection.
enum CastConnectionStatus {
  /// No device is connected.
  disconnected,

  /// Connecting to a device (setting transport URI, etc.).
  connecting,

  /// Successfully casting to a device.
  connected,

  /// The connection to the device failed or was lost.
  error,
}

/// Immutable state of the UPnP cast feature.
class CastState {
  const CastState({
    this.discoveryStatus = DiscoveryStatus.idle,
    this.discoveredDevices = const [],
    this.connectionStatus = CastConnectionStatus.disconnected,
    this.activeDevice,
    this.errorMessage,
    this.isPlaying = false,
    this.volume,
    this.memberVolumes = const {},
    this.castMode = CastPlaybackMode.live,
    this.archiveTitle,
    this.archiveShowName,
    this.archiveBroadcastId,
    this.archiveTracks = const [],
    this.archiveBroadcastStartedAt,
  });

  /// Current discovery status.
  final DiscoveryStatus discoveryStatus;

  /// All discovered UPnP media renderers.
  final List<UpnpDevice> discoveredDevices;

  /// Current connection status to the active device.
  final CastConnectionStatus connectionStatus;

  /// The device we are currently casting to, if any.
  final UpnpDevice? activeDevice;

  /// Error message, if any.
  final String? errorMessage;

  /// Whether the cast device is currently playing audio.
  final bool isPlaying;

  /// Last known volume of the cast device (0–100).
  final int? volume;

  /// Per-member volumes for Sonos group casting.
  ///
  /// Maps member room name → volume (0–100).
  /// Empty for standalone speakers or non-Sonos devices.
  final Map<String, int> memberVolumes;

  /// Current playback mode of the cast session.
  final CastPlaybackMode castMode;

  /// Title of the currently casting archive broadcast.
  final String? archiveTitle;

  /// Show name of the currently casting archive broadcast.
  final String? archiveShowName;

  /// Broadcast ID of the currently casting archive.
  final int? archiveBroadcastId;

  /// Track list for the currently casting archive broadcast.
  final List<ArchiveTrack> archiveTracks;

  /// When the currently casting archive broadcast started airing.
  final DateTime? archiveBroadcastStartedAt;

  /// Whether the cast session is in archive mode.
  bool get isArchiveCast => castMode == CastPlaybackMode.archive;

  /// Average volume across all group members.
  ///
  /// Returns [volume] for standalone speakers.
  /// Returns the arithmetic mean of [memberVolumes] for groups,
  /// or [volume] if member volumes haven't been fetched yet.
  int? get averageVolume {
    if (memberVolumes.isEmpty) return volume;
    final values = memberVolumes.values;
    final sum = values.fold<int>(0, (a, b) => a + b);
    return (sum / values.length).round();
  }

  /// Whether we are actively casting to a device.
  bool get isCasting =>
      connectionStatus == CastConnectionStatus.connected &&
      activeDevice != null;

  /// Whether we are in the process of connecting.
  bool get isConnecting => connectionStatus == CastConnectionStatus.connecting;

  CastState copyWith({
    DiscoveryStatus? discoveryStatus,
    List<UpnpDevice>? discoveredDevices,
    CastConnectionStatus? connectionStatus,
    UpnpDevice? activeDevice,
    String? errorMessage,
    bool? isPlaying,
    int? volume,
    Map<String, int>? memberVolumes,
    CastPlaybackMode? castMode,
    String? archiveTitle,
    String? archiveShowName,
    int? archiveBroadcastId,
    List<ArchiveTrack>? archiveTracks,
    DateTime? archiveBroadcastStartedAt,
    bool clearActiveDevice = false,
    bool clearError = false,
    bool clearVolume = false,
    bool clearMemberVolumes = false,
    bool clearArchiveMetadata = false,
  }) => CastState(
    discoveryStatus: discoveryStatus ?? this.discoveryStatus,
    discoveredDevices: discoveredDevices ?? this.discoveredDevices,
    connectionStatus: connectionStatus ?? this.connectionStatus,
    activeDevice: clearActiveDevice
        ? null
        : (activeDevice ?? this.activeDevice),
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    isPlaying: isPlaying ?? this.isPlaying,
    volume: clearVolume ? null : (volume ?? this.volume),
    memberVolumes: clearMemberVolumes
        ? const {}
        : (memberVolumes ?? this.memberVolumes),
    castMode: castMode ?? this.castMode,
    archiveTitle: clearArchiveMetadata
        ? null
        : (archiveTitle ?? this.archiveTitle),
    archiveShowName: clearArchiveMetadata
        ? null
        : (archiveShowName ?? this.archiveShowName),
    archiveBroadcastId: clearArchiveMetadata
        ? null
        : (archiveBroadcastId ?? this.archiveBroadcastId),
    archiveTracks: clearArchiveMetadata
        ? const []
        : (archiveTracks ?? this.archiveTracks),
    archiveBroadcastStartedAt: clearArchiveMetadata
        ? null
        : (archiveBroadcastStartedAt ?? this.archiveBroadcastStartedAt),
  );
}
