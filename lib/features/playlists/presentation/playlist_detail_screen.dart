/// Playlists — Detail screen.
///
/// Shows the tracks in a single playlist with options to
/// remove individual tracks and manage the playlist.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/design_system/tokens.dart';
import '../../../core/utils/l10n_extension.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/playlist.dart';
import '../domain/playlist_track.dart';
import 'playlist_providers.dart';
import 'playlists_screen.dart';

/// Screen showing the contents of a single playlist.
class PlaylistDetailScreen extends ConsumerWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});

  final String playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlist = ref.watch(playlistByIdProvider(playlistId));
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    if (playlist == null) {
      // Playlist was deleted while viewing — pop back.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.of(context).pop();
      });
      return const SizedBox.shrink();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          playlist.name,
          style: RabeTypography.title.copyWith(color: scheme.onSurface),
        ),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          PopupMenuButton<_DetailAction>(
            icon: Icon(Icons.more_vert, color: scheme.onSurface),
            onSelected: (action) =>
                _handleAction(context, ref, action, playlist),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _DetailAction.rename,
                child: Text(l10n.playlistRename),
              ),
              PopupMenuItem(
                value: _DetailAction.delete,
                child: Text(l10n.playlistDelete),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: playlist.tracks.isEmpty
            ? _EmptyTracks(l10n: l10n, scheme: scheme)
            : _TrackList(playlist: playlist, l10n: l10n, scheme: scheme),
      ),
    );
  }

  void _handleAction(
    BuildContext context,
    WidgetRef ref,
    _DetailAction action,
    Playlist playlist,
  ) {
    switch (action) {
      case _DetailAction.rename:
        showRenamePlaylistDialog(context, ref, playlist);
      case _DetailAction.delete:
        // build() pops this screen once the playlist is gone.
        showDeletePlaylistDialog(context, ref, playlist);
    }
  }
}

enum _DetailAction { rename, delete }

// ──────────────────────────────────────────────
// EMPTY STATE
// ──────────────────────────────────────────────

class _EmptyTracks extends StatelessWidget {
  const _EmptyTracks({required this.l10n, required this.scheme});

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
              Icons.music_note_rounded,
              size: 48,
              color: RabeColors.accent.withValues(alpha: 0.5),
            ),
            const SizedBox(height: RabeSpacing.md),
            Text(
              l10n.playlistEmpty,
              style: RabeTypography.subtitle.copyWith(color: scheme.onSurface),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: RabeSpacing.sm),
            Text(
              l10n.playlistEmptyHint,
              style: RabeTypography.body.copyWith(
                color: Theme.of(context).brightness == Brightness.light
                    ? RabeColors.subtitleLight
                    : RabeColors.subtitleDark,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// TRACK LIST
// ──────────────────────────────────────────────

/// Breakpoint (in logical pixels) above which the table layout is used.
const _wideBreakpoint = 600.0;

class _TrackList extends ConsumerWidget {
  const _TrackList({
    required this.playlist,
    required this.l10n,
    required this.scheme,
  });

  final Playlist playlist;
  final AppLocalizations l10n;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= _wideBreakpoint;

        if (!isWide) {
          // ── Compact layout (cards) ──────────────────────
          return ListView.separated(
            padding: const EdgeInsets.symmetric(
              horizontal: RabeSpacing.lg,
              vertical: RabeSpacing.sm,
            ),
            itemCount: playlist.tracks.length,
            separatorBuilder: (_, _) => const SizedBox(height: RabeSpacing.xs),
            itemBuilder: (context, index) {
              final track = playlist.tracks[index];
              return _CompactTrackTile(
                track: track,
                index: index,
                playlistId: playlist.id,
                l10n: l10n,
                scheme: scheme,
              );
            },
          );
        }

        // ── Table layout ────────────────────────────────
        final l10nLocal = context.l10n;
        final headerColor = Theme.of(context).brightness == Brightness.light
            ? RabeColors.subtitleLight
            : RabeColors.subtitleDark;

        return ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: RabeSpacing.lg,
            vertical: RabeSpacing.sm,
          ),
          children: [
            // Column headers.
            _TableHeader(headerColor: headerColor, l10n: l10nLocal),
            const SizedBox(height: RabeSpacing.xs),

            // Rows.
            for (var i = 0; i < playlist.tracks.length; i++) ...[
              _TableTrackRow(
                track: playlist.tracks[i],
                index: i,
                playlistId: playlist.id,
                l10n: l10n,
                scheme: scheme,
              ),
              if (i < playlist.tracks.length - 1)
                const SizedBox(height: RabeSpacing.xs),
            ],
          ],
        );
      },
    );
  }
}

// ──────────────────────────────────────────────
// TABLE HEADER (wide layout only)
// ──────────────────────────────────────────────

class _TableHeader extends StatelessWidget {
  const _TableHeader({required this.headerColor, required this.l10n});

