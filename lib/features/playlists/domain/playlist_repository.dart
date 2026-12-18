/// Playlists — Repository interface.
///
/// Abstract contract for playlist persistence.
/// The domain layer depends only on this interface, never on
/// the concrete storage mechanism.
library;

import 'playlist.dart';
import 'playlist_track.dart';

/// Repository for managing user-created playlists.
abstract class PlaylistRepository {
  /// Returns all playlists, ordered by most recently updated.
  Future<List<Playlist>> getAll();

  /// Returns a single playlist by [id], or `null` if not found.
  Future<Playlist?> getById(String id);

  /// Creates a new playlist with the given [name].
  ///
  /// Returns the newly created [Playlist].
  Future<Playlist> create(String name);

  /// Renames the playlist identified by [id].
  Future<Playlist> rename(String id, String newName);

  /// Deletes the playlist identified by [id].
  Future<void> delete(String id);

  /// Adds a [track] to the playlist identified by [playlistId].
  ///
  /// Returns the updated [Playlist].
  Future<Playlist> addTrack(String playlistId, PlaylistTrack track);

  /// Removes the track at [index] from the playlist identified by [playlistId].
  ///
  /// Returns the updated [Playlist].
  Future<Playlist> removeTrack(String playlistId, int index);
}
