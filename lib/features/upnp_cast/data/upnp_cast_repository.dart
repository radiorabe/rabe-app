/// UPnP Cast — Repository implementation.
///
/// Orchestrates SSDP discovery, device parsing, and transport
/// control into a single high-level API used by the presentation
/// layer.
///
/// Manages the lifecycle of an active cast session, including:
/// - Automatic discovery of UPnP renderers (Sonos, etc.)
/// - Setting the stream URI and starting playback
/// - Forwarding play/pause/stop commands to the device
/// - Volume control
/// - Periodic health checks to detect disconnected devices
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../archive/domain/archive_track.dart';
import '../../settings/domain/stream_quality.dart';
import '../domain/cast_state.dart';
import '../domain/upnp_device.dart';
import 'ssdp_discovery.dart';
import 'sonos_zone_topology.dart';
import 'upnp_av_transport.dart';
import 'upnp_device_parser.dart';
import 'upnp_rendering_control.dart';

/// The RaBe live stream URLs at different bitrates.
///
/// Mirrors the URLs in [RabeAudioHandler] for consistency.
const Map<StreamQuality, String> castStreamUrls = {
  StreamQuality.low: 'https://stream.rabe.ch/livestream/rabe-low.mp3',
  StreamQuality.medium: 'https://stream.rabe.ch/livestream/rabe-mid.mp3',
  StreamQuality.high: 'https://stream.rabe.ch/livestream/rabe-hd.mp3',
};

/// Result of [UpnpCastRepository.detectRabePlayback].
///
/// Contains the detected playback mode (live / archive) and the
/// raw URI the device is currently playing, so callers can resolve
/// additional metadata (e.g. the broadcast for an archive stream).
class RabePlaybackDetection {
  const RabePlaybackDetection({required this.mode, required this.currentUri});

  /// Whether the device is playing a live stream or archive content.
  final CastPlaybackMode mode;

  /// The transport URI currently loaded on the device.
  final String currentUri;
}

/// High-level UPnP cast manager.
///
/// Coordinates discovery, transport, and rendering control
/// into a clean API for the presentation layer.
class UpnpCastRepository {
  UpnpCastRepository({
    SsdpDiscovery? discovery,
    UpnpDeviceParser? parser,
    UpnpAvTransport? avTransport,
    UpnpRenderingControl? renderingControl,
    SonosZoneTopology? zoneTopology,
  }) : _discovery = discovery ?? SsdpDiscovery(),
       _parser = parser ?? UpnpDeviceParser(),
       _avTransport = avTransport ?? UpnpAvTransport(),
       _renderingControl = renderingControl ?? UpnpRenderingControl(),
       _zoneTopology = zoneTopology ?? SonosZoneTopology();

  final SsdpDiscovery _discovery;
  final UpnpDeviceParser _parser;
  final UpnpAvTransport _avTransport;
  final UpnpRenderingControl _renderingControl;
  final SonosZoneTopology _zoneTopology;

  /// Stream controller for state updates.
  final _stateController = StreamController<CastState>.broadcast();

  CastState _state = const CastState();
  Timer? _healthCheckTimer;
  Timer? _positionTimer;

  /// Stream controllers for cast playback position and duration.
  ///
  /// Updated via polling when casting archive content.
  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration>.broadcast();

  /// The current cast state.
  CastState get state => _state;

  /// A stream of [CastState] updates.
  Stream<CastState> get stateStream => _stateController.stream;

  /// Stream of playback position updates from the cast device.
  ///
  /// Emits periodically when casting archive content.
  Stream<Duration> get positionStream => _positionController.stream;

  /// Stream of duration updates from the cast device.
  ///
  /// Emits when casting archive content.
  Stream<Duration> get durationStream => _durationController.stream;

  /// Host fragments used to detect an active RaBe session.
  static const _rabeLiveHost = 'stream.rabe.ch/livestream/rabe-';
  static const _rabeArchiveHost = 'archiv.rabe.ch';

