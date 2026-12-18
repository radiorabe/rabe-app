/// UPnP Cast — Riverpod providers.
///
/// Wires the UPnP cast repository and state into the widget tree.
/// Provides:
/// - Device discovery trigger
/// - Cast session management
/// - Integration with the existing player (pauses local audio
///   when casting, resumes when disconnecting)
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/networking/archive_client_provider.dart';
import '../../../core/networking/rabe_archive_client.dart';
import '../../archive/domain/archive_track.dart';
import '../../now_playing/presentation/now_playing_providers.dart';
import '../../player/domain/player_state.dart';
import '../../player/presentation/player_providers.dart';
import '../../settings/presentation/settings_providers.dart';
import '../../settings/domain/stream_quality.dart';
import '../data/upnp_cast_repository.dart';
import '../domain/cast_state.dart';
import '../domain/upnp_device.dart';

/// Resolves archive metadata (show name, broadcast ID, tracks) from
/// the RAAR API and stores it in the cast repository.
///
/// Used after adopting a device that is already playing archive content
/// so the player UI can show the show name and "go back to show" button.
/// Failures are silently ignored.
Future<void> resolveArchiveMetadata({
  required RabeArchiveClient archiveClient,
  required UpnpCastRepository repo,
  required String currentUri,
}) async {
  final broadcast = await archiveClient.fetchBroadcastForAudioUrl(currentUri);
  if (broadcast == null) {
    debugPrint('UPnP: Could not resolve broadcast for URI: $currentUri');
    return;
  }

  List<ArchiveTrack> tracks = const [];
  try {
    tracks = await archiveClient.fetchBroadcastTracks(broadcast.id);
  } catch (_) {
    // Non-critical — tracklist just won't be available.
  }

  repo.updateArchiveMetadata(
    title: broadcast.label,
    showName: broadcast.show.name,
    broadcastId: broadcast.id,
    tracks: tracks,
    broadcastStartedAt: broadcast.startedAt,
  );
}

