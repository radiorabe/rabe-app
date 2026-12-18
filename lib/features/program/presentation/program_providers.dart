/// Program — Riverpod providers.
///
/// Wires up the program schedule repository and exposes
/// the schedule as a [FutureProvider] for the UI.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/rabe_program_repository.dart';
import '../domain/program_repository.dart';
import '../domain/program_schedule.dart';

/// Provides the [ProgramRepository] singleton.
final programRepositoryProvider = Provider<ProgramRepository>((ref) {
  final repository = RabeProgramRepository();
  ref.onDispose(repository.dispose);
  return repository;
});

/// Fetches the program schedule from the LibreTime API.
///
/// Returns a [ProgramSchedule] containing previous, current,
/// and next shows. Refetches every minute while something is listening.
final programScheduleProvider = FutureProvider<ProgramSchedule>((ref) async {
  final timer = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  final repository = ref.watch(programRepositoryProvider);
  return repository.fetchSchedule();
});
