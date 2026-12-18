/// Now Playing — Repository interface.
///
/// Defines the contract for fetching "now playing" metadata.
/// The data layer implements this; the domain layer depends on it.
library;

import '../domain/now_playing.dart';

/// Abstract repository for Now Playing data.
///
/// Implementations should poll the RaBe metadata source
/// and cache the last known value for offline resilience.
abstract class NowPlayingRepository {
  /// A stream of [NowPlaying] updates, polled at ~15 s intervals.
  Stream<NowPlaying> get nowPlayingStream;

  /// The last successfully fetched value (cached for offline use).
  NowPlaying get lastKnown;

  /// Force an immediate refresh.
  Future<NowPlaying> refresh();

  /// Clean up resources.
  void dispose();
}
