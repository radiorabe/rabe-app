/// Player — Mini player bar.
///
/// A compact persistent player bar shown at the bottom of the
/// screen when the user navigates away from the full player page.
///
/// Features:
/// - Shows current track/show name
/// - Play/Pause button
/// - Progress bar (fills up when duration is known, e.g. archive)
/// - Tap to return to the full player screen
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/tokens.dart';
import '../../../core/utils/l10n_extension.dart';
import '../../../l10n/app_localizations.dart';
import '../../now_playing/domain/now_playing.dart';
import '../../now_playing/presentation/now_playing_providers.dart';
import '../../upnp_cast/presentation/upnp_cast_providers.dart';
import '../domain/player_state.dart';
import 'player_providers.dart';

/// A compact player bar that appears at the bottom of non-player
/// screens. Shows the current track name, a play/pause button,
/// and a progress indicator for archive playback.
class MiniPlayerBar extends ConsumerWidget {
  const MiniPlayerBar({super.key, required this.onTap});

  /// Called when the user taps the bar to expand the full player.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerState = ref.watch(effectivePlayerStateProvider);
    final nowPlayingAsync = ref.watch(nowPlayingStreamProvider);
    final nowPlaying = nowPlayingAsync.value ?? NowPlaying.empty;
    final position = ref.watch(effectivePositionProvider);
    final duration = ref.watch(effectiveDurationProvider);
    final currentTrack = ref.watch(effectiveArchiveTrackProvider);
    final isCasting = ref.watch(isCastingProvider);
    final l10n = context.l10n;

    // Determine what text to show.
    final String title;
    final String? subtitle;

    if (playerState.isArchive) {
      title = currentTrack?.title ?? playerState.archiveTitle ?? l10n.archive;
      subtitle = currentTrack?.artist ?? playerState.archiveShowName;
    } else {
      title = nowPlaying.isNotEmpty ? nowPlaying.title : l10n.liveOnRabe;
      subtitle = nowPlaying.artist ?? nowPlaying.show;
    }

    // Progress fraction for the bar fill (archive only).
    final showProgress = playerState.isArchive && duration > Duration.zero;
    final progress = showProgress
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Semantics(
      button: true,
      label:
          '${l10n.nowPlaying}: $title'
          '${subtitle != null ? ', $subtitle' : ''}'
          '. ${l10n.miniPlayerTapToExpand}',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: RabeSpacing.sm)
            .copyWith(bottom: RabeSpacing.xs),
        child: Material(
          color: const Color(0xFF1A2E2D),
          borderRadius: BorderRadius.circular(RabeRadius.lg),
          elevation: 6,
          shadowColor: Colors.black54,
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // Full-height progress fill (archive only).
              if (showProgress)
                Positioned.fill(
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress,
                    child: ColoredBox(
                      color: RabeColors.accent.withValues(alpha: 0.25),
                    ),
                  ),
                ),

              // Main bar content.
              InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(RabeRadius.lg),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: RabeSpacing.lg,
                      vertical: RabeSpacing.sm + 2,
                    ),
                    child: Row(
                      children: [
                        // Mode icon — shows cast icon when casting.
                        Icon(
                          isCasting
                              ? Icons.cast_connected
                              : playerState.isArchive
                              ? Icons.library_music_rounded
                              : Icons.radio,
                          size: 24,
                          color: RabeColors.accent.withValues(alpha: 0.9),
                          semanticLabel: isCasting
                              ? l10n.castConnected
                              : playerState.isArchive
                              ? l10n.archive
                              : l10n.appTitle,
                        ),
                        const SizedBox(width: RabeSpacing.sm + 4),

                        // Title and subtitle.
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                title,
                                style: RabeTypography.body.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (subtitle != null)
                                Text(
                                  subtitle,
                                  style: RabeTypography.label.copyWith(
                                    color: const Color(0xFFB0D4D2),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),

                        const SizedBox(width: RabeSpacing.sm),

                        // Play/Pause button.
                        _MiniPlayPauseButton(state: playerState, l10n: l10n),
                      ],
                    ),
                  ),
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
// MINI PLAY/PAUSE BUTTON
// ──────────────────────────────────────────────

class _MiniPlayPauseButton extends ConsumerWidget {
  const _MiniPlayPauseButton({required this.state, required this.l10n});

  final PlayerState state;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCasting = ref.watch(isCastingProvider);
    final isPlaying = ref.watch(effectiveIsPlayingProvider);

    if (state.isLoading && !isCasting) {
      return const SizedBox(
        width: RabeSizes.minTapTarget,
        height: RabeSizes.minTapTarget,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              color: RabeColors.accent,
              strokeWidth: 2,
            ),
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      label: isPlaying ? (l10n.pause) : (l10n.play),
      child: SizedBox(
        width: RabeSizes.minTapTarget,
        height: RabeSizes.minTapTarget,
        child: IconButton(
          icon: Icon(
            isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            color: Colors.white,
          ),
          iconSize: 28,
          onPressed: () {
            if (isCasting) {
              final cast = ref.read(castControllerProvider.notifier);
              if (isPlaying) {
                cast.pause();
              } else {
                cast.play();
              }
            } else {
              final handler = ref.read(audioHandlerProvider);
              if (isPlaying) {
                handler.pause();
              } else {
                handler.play();
              }
            }
          },
        ),
      ),
    );
  }
}
