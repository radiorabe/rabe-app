/// History — Full-screen track history browser.
///
/// Shows all past tracks from the RAAR archive API with
/// infinite scroll pagination. Each track can be added to
/// a user playlist via the add-to-playlist bottom sheet.
///
/// Design aligned with rabe.ch: editorial, bold, generous
/// whitespace, accent color used sparingly.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/rabe_drawer.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/utils/format_helpers.dart';
import '../../../core/utils/l10n_extension.dart';
import '../../../l10n/app_localizations.dart';
import '../../archive/domain/archive_track.dart';
import '../../playlists/presentation/add_to_playlist_sheet.dart';
import 'history_providers.dart';

/// Full-screen browsable history of all past tracks.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  static const routeName = '/history';

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  /// Triggers loading the next page when nearing the bottom.
  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    // Load more when within 200px of the bottom.
    if (currentScroll >= maxScroll - 200) {
      ref.read(historyProvider.notifier).loadNextPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(historyProvider);
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      drawer: const RabeDrawer(currentRoute: RabeRoute.history),
      appBar: AppBar(
        title: Text(
          l10n.history,
          style: RabeTypography.title.copyWith(color: scheme.onSurface),
        ),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: l10n.historyRefresh,
            onPressed: () => ref.read(historyProvider.notifier).refresh(),
          ),
        ],
      ),
      body: SafeArea(child: _buildBody(historyState, l10n, scheme)),
    );
  }

  Widget _buildBody(
    HistoryState historyState,
    AppLocalizations l10n,
    ColorScheme scheme,
  ) {
    // Initial loading.
    if (historyState.tracks.isEmpty && historyState.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: RabeColors.accent),
      );
    }

    // Error on first load.
    if (historyState.tracks.isEmpty && historyState.error != null) {
      return _ErrorState(
        l10n: l10n,
        scheme: scheme,
        onRetry: () => ref.read(historyProvider.notifier).refresh(),
      );
    }

    // Empty state.
    if (historyState.tracks.isEmpty && !historyState.hasMore) {
      return _EmptyState(l10n: l10n, scheme: scheme);
    }

    // Track list with infinite scroll.
    return RefreshIndicator(
      color: RabeColors.accent,
      onRefresh: () => ref.read(historyProvider.notifier).refresh(),
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: RabeSpacing.sm),
        itemCount:
            historyState.tracks.length +
            (historyState.hasMore || historyState.isLoading ? 1 : 0),
        separatorBuilder: (_, _) => Divider(
          height: 1,
          indent: RabeSpacing.lg + 40 + RabeSpacing.md,
          color: scheme.onSurface.withValues(alpha: 0.06),
        ),
        itemBuilder: (context, index) {
          if (index >= historyState.tracks.length) {
            // Loading indicator at the bottom.
            return _LoadingMore(
              isLoading: historyState.isLoading,
              error: historyState.error,
              onRetry: () => ref.read(historyProvider.notifier).loadNextPage(),
            );
          }
          final track = historyState.tracks[index];
          return _HistoryTrackTile(track: track, index: index);
        },
      ),
    );
  }
}

