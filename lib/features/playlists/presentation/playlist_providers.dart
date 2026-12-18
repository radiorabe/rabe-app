/// Playlists — Riverpod providers.
///
/// Exposes playlist data to the UI layer via Riverpod.
/// Uses an [AsyncNotifier] so the list auto-refreshes after
/// every mutation (create, rename, delete, add/remove track).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sqlite_playlist_repository.dart';
import '../domain/playlist.dart';
import '../domain/playlist_repository.dart';
import '../domain/playlist_track.dart';

/// Provides the [PlaylistRepository] singleton backed by SQLite.
///
/// The repository is created once and disposed when the provider
/// is torn down (which typically means app shutdown).
final playlistRepositoryProvider = Provider<PlaylistRepository>((ref) {
  final repo = SqlitePlaylistRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

/// Manages the full list of playlists and exposes mutation methods.
final playlistsProvider =
    AsyncNotifierProvider<PlaylistsNotifier, List<Playlist>>(
      PlaylistsNotifier.new,
    );

/// Notifier that loads and mutates playlists.
class PlaylistsNotifier extends AsyncNotifier<List<Playlist>> {
  PlaylistRepository get _repo => ref.read(playlistRepositoryProvider);

  @override
  Future<List<Playlist>> build() => _repo.getAll();

  /// Creates a new playlist with the given [name] and returns it.
  Future<Playlist> create(String name) async {
    final playlist = await _repo.create(name);
    // Re-fetch the full list to keep ordering correct.
    state = AsyncData(await _repo.getAll());
    return playlist;
  }

  /// Renames the playlist identified by [id].
  Future<void> rename(String id, String newName) async {
    await _repo.rename(id, newName);
    state = AsyncData(await _repo.getAll());
  }

  /// Deletes the playlist identified by [id].
  Future<void> delete(String id) async {
    await _repo.delete(id);
    state = AsyncData(await _repo.getAll());
  }

  /// Adds a [track] to the playlist identified by [playlistId].
  Future<void> addTrack(String playlistId, PlaylistTrack track) async {
    await _repo.addTrack(playlistId, track);
    state = AsyncData(await _repo.getAll());
  }

  /// Removes the track at [index] from the playlist identified
  /// by [playlistId].
  Future<void> removeTrack(String playlistId, int index) async {
    await _repo.removeTrack(playlistId, index);
    state = AsyncData(await _repo.getAll());
  }
}

/// Provides a single playlist by [id].
///
/// Derived from [playlistsProvider] so it auto-updates on mutation.
final playlistByIdProvider = Provider.family<Playlist?, String>((ref, id) {
  final playlistsAsync = ref.watch(playlistsProvider);
  return playlistsAsync.value?.where((p) => p.id == id).firstOrNull;
});
