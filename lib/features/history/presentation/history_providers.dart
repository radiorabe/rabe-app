/// History — Riverpod providers.
///
/// Manages the paginated track history state for the full
/// history browser screen. Tracks are loaded page-by-page
/// from the RAAR archive API.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/networking/archive_client_provider.dart';
import '../../archive/domain/archive_track.dart';
import '../data/rabe_history_repository.dart';
import '../domain/history_repository.dart';

/// Provides the [HistoryRepository] singleton.
final historyRepositoryProvider = Provider<HistoryRepository>((ref) {
  final client = ref.watch(archiveClientProvider);
  return RabeHistoryRepository(client: client);
});

/// State for the paginated history browser.
class HistoryState {
  const HistoryState({
    this.tracks = const [],
    this.currentPage = 0,
    this.isLoading = false,
    this.hasMore = true,
    this.error,
  });

  /// All tracked loaded so far (accumulated across pages).
  final List<ArchiveTrack> tracks;

  /// The last page number that was loaded (0 = none loaded yet).
  final int currentPage;

  /// Whether a page is currently being fetched.
  final bool isLoading;

  /// Whether more pages are expected to be available.
  final bool hasMore;

  /// Error from the last fetch attempt, if any.
  final Object? error;

  HistoryState copyWith({
    List<ArchiveTrack>? tracks,
    int? currentPage,
    bool? isLoading,
    bool? hasMore,
    Object? error,
    bool clearError = false,
  }) {
    return HistoryState(
      tracks: tracks ?? this.tracks,
      currentPage: currentPage ?? this.currentPage,
      isLoading: isLoading ?? this.isLoading,
      hasMore: hasMore ?? this.hasMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Notifier that manages paginated history loading.
class HistoryNotifier extends Notifier<HistoryState> {
  static const _pageSize = 50;

  /// Bumped on refresh so a page still in flight is discarded.
  int _generation = 0;

  @override
  HistoryState build() {
    // Automatically load the first page.
    Future.microtask(loadNextPage);
    return const HistoryState();
  }

  /// Loads the next page of track history.
  ///
  /// No-op if already loading or no more pages available.
  Future<void> loadNextPage() async {
    if (state.isLoading || !state.hasMore) return;

    state = state.copyWith(isLoading: true, clearError: true);
    final generation = _generation;

    try {
      final repo = ref.read(historyRepositoryProvider);
      final nextPage = state.currentPage + 1;
      final newTracks = await repo.fetchTracks(
        page: nextPage,
        pageSize: _pageSize,
      );

      if (generation != _generation) return;

      // New tracks air while paging, which shifts later pages and
      // repeats entries already loaded.
      final seen = state.tracks.map((t) => t.id).toSet();
      state = state.copyWith(
        tracks: [...state.tracks, ...newTracks.where((t) => seen.add(t.id))],
        currentPage: nextPage,
        isLoading: false,
        hasMore: newTracks.length >= _pageSize,
      );
    } catch (e) {
      if (generation != _generation) return;
      state = state.copyWith(isLoading: false, error: e);
    }
  }

  /// Resets and reloads from the first page.
  Future<void> refresh() async {
    _generation++;
    state = const HistoryState();
    await loadNextPage();
  }
}

/// Provider for the paginated history state.
final historyProvider = NotifierProvider<HistoryNotifier, HistoryState>(
  HistoryNotifier.new,
);
