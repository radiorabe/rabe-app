/// Archive — Track domain model.
///
/// Represents a single track played during a broadcast,
/// as returned by the RAAR tracks API.
library;

/// A track played during a broadcast.
class ArchiveTrack {
  const ArchiveTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.startedAt,
    required this.finishedAt,
    this.showName,
  });

  final int id;

  /// Track title (e.g. "The Hustle").
  final String title;

  /// Artist name (e.g. "Sean Haefeli").
  final String artist;

  /// When the track started playing during the broadcast.
  final DateTime startedAt;

  /// When the track finished playing during the broadcast.
  final DateTime finishedAt;

  /// Name of the show that played this track (if available).
  final String? showName;

  /// Duration of this track.
  Duration get duration => finishedAt.difference(startedAt);

  /// Calculates the offset into the broadcast audio file where
  /// this track starts, relative to [broadcastStartedAt].
  Duration offsetFrom(DateTime broadcastStartedAt) {
    return startedAt.difference(broadcastStartedAt);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ArchiveTrack &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'ArchiveTrack(id: $id, "$title" by $artist)';
}
