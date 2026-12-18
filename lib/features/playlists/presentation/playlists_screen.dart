/// Playlists — Main screen.
///
/// Shows all user-created playlists in a list. Provides
/// actions to create, rename, and delete playlists.
///
/// Design aligned with rabe.ch: editorial, bold, generous
/// whitespace, accent color used sparingly.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/rabe_drawer.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/utils/l10n_extension.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/playlist.dart';
import 'playlist_detail_screen.dart';
import 'playlist_providers.dart';

/// Screen listing all user playlists.
class PlaylistsScreen extends ConsumerWidget {
  const PlaylistsScreen({super.key});

  static const routeName = '/playlists';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlistsAsync = ref.watch(playlistsProvider);
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      drawer: const RabeDrawer(currentRoute: RabeRoute.playlists),
      appBar: AppBar(
        title: Text(
          l10n.playlists,
          style: RabeTypography.title.copyWith(color: scheme.onSurface),
        ),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: playlistsAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: RabeColors.accent),
          ),
          error: (error, _) => Center(
            child: Text(
              l10n.playlistsError,
              style: RabeTypography.body.copyWith(color: scheme.onSurface),
            ),
          ),
          data: (playlists) => playlists.isEmpty
              ? _EmptyState(l10n: l10n, scheme: scheme, ref: ref)
              : _PlaylistList(playlists: playlists, l10n: l10n, scheme: scheme),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: RabeColors.accent,
        foregroundColor: const Color(0xFF003331),
        tooltip: l10n.playlistCreate,
        onPressed: () => _showCreateDialog(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showCreateDialog(BuildContext context, WidgetRef ref) {
    showCreatePlaylistDialog(context, ref);
  }
}

// ──────────────────────────────────────────────
// EMPTY STATE
// ──────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.l10n,
    required this.scheme,
    required this.ref,
  });

  final AppLocalizations l10n;
  final ColorScheme scheme;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(RabeSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.queue_music_rounded,
              size: 64,
              color: RabeColors.accent.withValues(alpha: 0.5),
            ),
            const SizedBox(height: RabeSpacing.lg),
            Text(
              l10n.playlistsEmpty,
              style: RabeTypography.subtitle.copyWith(color: scheme.onSurface),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: RabeSpacing.sm),
            Text(
              l10n.playlistsEmptyHint,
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
// PLAYLIST LIST
// ──────────────────────────────────────────────

class _PlaylistList extends ConsumerWidget {
  const _PlaylistList({
    required this.playlists,
    required this.l10n,
    required this.scheme,
  });

  final List<Playlist> playlists;
  final AppLocalizations l10n;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        RabeSpacing.lg,
        RabeSpacing.sm,
        RabeSpacing.lg,
        // Extra padding for FAB.
        RabeSpacing.xxxl + RabeSpacing.xl,
      ),
      itemCount: playlists.length,
      separatorBuilder: (_, _) => const SizedBox(height: RabeSpacing.sm),
      itemBuilder: (context, index) {
        final playlist = playlists[index];
        return _PlaylistCard(playlist: playlist, l10n: l10n, scheme: scheme);
      },
    );
  }
}

// ──────────────────────────────────────────────
// PLAYLIST CARD
// ──────────────────────────────────────────────

class _PlaylistCard extends ConsumerWidget {
  const _PlaylistCard({
    required this.playlist,
    required this.l10n,
    required this.scheme,
  });

  final Playlist playlist;
  final AppLocalizations l10n;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackCount = playlist.tracks.length;
    final subtitleColor = Theme.of(context).brightness == Brightness.light
        ? RabeColors.subtitleLight
        : RabeColors.subtitleDark;

