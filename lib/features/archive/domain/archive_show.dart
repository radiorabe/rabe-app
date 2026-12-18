/// Archive — Show domain model.
///
/// Represents a show (series) from the RAAR archive.
/// A show contains multiple [ArchiveBroadcast] instances.
library;

/// An archived show (series) from the RAAR API.
///
/// Shows are recurring program series (e.g. "RaBe-Info").
/// Each show has multiple broadcast instances over time.
class ArchiveShow {
  const ArchiveShow({
    required this.id,
    required this.name,
    this.details,
    required this.audioAccess,
  });

  /// Unique identifier from the RAAR API.
  final int id;

  /// Display name of the show.
  final String name;

  /// Optional HTML description of the show.
  final String? details;

  /// Whether audio files are publicly accessible for this show.
  final bool audioAccess;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ArchiveShow &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'ArchiveShow(id: $id, name: $name)';
}
