/// History — Repository implementation.
///
/// Implements [HistoryRepository] using the shared RAAR archive
/// API client. Fetches paginated track history from the
/// `/tracks` endpoint sorted by `started_at` descending.
///
/// Since the `/tracks` endpoint does not include broadcast/show
/// data, we resolve show names by fetching broadcasts for the
/// relevant dates and matching tracks to broadcasts by time
/// overlap.
library;

import '../../../core/networking/rabe_archive_client.dart';
import '../../archive/domain/archive_broadcast.dart';
import '../../archive/domain/archive_track.dart';
import '../domain/history_repository.dart';

/// Implementation of [HistoryRepository] backed by the RAAR API.
class RabeHistoryRepository implements HistoryRepository {
  RabeHistoryRepository({required this._client});

  final RabeArchiveClient _client;

  @override
  Future<List<ArchiveTrack>> fetchTracks({
    int page = 1,
    int pageSize = 50,
  }) async {
    // 1. Fetch the tracks page.
    final tracks = await _client.fetchRecentTracks(count: pageSize, page: page);
    if (tracks.isEmpty) return tracks;

    // 2. Collect unique dates from the tracks.
    final uniqueDates = <String, DateTime>{};
    for (final track in tracks) {
      final local = track.startedAt.toLocal();
      final key =
          '${local.year}-${local.month.toString().padLeft(2, '0')}'
          '-${local.day.toString().padLeft(2, '0')}';
      uniqueDates.putIfAbsent(key, () => local);
    }

    // 3. Fetch broadcasts for all unique dates in parallel.
    final broadcastFutures = uniqueDates.values.map(
      (date) => _client
          .fetchBroadcastsByDate(date)
          .catchError((_) => <ArchiveBroadcast>[]),
    );
    final broadcastLists = await Future.wait(broadcastFutures);
    final allBroadcasts = broadcastLists.expand((list) => list).toList();

    // 4. Match each track to a broadcast by time overlap to get
    //    the show name.
    return tracks.map((track) {
      final showName = _findShowName(track, allBroadcasts);
      if (showName != null) {
        return ArchiveTrack(
          id: track.id,
          title: track.title,
          artist: track.artist,
          startedAt: track.startedAt,
          finishedAt: track.finishedAt,
          showName: showName,
        );
      }
      return track;
    }).toList();
  }

  /// Finds the show name for a track by checking which broadcast
  /// was airing when the track started.
  String? _findShowName(ArchiveTrack track, List<ArchiveBroadcast> broadcasts) {
    for (final broadcast in broadcasts) {
      if (!track.startedAt.isBefore(broadcast.startedAt) &&
          track.startedAt.isBefore(broadcast.finishedAt)) {
        final name = broadcast.show.name;
        return name.isNotEmpty ? name : null;
      }
    }
    return null;
  }
}