/// Provides the singleton [UpnpCastRepository].
final upnpCastRepositoryProvider = Provider<UpnpCastRepository>((ref) {
  final repo = UpnpCastRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

/// Streams the [CastState] to the UI.
final castStateStreamProvider = StreamProvider<CastState>((ref) {
  final repo = ref.watch(upnpCastRepositoryProvider);
  return repo.stateStream;
});

/// Checks whether a discovered device is currently playing RaBe.
///
/// Keyed by the device itself; auto-disposed so reopening the device
/// sheet checks again. Returns a [RabePlaybackDetection]
/// if the device is streaming RaBe (live or archive), `null` otherwise.
final deviceRabePlaybackProvider = FutureProvider.autoDispose
    .family<RabePlaybackDetection?, UpnpDevice>((ref, device) {
      final repo = ref.read(upnpCastRepositoryProvider);
      return repo.detectRabePlayback(device);
    });

/// Provides the current [CastState] synchronously.
final currentCastStateProvider = Provider<CastState>((ref) {
  return ref.watch(castStateStreamProvider).value ?? const CastState();
});

/// Whether we are currently casting to a device.
final isCastingProvider = Provider<bool>((ref) {
  return ref.watch(currentCastStateProvider).isCasting;
});

/// Whether the cast device is currently playing.
final castIsPlayingProvider = Provider<bool>((ref) {
  return ref.watch(currentCastStateProvider).isPlaying;
});

/// Last known volume of the cast device (0–100).
///
/// For group devices, returns the average of all member volumes.
/// For standalone devices, returns the single device volume.
final castVolumeProvider = Provider<int?>((ref) {
  final state = ref.watch(currentCastStateProvider);
  return state.averageVolume;
});

/// Effective "is playing" state that accounts for cast mode.
///
/// When casting: returns the cast device's playback state.
/// When local: returns the local audio handler's state.
final effectiveIsPlayingProvider = Provider<bool>((ref) {
  final casting = ref.watch(isCastingProvider);
  if (casting) {
    return ref.watch(castIsPlayingProvider);
  }
  return ref.watch(currentPlayerStateProvider).isPlaying;
});

// ── Cast position / duration ──────────────────

/// Streams the cast device's playback position.
///
/// Emits periodically when casting archive content via
/// [UpnpCastRepository.positionStream].
final castPositionProvider = StreamProvider<Duration>((ref) {
  final repo = ref.watch(upnpCastRepositoryProvider);
  return repo.positionStream;
});

/// Streams the cast device's track duration.
final castDurationProvider = StreamProvider<Duration>((ref) {
  final repo = ref.watch(upnpCastRepositoryProvider);
  return repo.durationStream;
});

// ── Effective (unified local + cast) providers ─

/// Effective player state that merges local and cast state.
///
/// When casting archive: builds a [PlayerState] from [CastState]
/// with archive metadata from the cast session.
/// When casting live: uses local state with overridden play status.
/// When not casting: uses local state directly.
final effectivePlayerStateProvider = Provider<PlayerState>((ref) {
  final castState = ref.watch(currentCastStateProvider);

  if (castState.isCasting && castState.isArchiveCast) {
    return PlayerState(
      status: castState.isPlaying ? PlayerStatus.playing : PlayerStatus.paused,
      mode: PlayerMode.archive,
      archiveTitle: castState.archiveTitle,
      archiveShowName: castState.archiveShowName,
      archiveBroadcastId: castState.archiveBroadcastId,
      archiveTracks: castState.archiveTracks,
      archiveBroadcastStartedAt: castState.archiveBroadcastStartedAt,
    );
  }

  final localState = ref.watch(currentPlayerStateProvider);

  if (castState.isCasting) {
    // Cast is in live mode — override both status and mode so
    // the UI switches back from archive immediately, even before
    // the local audio handler state propagates.
    return localState.copyWith(
      status: castState.isPlaying ? PlayerStatus.playing : PlayerStatus.paused,
      mode: PlayerMode.live,
    );
  }

  return localState;
});

/// Effective playback position (cast or local).
final effectivePositionProvider = Provider<Duration>((ref) {
  final castState = ref.watch(currentCastStateProvider);
  if (castState.isCasting && castState.isArchiveCast) {
    return ref.watch(castPositionProvider).value ?? Duration.zero;
  }
  return ref.watch(playerPositionProvider).value ?? Duration.zero;
});

/// Effective track duration (cast or local).
final effectiveDurationProvider = Provider<Duration>((ref) {
  final castState = ref.watch(currentCastStateProvider);
  if (castState.isCasting && castState.isArchiveCast) {
    return ref.watch(castDurationProvider).value ?? Duration.zero;
  }
  return ref.watch(playerDurationProvider).value ?? Duration.zero;
});

/// Effective archive track based on position (cast or local).
final effectiveArchiveTrackProvider = Provider<ArchiveTrack?>((ref) {
  final state = ref.watch(effectivePlayerStateProvider);
  if (!state.isArchive ||
      state.archiveTracks.isEmpty ||
      state.archiveBroadcastStartedAt == null) {
    return null;
  }
  final position = ref.watch(effectivePositionProvider);
  for (final track in state.archiveTracks) {
    final offset = track.offsetFrom(state.archiveBroadcastStartedAt!);
    final endOffset = offset + track.duration;
    if (position >= offset && position < endOffset) {
      return track;
    }
  }
  return null;
});

// ── Cast notification sync ──────────────────

/// Keeps the OS notification / lock screen in sync while casting.
///
/// When casting live: shows the songticker metadata and overrides
/// the playback state so the foreground service stays alive.
/// When casting archive: shows the current archive track metadata.
/// When not casting: clears the override so the normal sync
/// provider takes over again.
///
/// Must be watched (e.g. via [ref.watch] in the player screen)
/// so it stays alive.
final castNotificationSyncProvider = Provider<void>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  final repo = ref.watch(upnpCastRepositoryProvider);
  final castState = ref.watch(currentCastStateProvider);

  if (!castState.isCasting) {
    // Not casting — clear any leftover override.
    handler.clearCastNotificationState();
    return;
  }

  // Keep the notification alive by reporting the cast play state.
  // Notification / lock screen play and pause drive the cast device.
  handler.setCastNotificationState(
    isPlaying: castState.isPlaying,
    onPlay: repo.play,
    onPause: repo.pause,
  );

  if (castState.isArchiveCast) {
    // Archive cast — show the current track or broadcast title.
    final track = ref.watch(effectiveArchiveTrackProvider);
    handler.updateNowPlayingMetadata(
      title: track?.title ?? castState.archiveTitle ?? 'Archive',
      artist: track?.artist ?? castState.archiveShowName ?? 'RaBe Radio',
    );
  } else {
    // Live cast — forward songticker metadata.
    final nowPlayingAsync = ref.watch(nowPlayingStreamProvider);
    nowPlayingAsync.whenData((nowPlaying) {
      if (nowPlaying.isNotEmpty) {
        handler.updateNowPlayingMetadata(
          title: nowPlaying.title,
          artist: nowPlaying.subtitle,
        );
      } else {
        handler.updateNowPlayingMetadata(title: 'RaBe Radio', artist: 'Live');
      }
    });
  }
});