// ──────────────────────────────────────────────
// EMPTY STATE
// ──────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.l10n, required this.scheme});

  final AppLocalizations l10n;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(RabeSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history_rounded,
              size: 64,
              color: RabeColors.accent.withValues(alpha: 0.5),
            ),
            const SizedBox(height: RabeSpacing.lg),
            Text(
              l10n.historyEmpty,
              style: RabeTypography.subtitle.copyWith(color: scheme.onSurface),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// ERROR STATE
// ──────────────────────────────────────────────

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.l10n,
    required this.scheme,
    required this.onRetry,
  });

  final AppLocalizations l10n;
  final ColorScheme scheme;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(RabeSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 40,
              color: RabeColors.error.withValues(alpha: 0.7),
            ),
            const SizedBox(height: RabeSpacing.md),
            Text(
              l10n.historyError,
              style: RabeTypography.subtitle.copyWith(color: scheme.onSurface),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: RabeSpacing.md),
            TextButton(
              onPressed: onRetry,
              child: Text(
                l10n.retry,
                style: RabeTypography.subtitle.copyWith(
                  color: RabeColors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// LOADING MORE INDICATOR
// ──────────────────────────────────────────────

class _LoadingMore extends StatelessWidget {
  const _LoadingMore({
    required this.isLoading,
    this.error,
    required this.onRetry,
  });

  final bool isLoading;
  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.all(RabeSpacing.lg),
        child: Center(
          child: TextButton(
            onPressed: onRetry,
            child: Text(
              context.l10n.retry,
              style: RabeTypography.subtitle.copyWith(
                color: RabeColors.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );
    }

    return const Padding(
      padding: EdgeInsets.all(RabeSpacing.lg),
      child: Center(
        child: CircularProgressIndicator(
          color: RabeColors.accent,
          strokeWidth: 3,
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// TRACK TILE
// ──────────────────────────────────────────────

/// A single row in the history track list.
///
/// Shows track title, artist, time, and date. Tap to open
/// the add-to-playlist bottom sheet.
class _HistoryTrackTile extends StatelessWidget {
  const _HistoryTrackTile({required this.track, required this.index});

  final ArchiveTrack track;
  final int index;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final subtitleColor = Theme.of(context).brightness == Brightness.light
        ? RabeColors.subtitleLight
        : RabeColors.subtitleDark;

    final title = track.title.isNotEmpty ? track.title : l10n.unknownShow;
    final artist = track.artist.isNotEmpty ? track.artist : null;
    final showName = track.showName;
    final dateTime = formatDateTime(track.startedAt);

    return Semantics(
      button: true,
      label:
          '$title'
          '${artist != null ? ', $artist' : ''}'
          '${showName != null ? ', $showName' : ''}'
          ', $dateTime'
          ', ${l10n.historyAddToPlaylist}',
      child: InkWell(
        onTap: artist != null
            ? () => showAddToPlaylistSheet(
                context,
                title: track.title,
                artist: track.artist,
                showName: showName,
              )
            : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: RabeSpacing.lg,
            vertical: RabeSpacing.sm + 2,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Show the show name column when there's enough width
              // (≥480px of usable row space).
              final showShowName =
                  showName != null && constraints.maxWidth >= 480;

              return Row(
                children: [
                  // Track number badge.
                  SizedBox(
                    width: 40,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: scheme.onSurface.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(RabeRadius.sm),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${index + 1}',
                        style: RabeTypography.label.copyWith(
                          color: subtitleColor,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: RabeSpacing.md),

                  // Track info.
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: RabeTypography.body.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (artist != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            artist,
                            style: RabeTypography.label.copyWith(
                              color: subtitleColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        // On narrow screens, show show name inline
                        // below the artist as a tertiary line.
                        if (!showShowName && showName != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            showName,
                            style: RabeTypography.label.copyWith(
                              color: RabeColors.accent.withValues(alpha: 0.8),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Show name column (wide screens only).
                  if (showShowName) ...[
                    const SizedBox(width: RabeSpacing.md),
                    Expanded(
                      flex: 2,
                      child: Text(
                        showName,
                        style: RabeTypography.label.copyWith(
                          color: RabeColors.accent.withValues(alpha: 0.8),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],

                  const SizedBox(width: RabeSpacing.sm),

                  // Date + time.
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        dateTime,
                        style: RabeTypography.label.copyWith(
                          color: subtitleColor,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),

                  // Add to playlist button.
                  if (artist != null)
                    Padding(
                      padding: const EdgeInsets.only(left: RabeSpacing.xs),
                      child: IconButton(
                        icon: const Icon(
                          Icons.playlist_add_rounded,
                          color: RabeColors.accent,
                        ),
                        iconSize: 22,
                        tooltip: l10n.historyAddToPlaylist,
                        constraints: const BoxConstraints(
                          minWidth: RabeSizes.minTapTarget,
                          minHeight: RabeSizes.minTapTarget,
                        ),
                        onPressed: () => showAddToPlaylistSheet(
                          context,
                          title: track.title,
                          artist: track.artist,
                          showName: showName,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
