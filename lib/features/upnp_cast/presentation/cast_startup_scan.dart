/// UPnP Cast — Startup scan for active RaBe speakers.
///
/// When the app launches, performs a background SSDP discovery
/// and checks each found device for an active RaBe stream.
/// If one or more devices are already streaming RaBe, exposes
/// them so the UI can offer the user to take control.
///
/// The scan runs exactly once per app launch and does not
/// repeat unless manually triggered.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/cast_state.dart';
import '../domain/upnp_device.dart';
import 'upnp_cast_providers.dart';

/// A device detected as playing RaBe content, with its playback mode.
@immutable
class DetectedRabeDevice {
  const DetectedRabeDevice({
    required this.device,
    required this.mode,
    this.currentUri,
  });

  /// The discovered UPnP device.
  final UpnpDevice device;

  /// Whether it's playing the live stream or archive content.
  final CastPlaybackMode mode;

  /// The transport URI currently loaded on the device.
  ///
  /// Available when the device is playing archive content, so the
  /// caller can resolve the broadcast metadata from the RAAR API.
  final String? currentUri;
}

/// Result of the startup scan: devices already streaming RaBe.
@immutable
class StartupScanResult {
  const StartupScanResult({
    this.devicesPlayingRabe = const [],
    this.isScanning = false,
    this.hasCompleted = false,
  });

  /// Devices detected as currently playing RaBe content.
  final List<DetectedRabeDevice> devicesPlayingRabe;

  /// Whether the scan is currently in progress.
  final bool isScanning;

  /// Whether the scan has finished (regardless of results).
  final bool hasCompleted;

  StartupScanResult copyWith({
    List<DetectedRabeDevice>? devicesPlayingRabe,
    bool? isScanning,
    bool? hasCompleted,
  }) => StartupScanResult(
    devicesPlayingRabe: devicesPlayingRabe ?? this.devicesPlayingRabe,
    isScanning: isScanning ?? this.isScanning,
    hasCompleted: hasCompleted ?? this.hasCompleted,
  );
}

/// Notifier that performs a one-time startup scan for speakers
/// already playing RaBe on the local network.
class StartupScanNotifier extends Notifier<StartupScanResult> {
  @override
  StartupScanResult build() => const StartupScanResult();

  /// Runs the startup discovery scan.
  ///
  /// 1. Discovers UPnP devices via SSDP.
  /// 2. For each device, queries its current transport URI.
  /// 3. Collects devices whose URI matches a RaBe stream.
  ///
  /// Safe to call multiple times — only the first invocation
  /// actually scans; subsequent calls are no-ops.
  Future<void> scan() async {
    // Guard: don't re-scan if already done or in progress.
    if (state.hasCompleted || state.isScanning) return;

    state = state.copyWith(isScanning: true);

    final repo = ref.read(upnpCastRepositoryProvider);

    try {
      // Skip the scan if we're already casting — no need to prompt.
      if (repo.state.isCasting) {
        state = state.copyWith(isScanning: false, hasCompleted: true);
        return;
      }

      debugPrint('StartupScan: Beginning device discovery…');
      final devices = await repo.discoverDevices();
      debugPrint(
        'StartupScan: Found ${devices.length} device(s), '
        'checking for active RaBe streams…',
      );

      final rabeDevices = <DetectedRabeDevice>[];

      // Check each device in parallel for faster results.
      final futures = devices.map((device) async {
        final detection = await repo.detectRabePlayback(device);
        if (detection != null) {
          debugPrint(
            'StartupScan: "${device.displayName}" is playing '
            'RaBe ${detection.mode.name}!',
          );
          return DetectedRabeDevice(
            device: device,
            mode: detection.mode,
            currentUri: detection.currentUri,
          );
        }
        return null;
      });

      final results = await Future.wait(futures);
      for (final detected in results) {
        if (detected != null) rabeDevices.add(detected);
      }

      debugPrint(
        'StartupScan: ${rabeDevices.length} device(s) streaming RaBe.',
      );

      state = state.copyWith(
        devicesPlayingRabe: rabeDevices,
        isScanning: false,
        hasCompleted: true,
      );
    } catch (e) {
      debugPrint('StartupScan: Error during scan: $e');
      state = state.copyWith(isScanning: false, hasCompleted: true);
    }
  }

  /// Clears the scan result (e.g. after the user dismisses the dialog
  /// or takes control of a device).
  void clear() {
    state = state.copyWith(devicesPlayingRabe: []);
  }
}

/// Provider for the startup scan state and controller.
final startupScanProvider =
    NotifierProvider<StartupScanNotifier, StartupScanResult>(
      StartupScanNotifier.new,
    );
