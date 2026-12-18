/// Program — Repository interface.
///
/// Defines the contract for fetching the program schedule.
/// The data layer implements this; the domain layer depends on it.
library;

import 'program_schedule.dart';

/// Abstract repository for program schedule data.
///
/// Implementations fetch the full schedule from the LibreTime API
/// and parse it into domain models.
abstract class ProgramRepository {
  /// Fetch the current program schedule (previous, current, next shows).
  Future<ProgramSchedule> fetchSchedule();

  /// Clean up resources.
  void dispose();
}
