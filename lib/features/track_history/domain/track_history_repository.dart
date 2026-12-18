/// Track History — Repository interface.
///
/// Defines the contract for fetching recently played tracks.
/// The data layer implements this using the shared archive client.
library;

import '../../archive/domain/archive_track.dart';

/// Repository contract for the live track history feature.
abstract class TrackHistoryRepository {
  /// Fetches the most recently played tracks (newest first).
  ///
  /// Returns up to [count] tracks sorted by start time descending.
  Future<List<ArchiveTrack>> fetchRecentTracks({int count = 20});
}
