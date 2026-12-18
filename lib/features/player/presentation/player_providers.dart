/// Player — Riverpod providers.
///
/// Wires the audio handler and player state into the widget tree.
/// Supports both live radio and archive playback modes.
library;

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../archive/domain/archive_track.dart';
import '../data/rabe_audio_handler.dart';
import '../domain/player_state.dart';

/// Provides the singleton [RabeAudioHandler].
///
/// Initialized once via [AudioService.init] in [main.dart] and
/// overridden in the root [ProviderScope].
final audioHandlerProvider = Provider<RabeAudioHandler>((ref) {
  // This will be overridden with the real instance at startup.
  throw UnimplementedError(
    'audioHandlerProvider must be overridden with the initialized handler.',
  );
});

/// Streams the domain [PlayerState] to the UI.
final playerStateProvider = StreamProvider<PlayerState>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  return handler.playerStateStream;
});

/// Provides the current [PlayerState] synchronously, defaulting to paused.
final currentPlayerStateProvider = Provider<PlayerState>((ref) {
  return ref.watch(playerStateProvider).value ??
      const PlayerState(status: PlayerStatus.paused);
});

/// Streams the current playback position.
///
/// Useful for archive playback seek bars. For live mode,
/// position is not meaningful.
final playerPositionProvider = StreamProvider<Duration>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  return handler.positionStream;
});

/// Streams the total duration of the current audio.
///
/// Returns [Duration.zero] for live streams.
final playerDurationProvider = StreamProvider<Duration>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  return handler.durationStream.map((d) => d ?? Duration.zero);
});

/// Provides the currently playing archive track based on position.
///
/// Returns null when not in archive mode, no tracks are available,
/// or the current position doesn't fall within any track's time range.
final currentArchiveTrackProvider = Provider<ArchiveTrack?>((ref) {
  final state = ref.watch(currentPlayerStateProvider);
  if (!state.isArchive ||
      state.archiveTracks.isEmpty ||
      state.archiveBroadcastStartedAt == null) {
    return null;
  }
  final position = ref.watch(playerPositionProvider).value ?? Duration.zero;
  for (final track in state.archiveTracks) {
    final offset = track.offsetFrom(state.archiveBroadcastStartedAt!);
    final endOffset = offset + track.duration;
    if (position >= offset && position < endOffset) {
      return track;
    }
  }
  return null;
});
