/// Program — Domain model for the full schedule.
///
/// Wraps the current, previous, and next shows from the
/// LibreTime live-info-v2 API into a single value object.
library;

import 'broadcast_source.dart';
import 'show.dart';

/// Immutable snapshot of the program schedule.
class ProgramSchedule {
  const ProgramSchedule({
    required this.currentShow,
    required this.previousShows,
    required this.nextShows,
    this.broadcastSource = BroadcastSource.scheduledPlay,
  });

  /// The show currently on air, or `null` if none is live.
  final Show? currentShow;

  /// The active broadcast source (live DJ, master DJ, or scheduled).
  final BroadcastSource broadcastSource;

  /// Recently aired shows (in chronological order, oldest first).
  final List<Show> previousShows;

  /// Upcoming shows (in chronological order, soonest first).
  final List<Show> nextShows;

  /// All shows combined in chronological order.
  ///
  /// Concatenates previous, current (if any), and next shows.
  List<Show> get allShows => [...previousShows, ?currentShow, ...nextShows];

  /// An empty schedule with no shows.
  static const ProgramSchedule empty = ProgramSchedule(
    currentShow: null,
    previousShows: [],
    nextShows: [],
  );

  bool get isEmpty =>
      currentShow == null && previousShows.isEmpty && nextShows.isEmpty;

  bool get isNotEmpty => !isEmpty;
}