/// Controller for cast actions — discovery, connect, disconnect.
///
/// Bridges the UI with the repository and coordinates with
/// the local audio handler (pauses local playback when casting).
class CastController extends Notifier<CastState> {
  @override
  CastState build() {
    final repo = ref.watch(upnpCastRepositoryProvider);
    // Subscribe to repo state changes.
    final sub = repo.stateStream.listen((state) {
      this.state = state;
    });
    ref.onDispose(sub.cancel);
    return repo.state;
  }

  /// Triggers device discovery on the local network.
  Future<List<UpnpDevice>> discoverDevices() async {
    final repo = ref.read(upnpCastRepositoryProvider);
    return repo.discoverDevices();
  }

  /// Connects to a device and begins casting.
  ///
  /// If the local player is currently in archive mode, hands off
  /// the archive stream to the cast device. If the device is
  /// already streaming RaBe live, adopts the existing session.
  /// Otherwise sends the live stream URI and starts fresh playback.
  ///
  /// Pauses local audio playback to avoid double audio.
  Future<bool> castToDevice(UpnpDevice device) async {
    final repo = ref.read(upnpCastRepositoryProvider);
    final audioHandler = ref.read(audioHandlerProvider);

    // If the local player is playing archive content, cast that
    // instead of switching to the live stream.
    if (audioHandler.mode == PlayerMode.archive &&
        audioHandler.archiveAudioUrl != null) {
      final localState = audioHandler.currentState;
      await audioHandler.pause();

      // Send the archive stream; the session is only established
      // if the device accepts it.
      final success = await repo.castArchive(
        device: device,
        audioUrl: audioHandler.archiveAudioUrl!,
        title: localState.archiveTitle ?? 'Archive',
        showName: localState.archiveShowName ?? '',
        broadcastId: localState.archiveBroadcastId,
        tracks: localState.archiveTracks,
        broadcastStartedAt: localState.archiveBroadcastStartedAt,
      );

      if (success) {
        // Seek the cast device to the same position.
        if (localState.position > Duration.zero) {
          await repo.seek(localState.position);
        }
        return true;
      } else {
        await audioHandler.play();
        return false;
      }
    }

    // Check if the device is already streaming RaBe (live or archive).
    final detection = await repo.detectRabePlayback(device);

    if (detection != null) {
      // Adopt the existing session — no need to re-send the URI.
      await audioHandler.pause();
      final success = await repo.adoptDevice(device, mode: detection.mode);
      if (!success) {
        await audioHandler.play();
        return false;
      }

      // Resolve archive metadata so the player UI can show
      // "go back to show" and other archive-specific controls.
      if (detection.mode == CastPlaybackMode.archive) {
        await resolveArchiveMetadata(
          archiveClient: ref.read(archiveClientProvider),
          repo: repo,
          currentUri: detection.currentUri,
        );
      }

      return true;
    }

    // Fresh cast — send the stream URI and start playback.
    final quality =
        ref.read(streamQualityProvider).value ?? StreamQuality.medium;

    // Pause local playback before casting.
    await audioHandler.pause();

    final success = await repo.castToDevice(
      device: device,
      quality: quality,
      title: _currentTitle,
      artist: _currentArtist,
    );

    if (!success) {
      // Restore local playback if casting failed.
      await audioHandler.play();
    }

    return success;
  }

  /// Disconnects from the cast device.
  ///
  /// If we were casting archive content, switches the local
  /// handler back to live mode so the UI reflects the correct
  /// state. Does **not** resume local playback automatically.
  Future<void> disconnect() async {
    final wasArchiveCast = state.isArchiveCast;
    final repo = ref.read(upnpCastRepositoryProvider);
    await repo.disconnect();

    if (wasArchiveCast) {
      final audioHandler = ref.read(audioHandlerProvider);
      // Reset the local handler to live mode.
      await audioHandler.switchToLive();
    }
  }

  /// Pauses playback on the cast device.
  Future<void> pause() async {
    final repo = ref.read(upnpCastRepositoryProvider);
    await repo.pause();
  }

