/// History — Repository interface.
///
/// Defines the contract for browsing the full track history
/// from the RAAR archive API. Supports pagination for browsing
/// past tracks beyond the recent 20.
library;

import '../../archive/domain/archive_track.dart';

/// Repository contract for the full track history feature.
abstract class HistoryRepository {
  /// Fetches a page of tracks from the archive, sorted newest-first.
  ///
  /// [page] is 1-based. Returns up to [pageSize] tracks per page.
  Future<List<ArchiveTrack>> fetchTracks({int page = 1, int pageSize = 50});
}
