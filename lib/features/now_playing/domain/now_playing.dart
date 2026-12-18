/// Now Playing — Domain model.
///
/// Platform-agnostic representation of the currently playing
/// content on RaBe radio, sourced from the songticker API.
library;

/// Immutable value object for "now playing" metadata.
class NowPlaying {
  const NowPlaying({
    required this.title,
    this.artist,
    this.show,
    this.showUrl,
    this.trackStartTime,
    this.trackEndTime,
    this.showStartTime,
    this.showEndTime,
  });

  /// Track or segment title.
  final String title;

  /// Artist name, if available.
  final String? artist;

  /// Show / programme name, if available.
  final String? show;

  /// Link to the show page on rabe.ch, if available.
  final String? showUrl;

  /// When the current track started playing.
  final DateTime? trackStartTime;

  /// When the current track is expected to end.
  final DateTime? trackEndTime;

  /// When the current show started.
  final DateTime? showStartTime;

  /// When the current show is expected to end.
  final DateTime? showEndTime;

  /// A sensible display subtitle: artist or show or null.
  String? get subtitle => artist ?? show;

  /// Fallback instance when metadata is unavailable.
  static const NowPlaying empty = NowPlaying(title: '');

  bool get isEmpty => title.isEmpty;
  bool get isNotEmpty => title.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NowPlaying &&
          runtimeType == other.runtimeType &&
          title == other.title &&
          artist == other.artist &&
          show == other.show &&
          showUrl == other.showUrl &&
          trackStartTime == other.trackStartTime &&
          trackEndTime == other.trackEndTime &&
          showStartTime == other.showStartTime &&
          showEndTime == other.showEndTime;

  @override
  int get hashCode => Object.hash(
    title,
    artist,
    show,
    showUrl,
    trackStartTime,
    trackEndTime,
    showStartTime,
    showEndTime,
  );

  @override
  String toString() =>
      'NowPlaying(title: $title, artist: $artist, show: $show)';
}
