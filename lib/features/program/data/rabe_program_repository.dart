/// Program — Repository implementation.
///
/// Concrete implementation of [ProgramRepository] that fetches
/// the schedule from the LibreTime API and maps DTOs to domain
/// entities.
library;

import 'package:http/http.dart' as http;

import '../domain/broadcast_source.dart';
import '../domain/program_repository.dart';
import '../domain/program_schedule.dart';
import '../domain/show.dart';
import 'live_info_dto.dart';
import 'rabe_libretime_client.dart';

/// Concrete [ProgramRepository] backed by the LibreTime API.
class RabeProgramRepository implements ProgramRepository {
  RabeProgramRepository({http.Client? httpClient})
    : _client = RabeLibretimeClient(httpClient: httpClient);

  final RabeLibretimeClient _client;

  @override
  Future<ProgramSchedule> fetchSchedule() async {
    final response = await _client.fetchLiveInfo();
    return _mapToSchedule(
      response.shows,
      response.sources,
      _stationOffset(response.station.schedulerTime),
    );
  }

  @override
  void dispose() => _client.close();

  // ── Private helpers ────────────────────────

  ProgramSchedule _mapToSchedule(
    ShowsInfo shows,
    SourcesInfo sources,
    Duration offset,
  ) {
    Show map(ShowDto dto) => _mapShow(dto, offset);
    return ProgramSchedule(
      currentShow: shows.current != null ? map(shows.current!) : null,
      previousShows: shows.previous.map(map).toList(),
      nextShows: shows.next.map(map).toList(),
      broadcastSource: BroadcastSource.fromSourcesMap(
        liveDj: sources.liveDj,
        masterDj: sources.masterDj,
        scheduledPlay: sources.scheduledPlay,
      ),
    );
  }

  Show _mapShow(ShowDto dto, Duration offset) {
    return Show(
      id: dto.id,
      instanceId: dto.instanceId,
      name: dto.name,
      starts: _parseDateTime(dto.starts, offset),
      ends: _parseDateTime(dto.ends, offset),
      description: dto.description,
      genre: dto.genre,
      url: dto.url != null && dto.url!.isNotEmpty ? dto.url : null,
      imagePath: dto.imagePath != null && dto.imagePath!.isNotEmpty
          ? dto.imagePath
          : null,
    );
  }

  /// The station's current UTC offset, derived from the server's own
  /// wall clock (`schedulerTime`) so no timezone database is needed.
  ///
  /// Rounded to the hour to absorb response caching and clock drift.
  // ponytail: one offset for the whole schedule, so shows after the next
  // DST switch are an hour off for listeners outside the station's
  // timezone. Use package:timezone if that matters.
  Duration _stationOffset(String schedulerTime) {
    final stationNow = _parseAsUtc(schedulerTime);
    if (stationNow == null) return DateTime.now().timeZoneOffset;
    final minutes = stationNow.difference(DateTime.now().toUtc()).inMinutes;
    return Duration(hours: (minutes / 60).round());
  }

  /// Parses a station-local "YYYY-MM-DD HH:MM:SS" string into the
  /// matching instant, expressed in the device's timezone.
  DateTime _parseDateTime(String dateTimeStr, Duration offset) {
    return _parseAsUtc(dateTimeStr)?.subtract(offset).toLocal() ??
        DateTime.now();
  }

  DateTime? _parseAsUtc(String dateTimeStr) =>
      DateTime.tryParse('${dateTimeStr.replaceFirst(' ', 'T')}Z');
}
