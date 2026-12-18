/// Playlists — Add to playlist button for the player screen.
///
/// A heart/like button that appears on the player screen when
/// the Klangbecken show is running and track info (title + artist)
/// is available. Tapping it opens the add-to-playlist bottom sheet.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/tokens.dart';
import '../../../core/utils/l10n_extension.dart';
import '../../now_playing/domain/now_playing.dart';
import '../../now_playing/presentation/now_playing_providers.dart';
import 'add_to_playlist_sheet.dart';

/// Determines whether the add-to-playlist button should be visible.
///
/// Visible when:
/// 1. The current show is "Klangbecken" (case-insensitive).
/// 2. Track info (title AND artist) is available.
final canAddToPlaylistProvider = Provider<bool>((ref) {
  final nowPlayingAsync = ref.watch(nowPlayingStreamProvider);
  final nowPlaying = nowPlayingAsync.value ?? NowPlaying.empty;

  if (nowPlaying.isEmpty) return false;
  if (nowPlaying.artist == null) return false;

  final show = nowPlaying.show?.toLowerCase() ?? '';
  return show.contains('klangbecken');
});

/// Heart button to add the current track to a playlist.
///
/// Only visible during Klangbecken when track metadata is present.
class AddToPlaylistButton extends ConsumerWidget {
  const AddToPlaylistButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canAdd = ref.watch(canAddToPlaylistProvider);
    if (!canAdd) return const SizedBox.shrink();

    final nowPlaying =
        ref.watch(nowPlayingStreamProvider).value ?? NowPlaying.empty;
    final l10n = context.l10n;

    return Semantics(
      button: true,
      label: l10n.playlistAddToPlaylist,
      child: TextButton.icon(
        icon: const Icon(
          Icons.favorite_border_rounded,
          size: 18,
          color: RabeColors.accent,
        ),
        label: Text(
          l10n.playlistAddToPlaylist,
          style: RabeTypography.subtitle.copyWith(
            color: RabeColors.accent,
            fontWeight: FontWeight.w700,
          ),
        ),
        onPressed: () {
          showAddToPlaylistSheet(
            context,
            title: nowPlaying.title,
            artist: nowPlaying.artist!,
            showName: nowPlaying.show,
          );
        },
      ),
    );
  }
}