  /// Starts SSDP discovery and returns discovered devices.
  ///
  /// Updates the state as devices are found. Can be called
  /// multiple times to rescan the network.
  Future<List<UpnpDevice>> discoverDevices() async {
    _updateState(
      _state.copyWith(
        discoveryStatus: DiscoveryStatus.scanning,
        discoveredDevices: [],
        clearError: true,
      ),
    );

    final devices = <UpnpDevice>[];

    try {
      debugPrint('UPnP: Starting device discovery…');
      await for (final response in _discovery.discover()) {
        debugPrint('UPnP: Processing SSDP response from ${response.location}');
        final device = await _parser.parseDevice(response);
        if (device != null && device.canPlay) {
          devices.add(device);
          debugPrint(
            'UPnP: Added ${device.displayName} (${devices.length} total)',
          );
          _updateState(
            _state.copyWith(discoveredDevices: List.unmodifiable(devices)),
          );
        }
      }
    } on SocketException catch (e) {
      // Network/permission issues — provide a user-friendly message.
      final message = e.osError?.errorCode == 1
          ? 'Multicast not permitted. Check Wi-Fi permissions.'
          : 'Network error: ${e.message}';
      _updateState(
        _state.copyWith(
          discoveryStatus: DiscoveryStatus.error,
          errorMessage: message,
        ),
      );
      return devices;
    } catch (e) {
      _updateState(
        _state.copyWith(
          discoveryStatus: DiscoveryStatus.error,
          errorMessage: e.toString(),
        ),
      );
      return devices;
    }

    // ── Sonos zone group discovery ──────────
    // After SSDP discovery, query a Sonos device for its zone group
    // topology. This tells us which speakers are grouped together
    // and who the coordinator is — the coordinator receives all
    // AVTransport commands for the entire group.
    final mergedDevices = await _mergeSonosGroups(devices);

    _updateState(
      _state.copyWith(
        discoveryStatus: DiscoveryStatus.idle,
        discoveredDevices: List.unmodifiable(mergedDevices),
      ),
    );

    return mergedDevices;
  }

  /// Connects to a device and starts casting the live RaBe stream.
  ///
  /// Stops local playback is handled by the caller (presentation layer).
  Future<bool> castToDevice({
    required UpnpDevice device,
    StreamQuality quality = StreamQuality.medium,
    String title = 'RaBe Radio',
    String artist = 'Live',
  }) async {
    if (device.avTransportControlUrl == null) return false;

    _updateState(
      _state.copyWith(
        connectionStatus: CastConnectionStatus.connecting,
        activeDevice: device,
        clearError: true,
      ),
    );

    final streamUrl = castStreamUrls[quality]!;

    // For Sonos devices, use radio URI prefix for proper display.
    final isSonos = device.isSonos;

    final success = await _avTransport.setAVTransportURIAndPlay(
      controlUrl: device.avTransportControlUrl!,
      streamUri: streamUrl,
      title: title,
      artist: artist,
      forceRadio: isSonos,
    );

    if (success) {
      _updateState(
        _state.copyWith(
          connectionStatus: CastConnectionStatus.connected,
          isPlaying: true,
        ),
      );
      _startHealthCheck();
      // Fetch the device's current volume immediately so the UI
      // can display it without waiting for the first health check.
      _fetchInitialVolume(device);
    } else {
      _updateState(
        _state.copyWith(
          connectionStatus: CastConnectionStatus.error,
          errorMessage: 'Failed to start playback on ${device.displayName}',
          clearActiveDevice: true,
        ),
      );
    }

    return success;
  }

