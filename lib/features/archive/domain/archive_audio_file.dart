/// Archive — Audio file domain model.
///
/// Represents an audio file available for playback from the
/// RAAR archive.
library;

/// An audio file from the RAAR archive.
///
/// Each broadcast may have multiple audio files in different
/// quality levels (bitrate / codec).
class ArchiveAudioFile {
  const ArchiveAudioFile({
    required this.id,
    required this.codec,
    required this.bitrate,
    required this.channels,
    required this.playbackFormat,
    required this.playUrl,
  });

  /// Unique identifier from the RAAR API.
  final int id;

  /// Audio codec (e.g. "mp3").
  final String codec;

  /// Bitrate in kbps (e.g. 320, 192, 96).
  final int bitrate;

  /// Number of audio channels (1 = mono, 2 = stereo).
  final int channels;

  /// Playback format name (e.g. "high", "mid", "low").
  final String playbackFormat;

  /// Full URL to stream/play this audio file.
  final String playUrl;

  /// Human-readable quality label.
  String get qualityLabel => '$bitrate kbps ($playbackFormat)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ArchiveAudioFile &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'ArchiveAudioFile(id: $id, $codec $bitrate kbps)';
}
