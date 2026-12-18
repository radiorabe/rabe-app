/// Archive — Riverpod providers.
///
/// Manages archive state: selected date, broadcasts list,
/// expanded broadcast details, and audio files.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/networking/archive_client_provider.dart';
import '../data/rabe_archive_repository.dart';
import '../domain/archive_audio_file.dart';
import '../domain/archive_broadcast.dart';
import '../domain/archive_repository.dart';
import '../domain/archive_track.dart';

/// Provides the [ArchiveRepository] singleton.
///
/// Uses the shared [RabeArchiveClient] from [archiveClientProvider].
final archiveRepositoryProvider = Provider<ArchiveRepository>((ref) {
  final client = ref.watch(archiveClientProvider);
  return RabeArchiveRepository(client: client);
});

/// Notifier for the selected archive date.
class ArchiveSelectedDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Set a new date.
  void set(DateTime date) => state = date;
}

/// The currently selected date for browsing the archive.
///
/// Defaults to today. Updated by the date picker in the
/// archive screen.
final archiveSelectedDateProvider =
    NotifierProvider<ArchiveSelectedDateNotifier, DateTime>(
      ArchiveSelectedDateNotifier.new,
    );

/// Fetches broadcasts for the currently selected date.
///
/// Automatically refetches when [archiveSelectedDateProvider]
/// changes.
final archiveBroadcastsProvider = FutureProvider<List<ArchiveBroadcast>>((
  ref,
) async {
  final date = ref.watch(archiveSelectedDateProvider);
  final repo = ref.watch(archiveRepositoryProvider);
  return repo.fetchBroadcasts(date);
});

/// Notifier for the currently expanded broadcast ID.
class ArchiveExpandedBroadcastNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  /// Set the expanded broadcast ID, or null to collapse.
  void set(int? id) => state = id;
}

/// Tracks the currently expanded broadcast ID in the list.
///
/// When a broadcast is expanded, its audio files are fetched
/// and details are shown.
final archiveExpandedBroadcastProvider =
    NotifierProvider<ArchiveExpandedBroadcastNotifier, int?>(
      ArchiveExpandedBroadcastNotifier.new,
    );

/// Fetches audio files for a given broadcast ID.
///
/// Uses the `.family` modifier to allow fetching audio files
/// for different broadcasts independently.
final archiveAudioFilesProvider =
    FutureProvider.family<List<ArchiveAudioFile>, int>((
      ref,
      broadcastId,
    ) async {
      final repo = ref.watch(archiveRepositoryProvider);
      return repo.fetchAudioFiles(broadcastId);
    });

/// Fetches the track list (playlist) for a given broadcast ID.
///
/// Returns an empty list if no tracks are found.
final archiveBroadcastTracksProvider =
    FutureProvider.family<List<ArchiveTrack>, int>((ref, broadcastId) async {
      final repo = ref.watch(archiveRepositoryProvider);
      return repo.fetchBroadcastTracks(broadcastId);
    });