  /// Starts playing an archived broadcast on [device], or on the
  /// connected cast device when [device] is omitted.
  ///
  /// Sends the archive audio URL to the device with metadata and
  /// starts position polling for seek bar support. A new [device]
  /// only becomes the active session if it accepts the stream.
  Future<bool> castArchive({
    UpnpDevice? device,
    required String audioUrl,
    required String title,
    required String showName,
    int? broadcastId,
    List<ArchiveTrack> tracks = const [],
    DateTime? broadcastStartedAt,
  }) async {
    final target = device ?? _state.activeDevice;
    final controlUrl = target?.avTransportControlUrl;
    if (target == null || controlUrl == null) return false;
    final isNewSession = target != _state.activeDevice || !_state.isCasting;

    debugPrint('UPnP: Casting archive "$title" to ${target.displayName}');

    final success = await _avTransport.setAVTransportURIAndPlay(
      controlUrl: controlUrl,
      streamUri: audioUrl,
      title: title,
      artist: showName,
      // Archive content uses musicTrack class (not radio),
      // enabling seeking on DLNA renderers.
      forceRadio: false,
    );

    if (success) {
      _updateState(
        _state.copyWith(
          connectionStatus: CastConnectionStatus.connected,
          activeDevice: target,
          isPlaying: true,
          castMode: CastPlaybackMode.archive,
          archiveTitle: title,
          archiveShowName: showName,
          archiveBroadcastId: broadcastId,
          archiveTracks: tracks,
          archiveBroadcastStartedAt: broadcastStartedAt,
        ),
      );
      if (isNewSession) {
        _startHealthCheck();
        _fetchInitialVolume(target);
      }
      _startPositionPolling();
    } else if (!_state.isCasting) {
      _updateState(
        _state.copyWith(connectionStatus: CastConnectionStatus.error),
      );
    }

    return success;
  }

  /// Switches back to the live RaBe stream on the connected device.
  ///
  /// Stops position polling and resets archive metadata.
  Future<bool> switchToLive({
    StreamQuality quality = StreamQuality.medium,
    String title = 'RaBe Radio',
    String artist = 'Live',
  }) async {
    final device = _state.activeDevice;
    if (device?.avTransportControlUrl == null) return false;

    final streamUrl = castStreamUrls[quality]!;

    debugPrint('UPnP: Switching back to live on ${device!.displayName}');

    final success = await _avTransport.setAVTransportURIAndPlay(
      controlUrl: device.avTransportControlUrl!,
      streamUri: streamUrl,
      title: title,
      artist: artist,
      forceRadio: device.isSonos,
    );

    if (success) {
      _stopPositionPolling();
      _updateState(
        _state.copyWith(
          isPlaying: true,
          castMode: CastPlaybackMode.live,
          clearArchiveMetadata: true,
        ),
      );
    }

    return success;
  }

  /// Updates the metadata shown on the cast device.
  ///
  /// Called when "now playing" data changes so the device display
  /// stays in sync with the current track/show.
  Future<bool> updateMetadata({
    required String title,
    String artist = 'RaBe Radio',
    StreamQuality quality = StreamQuality.medium,
  }) async {
    final device = _state.activeDevice;
    if (device == null || device.avTransportControlUrl == null) {
      return false;
    }

    final streamUrl = castStreamUrls[quality]!;

    // Re-setting the URI with new metadata updates the device display.
    // Note: on Sonos this briefly interrupts playback, so we only do
    // this when metadata actually changes.
    return _avTransport.setAVTransportURIAndPlay(
      controlUrl: device.avTransportControlUrl!,
      streamUri: streamUrl,
      title: title,
      artist: artist,
      forceRadio: device.isSonos,
    );
  }

  /// Pauses playback on the cast device.
  Future<bool> pause() async {
    final device = _state.activeDevice;
    if (device?.avTransportControlUrl == null) return false;
    final ok = await _avTransport.pause(
      controlUrl: device!.avTransportControlUrl!,
    );
    if (ok) _updateState(_state.copyWith(isPlaying: false));
    return ok;
  }

  /// Resumes playback on the cast device.
  Future<bool> play() async {
    final device = _state.activeDevice;
    if (device?.avTransportControlUrl == null) return false;
    final ok = await _avTransport.play(
      controlUrl: device!.avTransportControlUrl!,
    );
    if (ok) _updateState(_state.copyWith(isPlaying: true));
    return ok;
  }

  /// Stops playback on the cast device.
  Future<bool> stopPlayback() async {
    final device = _state.activeDevice;
    if (device?.avTransportControlUrl == null) return false;
    final ok = await _avTransport.stop(
      controlUrl: device!.avTransportControlUrl!,
    );
    if (ok) _updateState(_state.copyWith(isPlaying: false));
    return ok;
  }

