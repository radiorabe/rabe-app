/// Playlists — Playlist model.
///
/// Immutable value object representing a user-created playlist
/// that holds [PlaylistTrack] entries.
library;

import 'playlist_track.dart';

/// A named collection of tracks saved by the user.
class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    required this.tracks,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Unique identifier for this playlist.
  ///
  /// Generated as milliseconds since epoch at creation time.
  final String id;

  /// User-chosen display name.
  final String name;

  /// Ordered list of saved tracks.
  final List<PlaylistTrack> tracks;

  /// When the playlist was first created.
  final DateTime createdAt;

  /// When the playlist was last modified.
  final DateTime updatedAt;

  /// Creates a copy with the given fields replaced.
  Playlist copyWith({
    String? id,
    String? name,
    List<PlaylistTrack>? tracks,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Playlist(
      id: id ?? this.id,
      name: name ?? this.name,
      tracks: tracks ?? this.tracks,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Playlist &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(id, name, updatedAt);

  @override
  String toString() =>
      'Playlist(id: $id, name: $name, tracks: ${tracks.length})';
}
