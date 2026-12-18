/// Program — Domain model for a scheduled show.
///
/// Platform-agnostic representation of a broadcast show from
/// the LibreTime schedule API.
library;

/// Immutable value object for a scheduled show.
class Show {
  const Show({
    required this.id,
    required this.instanceId,
    required this.name,
    required this.starts,
    required this.ends,
    this.description = '',
    this.genre = '',
    this.url,
    this.imagePath,
  });

  /// Unique show identifier (recurring show definition).
  final int id;

  /// Unique identifier for this particular instance/broadcast.
  final int instanceId;

  /// The display name of the show.
  final String name;

  /// Optional description.
  final String description;

  /// Optional genre tag.
  final String genre;

  /// Link to the show page on rabe.ch, if available.
  final String? url;

  /// Path to the show image, if available.
  final String? imagePath;

  /// When this show instance starts (UTC from API, converted to local).
  final DateTime starts;

  /// When this show instance ends (UTC from API, converted to local).
  final DateTime ends;

  /// Duration of the show.
  Duration get duration => ends.difference(starts);

  /// Whether the show is currently on air.
  bool get isOnAir {
    final now = DateTime.now();
    return now.isAfter(starts) && now.isBefore(ends);
  }

  /// Whether this show has a valid URL to open.
  bool get hasUrl => url != null && url!.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Show &&
          runtimeType == other.runtimeType &&
          instanceId == other.instanceId;

  @override
  int get hashCode => instanceId.hashCode;

  @override
  String toString() => 'Show($name, $starts – $ends)';
}
