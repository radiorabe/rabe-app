/// Core — Shared RAAR Archive API client.
///
/// HTTP client for the RAAR Radio Archive API at archiv.rabe.ch.
/// Uses JSON:API format. Shared across features that need archive
/// data (archive browser, track history, etc.).
///
/// Only accesses public endpoints (no authentication required).
library;

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../features/archive/domain/archive_audio_file.dart';
import '../../features/archive/domain/archive_broadcast.dart';
import '../../features/archive/domain/archive_show.dart';
import '../../features/archive/domain/archive_track.dart';

/// Client for the RAAR Radio Archive API (archiv.rabe.ch/api).
///
/// Provides methods to:
/// - Fetch broadcasts for a given date
/// - Fetch audio files for a given broadcast
/// - Fetch recently played tracks (live track history)
class RabeArchiveClient {
  RabeArchiveClient({http.Client? client}) : _client = client ?? http.Client();

  static const String baseUrl = 'https://archiv.rabe.ch/api';
  static const Duration _timeout = Duration(seconds: 15);

  final http.Client _client;

  /// Fetches all broadcasts for the given [date].
  ///
  /// Returns broadcasts sorted by start time, with their
  /// associated [ArchiveShow] data populated from the
  /// JSON:API `included` section.
  Future<List<ArchiveBroadcast>> fetchBroadcastsByDate(DateTime date) async {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    final url = Uri.parse('$baseUrl/broadcasts/$year/$month/$day');
    final response = await _client
        .get(url, headers: {'Accept': 'application/vnd.api+json'})
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw ArchiveApiException(
        'Failed to fetch broadcasts: ${response.statusCode}',
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final data = json['data'] as List<dynamic>;
    final included = json['included'] as List<dynamic>? ?? [];

    // Build a map of included shows for quick lookup.
    final showsMap = <String, ArchiveShow>{};
    for (final item in included) {
      final map = item as Map<String, dynamic>;
      if (map['type'] == 'shows') {
        final show = _parseShow(map);
        showsMap[map['id'].toString()] = show;
      }
    }

    return data.map((item) {
      final map = item as Map<String, dynamic>;
      return _parseBroadcast(map, showsMap);
    }).toList();
  }

  /// Fetches available audio files for the given [broadcastId].
  ///
  /// Returns files sorted by bitrate (highest first).
  Future<List<ArchiveAudioFile>> fetchAudioFiles(int broadcastId) async {
    final url = Uri.parse('$baseUrl/broadcasts/$broadcastId/audio_files');
    final response = await _client
        .get(url, headers: {'Accept': 'application/vnd.api+json'})
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw ArchiveApiException(
        'Failed to fetch audio files: ${response.statusCode}',
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final data = json['data'] as List<dynamic>;

    final files = data.map((item) {
      final map = item as Map<String, dynamic>;
      return _parseAudioFile(map);
    }).toList();

    // Sort by bitrate descending (best quality first).
    files.sort((a, b) => b.bitrate.compareTo(a.bitrate));
    return files;
  }

  /// Fetches all broadcasts for a given [showId].
  ///
  /// Calls `/api/shows/{showId}/broadcasts` and returns broadcasts
  /// sorted by date (newest first), with pagination support.
  Future<List<ArchiveBroadcast>> fetchShowBroadcasts(
    int showId, {
    int page = 1,
    int pageSize = 50,
  }) async {
    final url = Uri.parse(
      '$baseUrl/shows/$showId/broadcasts'
      '?page%5Bnumber%5D=$page&page%5Bsize%5D=$pageSize',
    );
    final response = await _client
        .get(url, headers: {'Accept': 'application/vnd.api+json'})
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw ArchiveApiException(
        'Failed to fetch show broadcasts: ${response.statusCode}',
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final data = json['data'] as List<dynamic>;
    final included = json['included'] as List<dynamic>? ?? [];

    final showsMap = <String, ArchiveShow>{};
    for (final item in included) {
      final map = item as Map<String, dynamic>;
      if (map['type'] == 'shows') {
        final show = _parseShow(map);
        showsMap[map['id'].toString()] = show;
      }
    }

    return data.map((item) {
      final map = item as Map<String, dynamic>;
      return _parseBroadcast(map, showsMap);
    }).toList();
  }

  /// Fetches tracks (playlist) for a given [broadcastId].
  ///
  /// Calls `/api/tracks?broadcast_id={broadcastId}` and returns
  /// tracks sorted by start time.
  Future<List<ArchiveTrack>> fetchBroadcastTracks(int broadcastId) async {
    final url = Uri.parse(
      '$baseUrl/tracks'
      '?broadcast_id=$broadcastId&sort=started_at&page%5Bsize%5D=500',
    );
    final response = await _client
        .get(url, headers: {'Accept': 'application/vnd.api+json'})
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw ArchiveApiException(
        'Failed to fetch tracks: ${response.statusCode}',
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final data = json['data'] as List<dynamic>;

    return data.map((item) {
      final map = item as Map<String, dynamic>;
      return _parseTrack(map);
    }).toList();
  }

  /// Fetches the most recently played tracks across all broadcasts.
  ///
  /// Calls `/api/tracks?sort=-started_at&page[size]={count}` and
  /// returns tracks sorted newest-first. Used for the live track
  /// history feature and the full history browser.
  ///
  /// [page] is 1-based; defaults to 1 (the most recent page).
  Future<List<ArchiveTrack>> fetchRecentTracks({
    int count = 20,
    int page = 1,
  }) async {
    final url = Uri.parse(
      '$baseUrl/tracks?sort=-started_at'
      '&page%5Bsize%5D=$count'
      '&page%5Bnumber%5D=$page',
    );
    final response = await _client
        .get(url, headers: {'Accept': 'application/vnd.api+json'})
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw ArchiveApiException(
        'Failed to fetch recent tracks: ${response.statusCode}',
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final data = json['data'] as List<dynamic>;

    return data.map((item) {
      final map = item as Map<String, dynamic>;
      return _parseTrack(map);
    }).toList();
  }

  // ── Parsing helpers ─────────────────────────

  /// Extracts a [DateTime] from a RAAR archive audio file URL.
  ///
  /// Archive play URLs follow this pattern (per the Swagger spec):
  /// `/audio_files/{year}/{month}/{day}/{hour}{minute}{second}_{playback_format}.{format}`
  ///
  /// Example: `https://archiv.rabe.ch/api/audio_files/2024/01/15/080000_best.mp3`
  /// → `DateTime(2024, 1, 15, 8, 0, 0)`
  ///
  /// Returns `null` if the URL doesn't match the expected pattern.
  static DateTime? extractDateTimeFromAudioUrl(String url) {
    // Match /audio_files/YYYY/MM/DD/HHmmSS_
    final match = RegExp(
      r'/audio_files/(\d{4})/(\d{2})/(\d{2})/(\d{2})(\d{2})(\d{2})_',
    ).firstMatch(url);
    if (match == null) return null;
    return DateTime.utc(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
      int.parse(match.group(4)!),
      int.parse(match.group(5)!),
      int.parse(match.group(6)!),
    );
  }

  /// Fetches the broadcast that was airing at the time embedded in
  /// the given archive audio [url].
  ///
  /// Uses the date/time from the URL to call
  /// `GET /broadcasts/{year}/{month}/{day}/{hour}{minute}{second}`
  /// which returns broadcasts at that time span (with show data).
  ///
  /// Returns the first matching broadcast, or `null` on failure.
  Future<ArchiveBroadcast?> fetchBroadcastForAudioUrl(String url) async {
    final dt = extractDateTimeFromAudioUrl(url);
    if (dt == null) return null;

    try {
      final year = dt.year.toString();
      final month = dt.month.toString().padLeft(2, '0');
      final day = dt.day.toString().padLeft(2, '0');
      final hour = dt.hour.toString().padLeft(2, '0');
      final minute = dt.minute.toString().padLeft(2, '0');
      final second = dt.second.toString().padLeft(2, '0');

      final apiUrl = Uri.parse(
        '$baseUrl/broadcasts/$year/$month/$day/$hour$minute$second',
      );
      final response = await _client
          .get(apiUrl, headers: {'Accept': 'application/vnd.api+json'})
          .timeout(_timeout);

      if (response.statusCode != 200) return null;

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final data = json['data'] as List<dynamic>;
      if (data.isEmpty) return null;

      final included = json['included'] as List<dynamic>? ?? [];

      // Build shows map from included resources.
      final showsMap = <String, ArchiveShow>{};
      for (final item in included) {
        final map = item as Map<String, dynamic>;
        if (map['type'] == 'shows') {
          showsMap[map['id'].toString()] = _parseShow(map);
        }
      }

      // Return the first broadcast at this time.
      final bcData = data.first as Map<String, dynamic>;
      return _parseBroadcast(bcData, showsMap);
    } catch (_) {
      return null;
    }
  }

  ArchiveShow _parseShow(Map<String, dynamic> json) {
    final attrs = json['attributes'] as Map<String, dynamic>;
    return ArchiveShow(
      id: int.parse(json['id'].toString()),
      name: attrs['name'] as String? ?? '',
      details: attrs['details'] as String?,
      audioAccess: attrs['audio_access'] as bool? ?? false,
    );
  }

  ArchiveBroadcast _parseBroadcast(
    Map<String, dynamic> json,
    Map<String, ArchiveShow> showsMap,
  ) {
    final attrs = json['attributes'] as Map<String, dynamic>;
    final relationships = json['relationships'] as Map<String, dynamic>? ?? {};
    final showData = relationships['show'] as Map<String, dynamic>?;
    final showRef = showData?['data'] as Map<String, dynamic>?;
    final showId = showRef?['id']?.toString() ?? '';

    final show =
        showsMap[showId] ??
        ArchiveShow(
          id: int.tryParse(showId) ?? 0,
          name: attrs['label'] as String? ?? '',
          audioAccess: false,
        );

    return ArchiveBroadcast(
      id: int.parse(json['id'].toString()),
      label: attrs['label'] as String? ?? '',
      startedAt: DateTime.parse(attrs['started_at'] as String),
      finishedAt: DateTime.parse(attrs['finished_at'] as String),
      people: attrs['people'] as String?,
      details: attrs['details'] as String?,
      audioAccess: attrs['audio_access'] as bool? ?? false,
      show: show,
    );
  }

  ArchiveAudioFile _parseAudioFile(Map<String, dynamic> json) {
    final attrs = json['attributes'] as Map<String, dynamic>;
    final links = json['links'] as Map<String, dynamic>? ?? {};

    // Build the full play URL from the relative path.
    final playPath = links['play'] as String? ?? links['self'] as String? ?? '';
    final playUrl = playPath.startsWith('http')
        ? playPath
        : 'https://archiv.rabe.ch$playPath';

    return ArchiveAudioFile(
      id: int.parse(json['id'].toString()),
      codec: attrs['codec'] as String? ?? 'mp3',
      bitrate: attrs['bitrate'] as int? ?? 0,
      channels: attrs['channels'] as int? ?? 2,
      playbackFormat: attrs['playback_format'] as String? ?? '',
      playUrl: playUrl,
    );
  }

  ArchiveTrack _parseTrack(Map<String, dynamic> json, {String? showName}) {
    final attrs = json['attributes'] as Map<String, dynamic>;
    return ArchiveTrack(
      id: int.parse(json['id'].toString()),
      title: attrs['title'] as String? ?? '',
      artist: attrs['artist'] as String? ?? '',
      startedAt: DateTime.parse(attrs['started_at'] as String),
      finishedAt: DateTime.parse(attrs['finished_at'] as String),
      showName: showName,
    );
  }

  /// Clean up resources.
  void dispose() {
    _client.close();
  }
}

/// Exception thrown when the RAAR API returns an error.
class ArchiveApiException implements Exception {
  const ArchiveApiException(this.message);

  final String message;

  @override
  String toString() => 'ArchiveApiException: $message';
}
