/// Playlists — SQLite persistence.
///
/// Stores playlists and tracks in a local SQLite database using
/// [sqflite]. Uses two normalized tables:
///
///   playlists (id, name, created_at, updated_at)
///   playlist_tracks (id, playlist_id, title, artist, added_at, position)
///
/// The `position` column preserves insertion order so tracks
/// appear in the sequence the user added them.
library;

import 'package:sqflite/sqflite.dart';

import '../domain/playlist.dart';
import '../domain/playlist_repository.dart';
import '../domain/playlist_track.dart';

/// Database file name.
const _dbName = 'rabe_playlists.db';

/// Current schema version — increment when migrating.
const _dbVersion = 2;

/// [PlaylistRepository] implementation backed by SQLite.
class SqlitePlaylistRepository implements PlaylistRepository {
  SqlitePlaylistRepository();

  Database? _db;

  /// Lazily opens (and creates) the database.
  Future<Database> get _database async {
    if (_db != null) return _db!;
    _db = await openDatabase(
      // sqflite resolves the correct platform-specific directory.
      '${await getDatabasesPath()}/$_dbName',
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _db!;
  }

  /// Schema creation.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE playlists (
        id         TEXT PRIMARY KEY,
        name       TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE playlist_tracks (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        playlist_id TEXT    NOT NULL,
        title       TEXT    NOT NULL,
        artist      TEXT    NOT NULL,
        added_at    TEXT    NOT NULL,
        show_name   TEXT,
        position    INTEGER NOT NULL,
        FOREIGN KEY (playlist_id) REFERENCES playlists (id)
          ON DELETE CASCADE
      )
    ''');

    // Index for fast track lookups by playlist.
    await db.execute('''
      CREATE INDEX idx_tracks_playlist
        ON playlist_tracks (playlist_id, position)
    ''');
  }

  /// Schema migration.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // v2: add show_name column to playlist_tracks.
      await db.execute('ALTER TABLE playlist_tracks ADD COLUMN show_name TEXT');
    }
  }

  /// Releases the database connection.
  Future<void> dispose() async {
    await _db?.close();
    _db = null;
  }

  // ── Helpers ───────────────────────────────

  /// Loads tracks for a given playlist, ordered by position.
  Future<List<PlaylistTrack>> _loadTracks(
    Database db,
    String playlistId,
  ) async {
    final rows = await db.query(
      'playlist_tracks',
      where: 'playlist_id = ?',
      whereArgs: [playlistId],
      orderBy: 'position ASC',
    );

    return rows.map((r) {
      return PlaylistTrack(
        title: r['title']! as String,
        artist: r['artist']! as String,
        addedAt: DateTime.parse(r['added_at']! as String),
        showName: r['show_name'] as String?,
      );
    }).toList();
  }

  /// Builds a [Playlist] from a row map, including its tracks.
  Future<Playlist> _rowToPlaylist(Database db, Map<String, Object?> row) async {
    final id = row['id']! as String;
    final tracks = await _loadTracks(db, id);

    return Playlist(
      id: id,
      name: row['name']! as String,
      tracks: tracks,
      createdAt: DateTime.parse(row['created_at']! as String),
      updatedAt: DateTime.parse(row['updated_at']! as String),
    );
  }

  // ── PlaylistRepository implementation ─────

  @override
  Future<List<Playlist>> getAll() async {
    final db = await _database;
    final rows = await db.query('playlists', orderBy: 'created_at DESC');

    final playlists = <Playlist>[];
    for (final row in rows) {
      playlists.add(await _rowToPlaylist(db, row));
    }
    return playlists;
  }

  @override
  Future<Playlist?> getById(String id) async {
    final db = await _database;
    final rows = await db.query(
      'playlists',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) return null;
    return _rowToPlaylist(db, rows.first);
  }

  @override
  Future<Playlist> create(String name) async {
    final db = await _database;
    final now = DateTime.now();
    final id = now.millisecondsSinceEpoch.toString();

    await db.insert('playlists', {
      'id': id,
      'name': name,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    });

    return Playlist(
      id: id,
      name: name,
      tracks: const [],
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  Future<Playlist> rename(String id, String newName) async {
    final db = await _database;
    final now = DateTime.now();

    final count = await db.update(
      'playlists',
      {'name': newName, 'updated_at': now.toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );

    if (count == 0) throw StateError('Playlist $id not found');

    final playlist = await getById(id);
    return playlist!;
  }

  @override
  Future<void> delete(String id) async {
    final db = await _database;

    // Delete tracks first, then the playlist.
    await db.transaction((txn) async {
      await txn.delete(
        'playlist_tracks',
        where: 'playlist_id = ?',
        whereArgs: [id],
      );
      await txn.delete('playlists', where: 'id = ?', whereArgs: [id]);
    });
  }

  @override
  Future<Playlist> addTrack(String playlistId, PlaylistTrack track) async {
    final db = await _database;
    final now = DateTime.now();

    await db.transaction((txn) async {
      // Determine the next position value.
      final result = await txn.rawQuery(
        'SELECT COALESCE(MAX(position), -1) + 1 AS next_pos '
        'FROM playlist_tracks WHERE playlist_id = ?',
        [playlistId],
      );
      final nextPos = result.first['next_pos']! as int;

      await txn.insert('playlist_tracks', {
        'playlist_id': playlistId,
        'title': track.title,
        'artist': track.artist,
        'added_at': track.addedAt.toIso8601String(),
        'show_name': track.showName,
        'position': nextPos,
      });

      // Touch the playlist's updated_at.
      await txn.update(
        'playlists',
        {'updated_at': now.toIso8601String()},
        where: 'id = ?',
        whereArgs: [playlistId],
      );
    });

    final playlist = await getById(playlistId);
    if (playlist == null) throw StateError('Playlist $playlistId not found');
    return playlist;
  }

  @override
  Future<Playlist> removeTrack(String playlistId, int trackIndex) async {
    final db = await _database;
    final now = DateTime.now();

    await db.transaction((txn) async {
      // Find the track row by its position within this playlist.
      final rows = await txn.query(
        'playlist_tracks',
        where: 'playlist_id = ?',
        whereArgs: [playlistId],
        orderBy: 'position ASC',
      );

      if (trackIndex < 0 || trackIndex >= rows.length) {
        throw RangeError.index(trackIndex, rows, 'trackIndex');
      }

      final trackRowId = rows[trackIndex]['id']! as int;

      // Delete the track.
      await txn.delete(
        'playlist_tracks',
        where: 'id = ?',
        whereArgs: [trackRowId],
      );

      // Re-number remaining positions to stay contiguous.
      final remaining = await txn.query(
        'playlist_tracks',
        where: 'playlist_id = ?',
        whereArgs: [playlistId],
        orderBy: 'position ASC',
      );
      for (var i = 0; i < remaining.length; i++) {
        await txn.update(
          'playlist_tracks',
          {'position': i},
          where: 'id = ?',
          whereArgs: [remaining[i]['id']],
        );
      }

      // Touch the playlist's updated_at.
      await txn.update(
        'playlists',
        {'updated_at': now.toIso8601String()},
        where: 'id = ?',
        whereArgs: [playlistId],
      );
    });

    final playlist = await getById(playlistId);
    if (playlist == null) throw StateError('Playlist $playlistId not found');
    return playlist;
  }
}
