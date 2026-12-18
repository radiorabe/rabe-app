/// Program — Data model for LibreTime live-info-v2 API response.
///
/// Typed representation of the JSON returned by:
///   https://songticker.rabe.ch/libretime/live-info-v2.json
///
/// Only the `shows` section is used for the program schedule.
/// The `station` and `tracks` sections are available for future use.
library;

/// Top-level response from the live-info-v2 API.
class LiveInfoResponse {
  const LiveInfoResponse({
    required this.station,
    required this.shows,
    required this.sources,
  });

  final StationInfo station;
  final ShowsInfo shows;
  final SourcesInfo sources;

  factory LiveInfoResponse.fromJson(Map<String, dynamic> json) {
    return LiveInfoResponse(
      station: StationInfo.fromJson(json['station'] as Map<String, dynamic>),
      shows: ShowsInfo.fromJson(json['shows'] as Map<String, dynamic>),
      sources: SourcesInfo.fromJson(
        json['sources'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

/// The `sources` section indicating which audio source is active.
///
/// Each field is either "on" or "off".
class SourcesInfo {
  const SourcesInfo({
    required this.liveDj,
    required this.masterDj,
    required this.scheduledPlay,
  });

  final String liveDj;
  final String masterDj;
  final String scheduledPlay;

  factory SourcesInfo.fromJson(Map<String, dynamic> json) {
    return SourcesInfo(
      liveDj: json['livedj'] as String? ?? 'off',
      masterDj: json['masterdj'] as String? ?? 'off',
      scheduledPlay: json['scheduledplay'] as String? ?? 'off',
    );
  }
}

/// Station metadata from the API.
class StationInfo {
  const StationInfo({
    required this.env,
    required this.schedulerTime,
    required this.timezone,
  });

  final String env;
  final String schedulerTime;
  final String timezone;

  factory StationInfo.fromJson(Map<String, dynamic> json) {
    return StationInfo(
      env: json['env'] as String? ?? '',
      schedulerTime: json['schedulerTime'] as String? ?? '',
      timezone: json['timezone'] as String? ?? 'Europe/Zurich',
    );
  }
}

/// The `shows` section containing previous, current, and next shows.
class ShowsInfo {
  const ShowsInfo({
    required this.previous,
    required this.current,
    required this.next,
  });

  final List<ShowDto> previous;
  final ShowDto? current;
  final List<ShowDto> next;

  factory ShowsInfo.fromJson(Map<String, dynamic> json) {
    return ShowsInfo(
      previous: _parseShowList(json['previous']),
      current: json['current'] != null
          ? ShowDto.fromJson(json['current'] as Map<String, dynamic>)
          : null,
      next: _parseShowList(json['next']),
    );
  }

  static List<ShowDto> _parseShowList(dynamic data) {
    if (data == null || data is! List) return [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(ShowDto.fromJson)
        .toList();
  }
}

/// Data transfer object for a single show from the API.
///
/// Maps directly to the JSON structure; the repository layer
/// converts these to domain [Show] entities.
class ShowDto {
  const ShowDto({
    required this.id,
    required this.instanceId,
    required this.name,
    required this.starts,
    required this.ends,
    this.description = '',
    this.genre = '',
    this.url,
    this.imagePath,
    this.record = 0,
  });

  final int id;
  final int instanceId;
  final String name;
  final String starts;
  final String ends;
  final String description;
  final String genre;
  final String? url;
  final String? imagePath;
  final int record;

  factory ShowDto.fromJson(Map<String, dynamic> json) {
    return ShowDto(
      id: json['id'] as int? ?? 0,
      instanceId: json['instance_id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      starts: json['starts'] as String? ?? '',
      ends: json['ends'] as String? ?? '',
      description: json['description'] as String? ?? '',
      genre: json['genre'] as String? ?? '',
      url: json['url'] as String?,
      imagePath: json['image_path'] as String?,
      record: json['record'] as int? ?? 0,
    );
  }
}