  /// Resumes playback on the cast device.
  Future<void> play() async {
    final repo = ref.read(upnpCastRepositoryProvider);
    await repo.play();
  }

  /// Sets the volume on the cast device.
  ///
  /// Performs an optimistic update so the slider stays smooth,
  /// then sends the SOAP request. Rolls back on failure.
  ///
  /// For groups, optimistically computes proportional per-member
  /// volumes so the UI reflects the new average immediately.
  Future<void> setVolume(int volume) async {
    final previousVolume = state.volume;
    final previousMemberVolumes = state.memberVolumes;
    final isGroup =
        state.activeDevice?.isGroup == true && state.memberVolumes.isNotEmpty;

    if (isGroup) {
      // Optimistic proportional update for smooth UI.
      final currentAvg = state.averageVolume ?? 50;
      final optimisticMembers = <String, int>{};
      if (currentAvg < 1) {
        for (final name in previousMemberVolumes.keys) {
          optimisticMembers[name] = volume;
        }
      } else {
        final ratio = volume / currentAvg;
        for (final entry in previousMemberVolumes.entries) {
          optimisticMembers[entry.key] = (entry.value * ratio).round().clamp(
            0,
            100,
          );
        }
      }
      state = state.copyWith(memberVolumes: optimisticMembers);
    } else {
      state = state.copyWith(volume: volume);
    }

    final repo = ref.read(upnpCastRepositoryProvider);
    final ok = await repo.setVolume(volume);

    if (!ok) {
      // Roll back to previous state or re-fetch the real volume.
      if (isGroup) {
        state = state.copyWith(memberVolumes: previousMemberVolumes);
      } else {
        final actualVol = await repo.getVolume();
        state = state.copyWith(volume: actualVol ?? previousVolume);
      }
    }
  }

  // ── Archive cast playback ─────────────────

  /// Starts playing an archived broadcast on the cast device.
  ///
  /// Stops local playback and sends the archive audio URL to
  /// the connected UPnP device. Falls back to local playback
  /// if the cast command fails.
  Future<void> playArchive({
    required String audioUrl,
    required String title,
    required String showName,
    int? broadcastId,
    List<ArchiveTrack> tracks = const [],
    DateTime? broadcastStartedAt,
  }) async {
    final repo = ref.read(upnpCastRepositoryProvider);
    final audioHandler = ref.read(audioHandlerProvider);

    // Local playback is already paused while a cast session is active.
    final success = await repo.castArchive(
      audioUrl: audioUrl,
      title: title,
      showName: showName,
      broadcastId: broadcastId,
      tracks: tracks,
      broadcastStartedAt: broadcastStartedAt,
    );

    if (!success) {
      // Fallback to local playback.
      await audioHandler.playArchive(
        audioUrl: audioUrl,
        title: title,
        showName: showName,
        broadcastId: broadcastId,
        tracks: tracks,
        broadcastStartedAt: broadcastStartedAt,
      );
    }
  }

  /// Seeks to a position on the cast device.
  ///
  /// Only meaningful when casting archive content.
  Future<void> seek(Duration position) async {
    final repo = ref.read(upnpCastRepositoryProvider);
    await repo.seek(position);
  }

  /// Switches the cast device back to the live RaBe stream.
  ///
  /// Used when the user taps "Back to Live" while casting
  /// archive content. Also resets the local audio handler so
  /// that [currentPlayerStateProvider] reflects live mode
  /// immediately (and is correct if the user later disconnects).
  Future<void> switchToLive() async {
    final repo = ref.read(upnpCastRepositoryProvider);
    final quality =
        ref.read(streamQualityProvider).value ?? StreamQuality.medium;
    await repo.switchToLive(
      quality: quality,
      title: _currentTitle,
      artist: _currentArtist,
    );

    // Reset local handler so its state reflects live mode.
    final audioHandler = ref.read(audioHandlerProvider);
    await audioHandler.switchToLive();
  }

  // ── Metadata helpers ──────────────────────

  String get _currentTitle {
    final nowPlaying = ref.read(nowPlayingStreamProvider).value;
    return nowPlaying?.title ?? 'RaBe Radio';
  }

  String get _currentArtist {
    final nowPlaying = ref.read(nowPlayingStreamProvider).value;
    return nowPlaying?.subtitle ?? 'Live';
  }
}

/// Provides the [CastController] for managing cast actions.
final castControllerProvider = NotifierProvider<CastController, CastState>(
  CastController.new,
);
