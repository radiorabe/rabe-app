/// Archive — Broadcast domain model.
///
/// Represents a single broadcast (one aired instance of a show)
/// from the RAAR archive.
library;

import 'archive_audio_file.dart';
import 'archive_show.dart';

/// A single broadcast instance from the RAAR archive.
///
/// Each broadcast is one airing of a [show] at a specific date/time.
/// Some broadcasts have [audioAccess] allowing playback of archived
/// audio files.
class ArchiveBroadcast {
  const ArchiveBroadcast({
    required this.id,
    required this.label,
    required this.startedAt,
    required this.finishedAt,
    this.people,
    this.details,
    required this.audioAccess,
    required this.show,
    this.audioFiles = const [],
  });

  /// Unique identifier from the RAAR API.
  final int id;

  /// Display label (typically the show name for this instance).
  final String label;

  /// When the broadcast started.
  final DateTime startedAt;

  /// When the broadcast ended.
  final DateTime finishedAt;

  /// People involved in the broadcast (comma-separated).
  final String? people;

  /// Optional description / show notes (may contain HTML).
  final String? details;

  /// Whether audio files are available for public listening.
  final bool audioAccess;

  /// The parent show this broadcast belongs to.
  final ArchiveShow show;

  /// Audio files available for playback (populated separately).
  final List<ArchiveAudioFile> audioFiles;

  /// Duration of the broadcast.
  Duration get duration => finishedAt.difference(startedAt);

  /// Formatted time range, e.g. "08:00 – 11:00".
  String get timeRange {
    String pad(int n) => n.toString().padLeft(2, '0');
    return '${pad(startedAt.hour)}:${pad(startedAt.minute)}'
        ' – '
        '${pad(finishedAt.hour)}:${pad(finishedAt.minute)}';
  }

  /// Whether this broadcast has details/show notes.
  bool get hasDetails => details != null && details!.isNotEmpty;

  /// Creates a copy with audio files populated.
  ArchiveBroadcast copyWithAudioFiles(List<ArchiveAudioFile> files) {
    return ArchiveBroadcast(
      id: id,
      label: label,
      startedAt: startedAt,
      finishedAt: finishedAt,
      people: people,
      details: details,
      audioAccess: audioAccess,
      show: show,
      audioFiles: files,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ArchiveBroadcast &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'ArchiveBroadcast(id: $id, label: $label)';
}
