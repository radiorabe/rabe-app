/// Archive — Repository implementation.
///
/// Implements [ArchiveRepository] using the shared RAAR API client
/// from the core networking layer.
library;

import '../../../core/networking/rabe_archive_client.dart';
import '../domain/archive_audio_file.dart';
import '../domain/archive_broadcast.dart';
import '../domain/archive_repository.dart';
import '../domain/archive_track.dart';

/// Implementation of [ArchiveRepository] backed by the RAAR API.
class RabeArchiveRepository implements ArchiveRepository {
  RabeArchiveRepository({required this._client});

  final RabeArchiveClient _client;

  @override
  Future<List<ArchiveBroadcast>> fetchBroadcasts(DateTime date) async {
    return _client.fetchBroadcastsByDate(date);
  }

  @override
  Future<List<ArchiveAudioFile>> fetchAudioFiles(int broadcastId) async {
    return _client.fetchAudioFiles(broadcastId);
  }

  @override
  Future<List<ArchiveBroadcast>> fetchShowBroadcasts(
    int showId, {
    int page = 1,
    int pageSize = 50,
  }) async {
    return _client.fetchShowBroadcasts(showId, page: page, pageSize: pageSize);
  }

  @override
  Future<List<ArchiveTrack>> fetchBroadcastTracks(int broadcastId) async {
    return _client.fetchBroadcastTracks(broadcastId);
  }

  @override
  void dispose() {
    // No-op: the shared client lifecycle is managed by its provider.
  }
}