  /// Seeks to a position on the cast device.
  ///
  /// Only meaningful for archive playback (live streams don't support seeking).
  Future<bool> seek(Duration position) async {
    final device = _state.activeDevice;
    if (device?.avTransportControlUrl == null) return false;

    debugPrint('UPnP: Seeking to ${position.inSeconds}s');
    return _avTransport.seek(
      controlUrl: device!.avTransportControlUrl!,
      position: position,
    );
  }

  /// Gets the current playback position and duration from the cast device.
  Future<({Duration position, Duration duration})?> getPositionInfo() async {
    final device = _state.activeDevice;
    if (device?.avTransportControlUrl == null) return null;

    return _avTransport.getPositionInfo(
      controlUrl: device!.avTransportControlUrl!,
    );
  }

  /// Disconnects from the current cast device.
  ///
  /// Stops playback on the device and resets the cast state.
  Future<void> disconnect() async {
    _healthCheckTimer?.cancel();
    _healthCheckTimer = null;
    _stopPositionPolling();

    final device = _state.activeDevice;
    if (device?.avTransportControlUrl != null) {
      await _avTransport.stop(controlUrl: device!.avTransportControlUrl!);
    }

    _updateState(const CastState());
  }

  /// Checks whether a device is currently playing RaBe content.
  ///
  /// Queries the device's AVTransport for its current URI **and**
  /// transport state. Returns a [RabePlaybackDetection] if
  /// the URI matches a known RaBe stream (live or archive) *and*
  /// the device is actively playing. Returns `null` if the device
  /// is not playing RaBe content.
  Future<RabePlaybackDetection?> detectRabePlayback(UpnpDevice device) async {
    if (device.avTransportControlUrl == null) return null;

    final currentUri = await _avTransport.getCurrentURI(
      controlUrl: device.avTransportControlUrl!,
    );
    if (currentUri == null) return null;

    debugPrint('UPnP: ${device.displayName} current URI: $currentUri');

    // Determine which type of RaBe content is loaded.
    CastPlaybackMode? mode;
    if (currentUri.contains(_rabeLiveHost)) {
      mode = CastPlaybackMode.live;
    } else if (currentUri.contains(_rabeArchiveHost)) {
      mode = CastPlaybackMode.archive;
    }
    if (mode == null) return null;

    // Also verify the device is actually playing, not just paused
    // with a RaBe URI still loaded.
    final transportState = await _avTransport.getTransportState(
      controlUrl: device.avTransportControlUrl!,
    );
    debugPrint('UPnP: ${device.displayName} transport state: $transportState');
    if (transportState != 'PLAYING') return null;

    return RabePlaybackDetection(mode: mode, currentUri: currentUri);
  }

  /// Convenience wrapper: returns `true` when the device is playing
  /// any RaBe content (live or archive).
  Future<bool> isDeviceStreamingRaBe(UpnpDevice device) async {
    return await detectRabePlayback(device) != null;
  }

  /// Adopts an existing RaBe stream on a device without
  /// re-sending SetAVTransportURI.
  ///
  /// Used when the user selects a speaker that is already
  /// streaming RaBe — we just take over control (health check,
  /// volume sync) rather than interrupting the stream.
  ///
  /// [mode] indicates whether the device is playing live or
  /// archive content. Defaults to [CastPlaybackMode.live].
  Future<bool> adoptDevice(
    UpnpDevice device, {
    CastPlaybackMode mode = CastPlaybackMode.live,
  }) async {
    if (device.avTransportControlUrl == null) return false;

    debugPrint(
      'UPnP: Adopting existing RaBe ${mode.name} stream on '
      '"${device.displayName}"',
    );

    // Check transport state (playing vs paused).
    final transportState = await _avTransport.getTransportState(
      controlUrl: device.avTransportControlUrl!,
    );
    final isPlaying = transportState == 'PLAYING';

    _updateState(
      _state.copyWith(
        connectionStatus: CastConnectionStatus.connected,
        activeDevice: device,
        isPlaying: isPlaying,
        castMode: mode,
      ),
    );

    _startHealthCheck();
    _fetchInitialVolume(device);

    // Start position polling when adopting an archive stream
    // so the seek bar receives updates.
    if (mode == CastPlaybackMode.archive) {
      _startPositionPolling();
    }

    return true;
  }

