/// Playlists — Add to playlist bottom sheet.
///
/// Shows when the user taps the "like" / add-to-playlist button
/// on the player screen. Lists existing playlists with toggle
/// behavior: playlists already containing the track show a
/// checked playlist icon; tapping toggles add/remove.
/// The sheet stays open so the user can modify multiple playlists.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/tokens.dart';
import '../../../core/utils/l10n_extension.dart';
import '../domain/playlist.dart';
import '../domain/playlist_track.dart';
import 'playlist_providers.dart';

/// Whether a playlist already contains a track with the given
/// [title] and [artist] (case-insensitive match).
bool _playlistContainsTrack(Playlist playlist, String title, String artist) {
  return playlist.tracks.any(
    (t) =>
        t.title.toLowerCase() == title.toLowerCase() &&
        t.artist.toLowerCase() == artist.toLowerCase(),
  );
}

/// Returns the index of the first matching track, or -1.
int _trackIndexIn(Playlist playlist, String title, String artist) {
  return playlist.tracks.indexWhere(
    (t) =>
        t.title.toLowerCase() == title.toLowerCase() &&
        t.artist.toLowerCase() == artist.toLowerCase(),
  );
}

/// Shows the add-to-playlist bottom sheet.
///
/// [title] and [artist] are the current track info from the
/// now-playing endpoint.
void showAddToPlaylistSheet(
  BuildContext context, {
  required String title,
  required String artist,
  String? showName,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(RabeRadius.lg)),
    ),
    builder: (_) =>
        _AddToPlaylistSheet(title: title, artist: artist, showName: showName),
  );
}

class _AddToPlaylistSheet extends ConsumerWidget {
  const _AddToPlaylistSheet({
    required this.title,
    required this.artist,
    this.showName,
  });

  final String title;
  final String artist;
  final String? showName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlistsAsync = ref.watch(playlistsProvider);
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final subtitleColor = Theme.of(context).brightness == Brightness.light
        ? RabeColors.subtitleLight
        : RabeColors.subtitleDark;

    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.85,
      expand: false,
      builder: (context, scrollController) => Padding(
        padding: const EdgeInsets.only(top: RabeSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle.
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.onSurface.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            const SizedBox(height: RabeSpacing.md),

            // Title.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: RabeSpacing.lg),
              child: Text(
                l10n.playlistAddTo,
                style: RabeTypography.title.copyWith(color: scheme.onSurface),
              ),
            ),

            const SizedBox(height: RabeSpacing.xs),

            // Track info being added.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: RabeSpacing.lg),
              child: Text(
                '$title — $artist',
                style: RabeTypography.body.copyWith(color: subtitleColor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            const SizedBox(height: RabeSpacing.md),

            Divider(color: scheme.borderColor, height: 1),

            // "Create new playlist" button.
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: RabeColors.accent.withValues(alpha: 0.12),
                  borderRadius: RabeRadius.coverRadius,
                ),
                child: const Icon(Icons.add, color: RabeColors.accent),
              ),
              title: Text(
                l10n.playlistCreateAndAdd,
                style: RabeTypography.subtitle.copyWith(
                  color: RabeColors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: RabeSpacing.lg,
              ),
              minTileHeight: RabeSizes.minTapTarget,
              onTap: () => _createAndAdd(context, ref),
            ),

            Divider(color: scheme.borderColor, height: 1),

            // Playlist list.
            Expanded(
              child: playlistsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: RabeColors.accent),
                ),
                error: (_, _) => Center(
                  child: Text(
                    l10n.playlistsError,
                    style: RabeTypography.body.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                data: (playlists) => playlists.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(RabeSpacing.xl),
                          child: Text(
                            l10n.playlistsEmpty,
                            style: RabeTypography.body.copyWith(
                              color: subtitleColor,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: scrollController,
                        itemCount: playlists.length,
                        itemBuilder: (_, index) {
                          final playlist = playlists[index];
                          return _PlaylistTile(
                            playlist: playlist,
                            title: title,
                            artist: artist,
                            showName: showName,
                            scheme: scheme,
                            subtitleColor: subtitleColor,
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _createAndAdd(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    Future<void> submit(BuildContext dialogCtx) async {
      if (!formKey.currentState!.validate()) return;
      final notifier = ref.read(playlistsProvider.notifier);
      final newPlaylist = await notifier.create(controller.text.trim());
      final track = PlaylistTrack(
        title: title,
        artist: artist,
        addedAt: DateTime.now(),
        showName: showName,
      );
      await notifier.addTrack(newPlaylist.id, track);
      if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.playlistCreate),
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
            child: Text(l10n.playlistCreate),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// PLAYLIST TILE (in the bottom sheet)
// ──────────────────────────────────────────────

/// A single row in the add-to-playlist sheet.
///
/// Shows a playlist icon that acts as a toggle:
/// - Filled accent icon when the track is already in this playlist.
/// - Outlined muted icon when the track is not in this playlist.
///
/// Tapping adds or removes the track accordingly.
class _PlaylistTile extends ConsumerWidget {
  const _PlaylistTile({
    required this.playlist,
    required this.title,
    required this.artist,
    this.showName,
    required this.scheme,
    required this.subtitleColor,
  });

  final Playlist playlist;
  final String title;
  final String artist;
  final String? showName;
  final ColorScheme scheme;
  final Color subtitleColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isInPlaylist = _playlistContainsTrack(playlist, title, artist);

    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isInPlaylist
              ? RabeColors.accent.withValues(alpha: 0.15)
              : scheme.onSurface.withValues(alpha: 0.06),
          borderRadius: RabeRadius.coverRadius,
        ),
        child: Icon(
          Icons.queue_music_rounded,
          color: isInPlaylist
              ? RabeColors.accent
              : scheme.onSurface.withValues(alpha: 0.5),
        ),
      ),
      title: Text(
        playlist.name,
        style: RabeTypography.subtitle.copyWith(
          color: isInPlaylist ? RabeColors.accent : scheme.onSurface,
          fontWeight: isInPlaylist ? FontWeight.w700 : FontWeight.w600,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        l10n.playlistTrackCount(playlist.tracks.length),
        style: RabeTypography.body.copyWith(color: subtitleColor, fontSize: 13),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: RabeSpacing.lg),
      minTileHeight: RabeSizes.minTapTarget,
      onTap: () => _toggle(context, ref, isInPlaylist),
    );
  }

  void _toggle(BuildContext context, WidgetRef ref, bool isInPlaylist) {
    final notifier = ref.read(playlistsProvider.notifier);

    if (isInPlaylist) {
      // Remove the track from this playlist.
      final index = _trackIndexIn(playlist, title, artist);
      if (index >= 0) {
        notifier.removeTrack(playlist.id, index);
      }
    } else {
      // Add the track to this playlist.
      final track = PlaylistTrack(
        title: title,
        artist: artist,
        addedAt: DateTime.now(),
        showName: showName,
      );
      notifier.addTrack(playlist.id, track);
    }
  }
}
