/// Track History — Repository implementation.
///
/// Implements [TrackHistoryRepository] using the shared RAAR API
/// client from the core networking layer.
library;

import '../../../core/networking/rabe_archive_client.dart';
import '../../archive/domain/archive_track.dart';
import '../domain/track_history_repository.dart';

/// Implementation of [TrackHistoryRepository] backed by the RAAR API.
class RabeTrackHistoryRepository implements TrackHistoryRepository {
  RabeTrackHistoryRepository({required this._client});

  final RabeArchiveClient _client;

  @override
  Future<List<ArchiveTrack>> fetchRecentTracks({int count = 20}) async {
    return _client.fetchRecentTracks(count: count);
  }
}