  /// Updates the archive metadata on the current cast session.
  ///
  /// Called after [adoptDevice] with [CastPlaybackMode.archive]
  /// once the caller has resolved the broadcast from the archive
  /// API. This enables the player UI to show the show name,
  /// "go back to show" button, etc.
  void updateArchiveMetadata({
    required String title,
    required String showName,
    int? broadcastId,
    List<ArchiveTrack> tracks = const [],
    DateTime? broadcastStartedAt,
  }) {
    _updateState(
      _state.copyWith(
        archiveTitle: title,
        archiveShowName: showName,
        archiveBroadcastId: broadcastId,
        archiveTracks: tracks,
        archiveBroadcastStartedAt: broadcastStartedAt,
      ),
    );
    debugPrint(
      'UPnP: Updated archive metadata — '
      '"$title" (show: $showName, broadcast: $broadcastId)',
    );
  }

  /// Gets the current volume of the cast device (0–100).
  Future<int?> getVolume() async {
    final device = _state.activeDevice;
    if (device?.renderingControlUrl == null) return null;
    return _renderingControl.getVolume(
      controlUrl: device!.renderingControlUrl!,
    );
  }

  /// Sets the volume of the cast device (0–100).
  ///
  /// For group devices, adjusts each member proportionally:
  /// calculates the ratio between the new target average and
  /// the current average, then scales each member's volume by
  /// that ratio (clamped to 0–100).
  Future<bool> setVolume(int volume) async {
    final device = _state.activeDevice;
    if (device == null) return false;

    // Group mode: proportional per-member volume adjustment.
    if (device.isGroup && _state.memberVolumes.isNotEmpty) {
      return _setGroupVolumeProportionally(device, volume);
    }

    // Single device: direct volume set.
    if (device.renderingControlUrl == null) {
      debugPrint('UPnP Repo: setVolume — no renderingControlUrl on device');
      return false;
    }
    debugPrint('UPnP Repo: setVolume($volume) on ${device.displayName}');
    final ok = await _renderingControl.setVolume(
      controlUrl: device.renderingControlUrl!,
      volume: volume,
    );
    debugPrint('UPnP Repo: setVolume result=$ok');
    if (ok) _updateState(_state.copyWith(volume: volume));
    return ok;
  }

  /// Gets the current member volumes for a group device.
  ///
  /// Returns the current [memberVolumes] from state, or fetches
  /// them fresh if not yet available.
  Future<Map<String, int>> getMemberVolumes() async {
    if (_state.memberVolumes.isNotEmpty) return _state.memberVolumes;
    final device = _state.activeDevice;
    if (device == null || !device.isGroup) return {};
    return _fetchAllMemberVolumes(device);
  }

