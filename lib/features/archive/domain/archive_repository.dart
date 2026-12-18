/// Archive — Repository interface.
///
/// Defines the contract for fetching archive data.
/// The data layer implements this with the RAAR API.
library;

import '../domain/archive_audio_file.dart';
import '../domain/archive_broadcast.dart';
import '../domain/archive_track.dart';

/// Repository contract for the RAAR archive feature.
abstract class ArchiveRepository {
  /// Fetches all broadcasts for the given [date].
  ///
  /// Returns broadcasts sorted chronologically by start time.
  Future<List<ArchiveBroadcast>> fetchBroadcasts(DateTime date);

  /// Fetches available audio files for a broadcast.
  ///
  /// Returns files sorted by quality (highest bitrate first).
  Future<List<ArchiveAudioFile>> fetchAudioFiles(int broadcastId);

  /// Fetches all broadcasts belonging to the show with [showId].
  Future<List<ArchiveBroadcast>> fetchShowBroadcasts(
    int showId, {
    int page = 1,
    int pageSize = 50,
  });

  /// Fetches the track list (playlist) for a given [broadcastId].
  Future<List<ArchiveTrack>> fetchBroadcastTracks(int broadcastId);

  /// Disposes resources.
  void dispose();
}
