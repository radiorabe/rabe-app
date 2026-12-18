/// Playlists — Track model.
///
/// Immutable value object representing a single track saved
/// in a user playlist. Captures the title, artist, and the
/// moment the user added it.
library;

/// A track that was saved to a playlist by the user.
class PlaylistTrack {
  const PlaylistTrack({
    required this.title,
    required this.artist,
    required this.addedAt,
    this.showName,
  });

  /// Track title as reported by the now-playing endpoint.
  final String title;

  /// Artist name as reported by the now-playing endpoint.
  final String artist;

  /// When the user saved this track to the playlist.
  final DateTime addedAt;

  /// The show that was airing when the track was saved (e.g. "Klangbecken").
  final String? showName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlaylistTrack &&
          runtimeType == other.runtimeType &&
          title == other.title &&
          artist == other.artist &&
          addedAt == other.addedAt &&
          showName == other.showName;

  @override
  int get hashCode => Object.hash(title, artist, addedAt, showName);

  @override
  String toString() =>
      'PlaylistTrack(title: $title, artist: $artist, show: $showName, '
      'addedAt: $addedAt)';
}