  /// Adjusts each group member's volume proportionally.
  ///
  /// The ratio is: newTargetAverage / currentAverage.
  /// Each member's volume is multiplied by this ratio.
  ///
  /// Edge case: if all members are currently at 0, sets every
  /// member to the target volume directly.
  Future<bool> _setGroupVolumeProportionally(
    UpnpDevice device,
    int targetAverage,
  ) async {
    final currentVolumes = Map<String, int>.of(_state.memberVolumes);
    final currentValues = currentVolumes.values.toList();
    final currentAvg =
        currentValues.fold<int>(0, (a, b) => a + b) /
        math.max(1, currentValues.length);

    debugPrint(
      'UPnP Repo: Group setVolume — target=$targetAverage, '
      'currentAvg=${currentAvg.toStringAsFixed(1)}, '
      'members=$currentVolumes',
    );

    // Calculate new per-member volumes.
    final newVolumes = <String, int>{};

    if (currentAvg < 1) {
      // All members at 0 — can't calculate a ratio.
      // Set everyone to the target value.
      for (final name in currentVolumes.keys) {
        newVolumes[name] = targetAverage;
      }
    } else {
      final ratio = targetAverage / currentAvg;
      for (final entry in currentVolumes.entries) {
        newVolumes[entry.key] = (entry.value * ratio).round().clamp(0, 100);
      }
    }

    debugPrint('UPnP Repo: Group new volumes = $newVolumes');

    // Send SetVolume to each member in parallel.
    var allOk = true;
    final futures = <Future<void>>[];

    for (final entry in newVolumes.entries) {
      final url = device.groupMemberRenderingUrls[entry.key];
      if (url == null) continue;
      futures.add(() async {
        final ok = await _renderingControl.setVolume(
          controlUrl: url,
          volume: entry.value,
        );
        if (!ok) allOk = false;
      }());
    }

    await Future.wait(futures);

    if (allOk) {
      _updateState(_state.copyWith(memberVolumes: newVolumes));
    } else {
      // Partial failure — refetch actual volumes.
      final refreshed = await _fetchAllMemberVolumes(device);
      if (refreshed.isNotEmpty) {
        _updateState(_state.copyWith(memberVolumes: refreshed));
      }
    }

    return allOk;
  }

  /// Fetches and stores the current volume from the device.
  ///
  /// For group devices, fetches each member's volume individually
  /// so proportional volume control works correctly.
  Future<void> _fetchInitialVolume(UpnpDevice device) async {
    if (device.isGroup && device.groupMemberRenderingUrls.isNotEmpty) {
      // Group: fetch each member's volume individually.
      debugPrint(
        'UPnP Repo: Fetching initial volumes for group '
        '(${device.groupMemberRenderingUrls.length} members)',
      );
      final volumes = await _fetchAllMemberVolumes(device);
      if (volumes.isNotEmpty) {
        _updateState(_state.copyWith(memberVolumes: volumes));
        debugPrint('UPnP Repo: Initial member volumes = $volumes');
      }
      return;
    }

    // Single device: fetch from the coordinator's rendering URL.
    if (device.renderingControlUrl == null) {
      debugPrint('UPnP Repo: _fetchInitialVolume — no renderingControlUrl');
      return;
    }
    debugPrint(
      'UPnP Repo: Fetching initial volume from '
      '${device.renderingControlUrl}',
    );
    final vol = await _renderingControl.getVolume(
      controlUrl: device.renderingControlUrl!,
    );
    debugPrint('UPnP Repo: Initial volume = $vol');
    if (vol != null) {
      _updateState(_state.copyWith(volume: vol));
    }
  }

  /// Fetches the current volume from every member in a group.
  ///
  /// Returns a map of member name → volume (0–100).
  /// Members that fail to respond are omitted from the result.
  Future<Map<String, int>> _fetchAllMemberVolumes(UpnpDevice device) async {
    final volumes = <String, int>{};
    for (final entry in device.groupMemberRenderingUrls.entries) {
      final vol = await _renderingControl.getVolume(controlUrl: entry.value);
      if (vol != null) {
        volumes[entry.key] = vol;
      }
    }
    return volumes;
  }

  /// Clean up resources.
  void dispose() {
    _healthCheckTimer?.cancel();
    _positionTimer?.cancel();
    _stateController.close();
    _positionController.close();
    _durationController.close();
    _parser.dispose();
    _avTransport.dispose();
    _renderingControl.dispose();
    _zoneTopology.dispose();
  }

  // ── Private helpers ────────────────────────

