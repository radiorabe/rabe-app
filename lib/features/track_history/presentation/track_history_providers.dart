/// Track History — Riverpod providers.
///
/// Manages the live track history state. The list refreshes
/// automatically when the now-playing track changes (i.e. when
/// a song ends and a new one begins).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/networking/archive_client_provider.dart';
import '../../archive/domain/archive_track.dart';
import '../../now_playing/presentation/now_playing_providers.dart';
import '../data/rabe_track_history_repository.dart';
import '../domain/track_history_repository.dart';

/// Provides the [TrackHistoryRepository] singleton.
///
/// Uses the shared [RabeArchiveClient] from [archiveClientProvider].
final trackHistoryRepositoryProvider = Provider<TrackHistoryRepository>((ref) {
  final client = ref.watch(archiveClientProvider);
  return RabeTrackHistoryRepository(client: client);
});

/// Fetches the 20 most recently played tracks.
///
/// Automatically refetches whenever [nowPlayingStreamProvider]
/// emits a new value (i.e. when the current song changes),
/// keeping the history list up to date.
final recentTracksProvider = FutureProvider<List<ArchiveTrack>>((ref) async {
  // Watch the now-playing stream so we refetch when a song changes.
  ref.watch(nowPlayingStreamProvider);

  final repo = ref.watch(trackHistoryRepositoryProvider);
  return repo.fetchRecentTracks();
});