    return Semantics(
      button: true,
      label:
          '${playlist.name}, $trackCount ${l10n.playlistTrackCount(trackCount)}',
      child: Material(
        color: scheme.onSurface.withValues(alpha: 0.04),
        borderRadius: RabeRadius.cardRadius,
        child: InkWell(
          borderRadius: RabeRadius.cardRadius,
          onTap: () => _openPlaylist(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: RabeSpacing.lg,
              vertical: RabeSpacing.md,
            ),
            child: Row(
              children: [
                // Playlist icon.
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: RabeColors.accent.withValues(alpha: 0.12),
                    borderRadius: RabeRadius.coverRadius,
                  ),
                  child: const Icon(
                    Icons.queue_music_rounded,
                    color: RabeColors.accent,
                  ),
                ),

                const SizedBox(width: RabeSpacing.md),

                // Name and track count.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        playlist.name,
                        style: RabeTypography.subtitle.copyWith(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.playlistTrackCount(trackCount),
                        style: RabeTypography.body.copyWith(
                          color: subtitleColor,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),

                // Overflow menu.
                PopupMenuButton<_PlaylistAction>(
                  icon: Icon(Icons.more_vert, color: subtitleColor),
                  onSelected: (action) => _handleAction(context, ref, action),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: _PlaylistAction.rename,
                      child: Text(l10n.playlistRename),
                    ),
                    PopupMenuItem(
                      value: _PlaylistAction.delete,
                      child: Text(l10n.playlistDelete),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openPlaylist(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/playlist-detail'),
        builder: (_) => PlaylistDetailScreen(playlistId: playlist.id),
      ),
    );
  }

  void _handleAction(
    BuildContext context,
    WidgetRef ref,
    _PlaylistAction action,
  ) {
    switch (action) {
      case _PlaylistAction.rename:
        showRenamePlaylistDialog(context, ref, playlist);
      case _PlaylistAction.delete:
        showDeletePlaylistDialog(context, ref, playlist);
    }
  }
}

enum _PlaylistAction { rename, delete }

// ──────────────────────────────────────────────
// DIALOGS
// ──────────────────────────────────────────────

/// Shows a dialog to create a new playlist.
///
/// Returns the created [Playlist] if successful, or `null`.
Future<void> showCreatePlaylistDialog(BuildContext context, WidgetRef ref) =>
    _showPlaylistNameDialog(context, ref);

/// Shows a dialog to rename a playlist.
Future<void> showRenamePlaylistDialog(
  BuildContext context,
  WidgetRef ref,
  Playlist playlist,
) => _showPlaylistNameDialog(context, ref, playlist: playlist);

/// Shared dialog for creating or renaming a playlist.
///
/// When [playlist] is `null` this acts as a create dialog;
/// when provided it pre-fills the name and renames on submit.
Future<void> _showPlaylistNameDialog(
  BuildContext context,
  WidgetRef ref, {
  Playlist? playlist,
}) async {
  final l10n = context.l10n;
  final isRename = playlist != null;
  final controller = TextEditingController(text: playlist?.name);
  final formKey = GlobalKey<FormState>();

  void submit(BuildContext ctx) {
    if (!formKey.currentState!.validate()) return;
    final name = controller.text.trim();
    if (isRename) {
      ref.read(playlistsProvider.notifier).rename(playlist.id, name);
    } else {
      ref.read(playlistsProvider.notifier).create(name);
    }
    Navigator.of(ctx).pop();
  }

  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(isRename ? l10n.playlistRename : l10n.playlistCreate),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: l10n.playlistNameHint,
            border: const OutlineInputBorder(),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return l10n.playlistNameRequired;
            }
            return null;
          },
          onFieldSubmitted: (_) => submit(ctx),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(l10n.playlistCancel),
        ),
        TextButton(
          onPressed: () => submit(ctx),
          child: Text(isRename ? l10n.playlistSave : l10n.playlistCreate),
        ),
      ],
    ),
  );
}

/// Shows a confirmation dialog before deleting a playlist.
Future<void> showDeletePlaylistDialog(
  BuildContext context,
  WidgetRef ref,
  Playlist playlist,
) async {
  final l10n = context.l10n;
  // Resolved up front: the calling widget may be gone by the time
  // the user confirms.
  final notifier = ref.read(playlistsProvider.notifier);

  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.playlistDelete),
      content: Text(l10n.playlistDeleteConfirm(playlist.name)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(l10n.playlistCancel),
        ),
        TextButton(
          onPressed: () {
            notifier.delete(playlist.id);
            Navigator.of(ctx).pop();
          },
          child: Text(
            l10n.playlistDelete,
            style: const TextStyle(color: RabeColors.error),
          ),
        ),
      ],
    ),
  );
}