  /// Queries Sonos zone group topology and merges multi-speaker
  /// groups into the device list.
  ///
  /// For each multi-member group:
  /// - Replaces the individual Sonos member entries with a single
  ///   group entry that points to the **coordinator's** control URLs.
  /// - The group entry carries [UpnpDevice.groupMemberNames] so the
  ///   UI can show it distinctly.
  ///
  /// Standalone Sonos speakers and non-Sonos devices pass through
  /// unchanged.
  Future<List<UpnpDevice>> _mergeSonosGroups(List<UpnpDevice> devices) async {
    // Find the first Sonos device to query for zone topology.
    // All Sonos devices on the network share the same topology,
    // so any one will do.
    final sonosDevice = devices.where((d) => d.isSonos).firstOrNull;
    if (sonosDevice == null) return devices;

    // Extract the base URL (scheme + host + port) from the device location.
    final locationUri = Uri.parse(sonosDevice.location);
    final baseUrl =
        '${locationUri.scheme}://${locationUri.host}:${locationUri.port}';

    final groups = await _zoneTopology.getZoneGroups(baseUrl);
    if (groups.isEmpty) return devices;

    // Build a lookup: device location URL → parsed UpnpDevice.
    // Normalise by stripping the path — Sonos topology returns
    // full XML paths but we compare by host:port.
    final deviceByHostPort = <String, UpnpDevice>{};
    for (final d in devices) {
      final uri = Uri.tryParse(d.location);
      if (uri != null) {
        deviceByHostPort['${uri.host}:${uri.port}'] = d;
      }
    }

    // Track which discovered devices are consumed by a group.
    final consumed = <String>{};
    final result = <UpnpDevice>[];

    for (final group in groups) {
      // Map group members to their discovered UpnpDevice (if any).
      final memberDevices = <UpnpDevice>[];
      for (final member in group.members) {
        final memberUri = Uri.tryParse(member.location);
        if (memberUri == null) continue;
        final key = '${memberUri.host}:${memberUri.port}';
        final device = deviceByHostPort[key];
        if (device != null) {
          memberDevices.add(device);
        }
      }

      if (memberDevices.isEmpty) continue;

      // Find the coordinator's device (it must have been discovered
      // with AVTransport to be usable).
      final coordinatorMember = group.members
          .where((m) => m.uuid == group.coordinatorUuid)
          .firstOrNull;
      if (coordinatorMember == null) continue;

      final coordUri = Uri.tryParse(coordinatorMember.location);
      if (coordUri == null) continue;
      final coordKey = '${coordUri.host}:${coordUri.port}';
      final coordinatorDevice = deviceByHostPort[coordKey];

      if (coordinatorDevice == null || !coordinatorDevice.canPlay) {
        // Coordinator wasn't discovered or can't play —
        // keep individual devices as-is.
        continue;
      }

      if (group.isGroup) {
        // Multi-speaker group → create a combined entry.
        final memberNames = group.members
            .map((m) => m.zoneName)
            .where((n) => n.isNotEmpty)
            .toList();

        // Build per-member rendering control URLs for individual
        // volume control. Use the discovered device's URL if available,
        // otherwise derive it from the member's topology location
        // (Sonos always uses the same path structure).
        final memberRenderingUrls = <String, String>{};
        for (final member in group.members) {
          final mUri = Uri.tryParse(member.location);
          if (mUri == null || member.zoneName.isEmpty) continue;
          final key = '${mUri.host}:${mUri.port}';
          final discoveredDevice = deviceByHostPort[key];
          if (discoveredDevice?.renderingControlUrl != null) {
            memberRenderingUrls[member.zoneName] =
                discoveredDevice!.renderingControlUrl!;
          } else {
            // Derive from member location — Sonos standard path.
            memberRenderingUrls[member.zoneName] =
                '${mUri.scheme}://${mUri.host}:${mUri.port}'
                '/MediaRenderer/RenderingControl/Control';
          }
        }

        final groupDevice = UpnpDevice(
          friendlyName: coordinatorDevice.friendlyName,
          location: coordinatorDevice.location,
          usn: coordinatorDevice.usn,
          manufacturer: coordinatorDevice.manufacturer,
          modelName: coordinatorDevice.modelName,
          modelNumber: coordinatorDevice.modelNumber,
          roomName: coordinatorDevice.roomName,
          avTransportControlUrl: coordinatorDevice.avTransportControlUrl,
          renderingControlUrl: coordinatorDevice.renderingControlUrl,
          iconUrl: coordinatorDevice.iconUrl,
          groupMemberNames: memberNames,
          groupMemberRenderingUrls: memberRenderingUrls,
        );

        result.add(groupDevice);
        debugPrint(
          'UPnP: Merged Sonos group "${groupDevice.displayName}" '
          '(${memberNames.length} speakers, coordinator=${coordinatorDevice.roomName})',
        );

        // Mark all members as consumed.
        for (final member in group.members) {
          final mUri = Uri.tryParse(member.location);
          if (mUri != null) consumed.add('${mUri.host}:${mUri.port}');
        }
      } else {
        // Single-speaker "group" → keep the coordinator as-is.
        consumed.add(coordKey);
        result.add(coordinatorDevice);
      }
    }

    // Add any non-Sonos devices (or Sonos devices not in any group)
    // that weren't consumed.
    for (final d in devices) {
      final uri = Uri.tryParse(d.location);
      if (uri == null) continue;
      final key = '${uri.host}:${uri.port}';
      if (!consumed.contains(key)) {
        result.add(d);
      }
    }

    debugPrint(
      'UPnP: After group merge: ${result.length} entries '
      '(was ${devices.length} individual devices)',
    );

    return result;
  }