  final Color headerColor;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final style = RabeTypography.label.copyWith(
      color: headerColor,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.6,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: RabeSpacing.md,
        vertical: RabeSpacing.xs,
      ),
      child: Row(
        children: [
          // # column.
          SizedBox(
            width: 28,
            child: Text('#', style: style, textAlign: TextAlign.center),
          ),
          const SizedBox(width: RabeSpacing.sm),
          // Title.
          Expanded(
            flex: 3,
            child: Text(l10n.playlistColumnTitle, style: style),
          ),
          const SizedBox(width: RabeSpacing.sm),
          // Artist.
          Expanded(
            flex: 3,
            child: Text(l10n.playlistColumnArtist, style: style),
          ),
          const SizedBox(width: RabeSpacing.sm),
          // Show.
          Expanded(flex: 2, child: Text(l10n.playlistColumnShow, style: style)),
          const SizedBox(width: RabeSpacing.sm),
          // Added.
          SizedBox(
            width: 130,
            child: Text(l10n.playlistColumnAdded, style: style),
          ),
          // Spacer for the remove button.
          const SizedBox(width: 40),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// TABLE ROW (wide layout)
// ──────────────────────────────────────────────

class _TableTrackRow extends ConsumerWidget {
  const _TableTrackRow({
    required this.track,
    required this.index,
    required this.playlistId,
    required this.l10n,
    required this.scheme,
  });

  final PlaylistTrack track;
  final int index;
  final String playlistId;
  final AppLocalizations l10n;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtitleColor = Theme.of(context).brightness == Brightness.light
        ? RabeColors.subtitleLight
        : RabeColors.subtitleDark;

    final dateStr = DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .add_Hm()
        .format(track.addedAt.toLocal());

    return Semantics(
      label: '${track.title}, ${track.artist}',
      child: Material(
        color: scheme.onSurface.withValues(alpha: 0.04),
        borderRadius: RabeRadius.cardRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: RabeSpacing.md,
            vertical: RabeSpacing.sm + 2,
          ),
          child: Row(
            children: [
              // #
              SizedBox(
                width: 28,
                child: Text(
                  '${index + 1}',
                  style: RabeTypography.label.copyWith(
                    color: RabeColors.accent,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: RabeSpacing.sm),

              // Title.
              Expanded(
                flex: 3,
                child: Text(
                  track.title,
                  style: RabeTypography.subtitle.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: RabeSpacing.sm),

              // Artist.
              Expanded(
                flex: 3,
                child: Text(
                  track.artist,
                  style: RabeTypography.body.copyWith(
                    color: subtitleColor,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: RabeSpacing.sm),

              // Show name.
              Expanded(
                flex: 2,
                child: Text(
                  track.showName ?? '—',
                  style: RabeTypography.body.copyWith(
                    color: subtitleColor,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: RabeSpacing.sm),

              // Added date.
              SizedBox(
                width: 130,
                child: Text(
                  dateStr,
                  style: RabeTypography.body.copyWith(
                    color: subtitleColor,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              // Remove button.
              SizedBox(
                width: 40,
                child: IconButton(
                  icon: Icon(
                    Icons.remove_circle_outline,
                    size: 20,
                    color: subtitleColor,
                  ),
                  tooltip: l10n.playlistRemoveTrack,
                  onPressed: () {
                    ref
                        .read(playlistsProvider.notifier)
                        .removeTrack(playlistId, index);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// COMPACT TRACK TILE (narrow layout)
// ──────────────────────────────────────────────

class _CompactTrackTile extends ConsumerWidget {
  const _CompactTrackTile({
    required this.track,
    required this.index,
    required this.playlistId,
    required this.l10n,
    required this.scheme,
  });

  final PlaylistTrack track;
  final int index;
  final String playlistId;
  final AppLocalizations l10n;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10nLocal = context.l10n;
    final subtitleColor = Theme.of(context).brightness == Brightness.light
        ? RabeColors.subtitleLight
        : RabeColors.subtitleDark;
    final metaColor = Theme.of(context).brightness == Brightness.light
        ? RabeColors.subtitleLight.withValues(alpha: 0.7)
        : RabeColors.subtitleDark.withValues(alpha: 0.7);

    // Format the added-at timestamp.
    final dateStr = DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .add_Hm()
        .format(track.addedAt.toLocal());

    // Build the metadata line (show name + date).
    final metaParts = <String>[
      if (track.showName != null && track.showName!.isNotEmpty)
        l10nLocal.playlistTrackFrom(track.showName!),
      l10nLocal.playlistTrackAddedOn(dateStr),
    ];

    return Semantics(
      label: '${track.title}, ${track.artist}',
      child: Material(
        color: scheme.onSurface.withValues(alpha: 0.04),
        borderRadius: RabeRadius.cardRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: RabeSpacing.md,
            vertical: RabeSpacing.sm + 2,
          ),
          child: Row(
            children: [
              // Track number.
              SizedBox(
                width: 28,
                child: Text(
                  '${index + 1}',
                  style: RabeTypography.label.copyWith(
                    color: RabeColors.accent,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(width: RabeSpacing.sm),

              // Track info.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      style: RabeTypography.subtitle.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      track.artist,
                      style: RabeTypography.body.copyWith(
                        color: subtitleColor,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      metaParts.join(' · '),
                      style: RabeTypography.body.copyWith(
                        color: metaColor,
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Remove button.
              IconButton(
                icon: Icon(
                  Icons.remove_circle_outline,
                  size: 20,
                  color: subtitleColor,
                ),
                tooltip: l10n.playlistRemoveTrack,
                onPressed: () {
                  ref
                      .read(playlistsProvider.notifier)
                      .removeTrack(playlistId, index);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