  void _updateState(CastState newState) {
    _state = newState;
    if (!_stateController.isClosed) {
      _stateController.add(newState);
    }
  }

  /// Periodically checks if the cast device is still responding.
  ///
  /// If the device becomes unreachable, resets the cast state.
  void _startHealthCheck() {
    _healthCheckTimer?.cancel();
    var failures = 0;
    var busy = false;
    _healthCheckTimer = Timer.periodic(const Duration(seconds: 15), (
      timer,
    ) async {
      final device = _state.activeDevice;
      if (device?.avTransportControlUrl == null) {
        timer.cancel();
        return;
      }
      // Skip a tick while the previous poll is still waiting on the device.
      if (busy) return;
      busy = true;

      final transportState = await _avTransport.getTransportState(
        controlUrl: device!.avTransportControlUrl!,
      );
      busy = false;

      // The session ended or moved to another device while we waited.
      if (!timer.isActive || _state.activeDevice != device) return;

      if (transportState == null) {
        // One dropped poll is normal on Wi-Fi; give up after two in a row.
        if (++failures < 2) return;
        timer.cancel();
        _updateState(
          const CastState(connectionStatus: CastConnectionStatus.disconnected),
        );
      } else {
        failures = 0;
        // Sync playback state from the device.
        final playing = transportState == 'PLAYING';
        if (playing != _state.isPlaying) {
          _updateState(_state.copyWith(isPlaying: playing));
        }

        // Sync volume — per-member for groups, single for others.
        if (device.isGroup && device.groupMemberRenderingUrls.isNotEmpty) {
          final volumes = await _fetchAllMemberVolumes(device);
          if (_state.activeDevice != device) return;
          if (volumes.isNotEmpty && volumes != _state.memberVolumes) {
            _updateState(_state.copyWith(memberVolumes: volumes));
          }
        } else if (device.renderingControlUrl != null) {
          final vol = await _renderingControl.getVolume(
            controlUrl: device.renderingControlUrl!,
          );
          if (_state.activeDevice != device) return;
          if (vol != null && vol != _state.volume) {
            _updateState(_state.copyWith(volume: vol));
          }
        }
      }
    });
  }

  /// Starts periodic polling of the device's playback position.
  ///
  /// Emits updates on [positionStream] and [durationStream] every
  /// second. Used for archive playback seek bar support.
  void _startPositionPolling() {
    _stopPositionPolling();
    _positionTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      final info = await getPositionInfo();
      if (info != null) {
        if (!_positionController.isClosed) {
          _positionController.add(info.position);
        }
        if (!_durationController.isClosed) {
          _durationController.add(info.duration);
        }
      }
    });
  }

  /// Stops position polling.
  void _stopPositionPolling() {
    _positionTimer?.cancel();
    _positionTimer = null;
  }
}
