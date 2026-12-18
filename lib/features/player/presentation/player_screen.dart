/// Player — Main screen.
///
/// The single main screen of the app. Layout aligned with rabe.ch:
///
/// ┌─────────────────────────────────────┐
/// │  ☰  RaBe Radio          ● LIVE     │  ← Header with menu + branding
/// │                                     │
/// │         Song Title                  │  ← Large, bold, headline-like
/// │         Artist                      │  ← Lighter subtitle
/// │                                     │
/// │         ── Show Name ──             │  ← Current show context
/// │                                     │
/// │            ▶ (play)                 │  ← Large tactile button
/// │                                     │
/// │    ═══════════○══════════════        │  ← Seek bar (archive only)
/// │    0:42              30:00          │
/// │    [← Back to Live]                 │  ← Return to live (archive only)
/// │                                     │
/// └─────────────────────────────────────┘
///
/// Navigation via a side drawer (☰) for extensibility:
///   • Now Playing (player)
///   • Archive
///   • Program schedule
///   • Settings
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/rabe_drawer.dart';
import '../../../core/design_system/components/rabe_logo.dart';
import '../../../core/design_system/components/rabe_pill.dart';
import '../../../core/design_system/components/rabe_primary_button.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/utils/format_helpers.dart';
import '../../../core/utils/l10n_extension.dart';
import '../../../l10n/app_localizations.dart';
import '../../archive/domain/archive_broadcast.dart';
import '../../archive/presentation/archive_providers.dart';
import '../../archive/presentation/broadcast_detail_screen.dart';
import '../../now_playing/domain/now_playing.dart';
import '../../playlists/presentation/add_to_playlist_button.dart';
import '../../playlists/presentation/add_to_playlist_sheet.dart';
import '../../track_history/presentation/track_history_sheet.dart';
import '../../now_playing/presentation/now_playing_providers.dart';
import '../../program/domain/broadcast_source.dart';
import '../../program/presentation/program_providers.dart';
import '../../upnp_cast/presentation/cast_button.dart';
import '../../upnp_cast/presentation/upnp_cast_providers.dart';
import '../domain/player_state.dart';
import 'player_providers.dart';

/// The main player screen — the heart of the RaBe app.
class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  /// Route name for navigation tracking.
  static const routeName = '/player';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerState = ref.watch(effectivePlayerStateProvider);
    final nowPlayingAsync = ref.watch(nowPlayingStreamProvider);
    final nowPlaying = nowPlayingAsync.value ?? NowPlaying.empty;
    final l10n = context.l10n;

    // Notification metadata sync is handled in AppShell so it
    // stays active regardless of the current screen.

    return Scaffold(
      // ── Drawer for navigation ──────────
      drawer: const RabeDrawer(currentRoute: RabeRoute.player),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: RabeSpacing.lg),
          child: Column(
            children: [
              // ── Header ─────────────────────
              _Header(l10n: l10n),

              // ── Content ────────────────────
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: playerState.isArchive
                              ? RabeSpacing.md
                              : RabeSpacing.xl,
                        ),

                        // Now Playing metadata (live region for a11y).
                        if (playerState.isArchive)
                          _ArchiveNowPlaying(state: playerState, l10n: l10n)
                        else
                          _NowPlayingInfo(nowPlaying: nowPlaying, l10n: l10n),

                        SizedBox(
                          height: playerState.isArchive
                              ? RabeSpacing.lg
                              : RabeSpacing.xl,
                        ),

                        // Play / Pause button.
                        _PlayPauseButton(state: playerState, l10n: l10n),

                        // Archive: seek bar + footer (volume + actions).
                        if (playerState.isArchive) ...[
                          const SizedBox(height: RabeSpacing.md),
                          const _SeekBar(),
                          const SizedBox(height: RabeSpacing.md),
                          _ArchiveFooter(state: playerState, l10n: l10n),
                        ],

                        // Live: action buttons (add to playlist, history,
                        // cast volume).
                        if (playerState.isLive) ...[
                          const SizedBox(height: RabeSpacing.lg),
                          const _LiveActionRow(),
                        ],

                        const SizedBox(height: RabeSpacing.lg),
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
// HEADER
// ──────────────────────────────────────────────

class _Header extends ConsumerWidget {
  const _Header({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Determine broadcast source from the program schedule.
    final scheduleAsync = ref.watch(programScheduleProvider);
    final broadcastSource =
        scheduleAsync.value?.broadcastSource ?? BroadcastSource.scheduledPlay;

    return Padding(
      padding: const EdgeInsets.only(
        top: RabeSpacing.md,
        bottom: RabeSpacing.sm,
      ),
      child: Row(
        children: [
          // Hamburger menu — opens the navigation drawer.
          Semantics(
            button: true,
            label: l10n.openNavigation,
            child: IconButton(
              icon: const Icon(Icons.menu),
              iconSize: RabeSizes.settingsIconSize,
              tooltip: l10n.openNavigation,
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),

          const SizedBox(width: RabeSpacing.xs),

          // App title — editorial, bold.
          Text(
            l10n.appTitle,
            style: RabeTypography.title.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),

          const Spacer(),

          // Cast button — opens device picker or shows cast status.
          const CastButton(),

          // Broadcast source badge — shows LIVE for live/master DJ,
          // ON AIR for scheduled playout.
          RabePill(
            label: broadcastSource.label(l10n),
            semanticLabel: broadcastSource.label(l10n),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// NOW PLAYING INFO
// ──────────────────────────────────────────────

class _NowPlayingInfo extends ConsumerWidget {
  const _NowPlayingInfo({required this.nowPlaying, required this.l10n});

  final NowPlaying nowPlaying;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final isCasting = ref.watch(isCastingProvider);
    final title = nowPlaying.isNotEmpty ? nowPlaying.title : (l10n.liveOnRabe);
    final artist = nowPlaying.artist;
    final showName = nowPlaying.show;

    // Live region ensures screen readers announce updates.
    return Semantics(
      liveRegion: true,
      label:
          '$title'
          '${artist != null ? ', $artist' : ''}'
          '${showName != null ? ', $showName' : ''}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Show cast icon when casting, RaBe brand logo otherwise.
          if (isCasting)
            Icon(
              Icons.cast_connected,
              size: 64,
              color: RabeColors.accent.withValues(alpha: 0.7),
              semanticLabel: l10n.castConnected,
            )
          else
            RabeLogo(size: 120, semanticLabel: l10n.appTitle),

          const SizedBox(height: RabeSpacing.xl),

          // Title — large, bold, headline-like.
          Text(
            title,
            style: RabeTypography.headline.copyWith(color: scheme.onSurface),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          // Artist — lighter subtitle.
          if (artist != null) ...[
            const SizedBox(height: RabeSpacing.xs),
            Text(
              artist,
              style: RabeTypography.subtitle.copyWith(
                color: Theme.of(context).brightness == Brightness.light
                    ? RabeColors.subtitleLight
                    : RabeColors.subtitleDark,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],

          // Show name — contextual info about the current programme.
          if (showName != null) ...[
            const SizedBox(height: RabeSpacing.md),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 24,
                  height: 1,
                  color: scheme.onSurface.withValues(alpha: 0.15),
                ),
                const SizedBox(width: RabeSpacing.sm),
                Flexible(
                  child: Text(
                    showName,
                    style: RabeTypography.label.copyWith(
                      color: RabeColors.accent,
                      fontSize: 14,
                      letterSpacing: 0.5,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: RabeSpacing.sm),
                Container(
                  width: 24,
                  height: 1,
                  color: scheme.onSurface.withValues(alpha: 0.15),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// PLAY / PAUSE BUTTON
// ──────────────────────────────────────────────

class _PlayPauseButton extends ConsumerWidget {
  const _PlayPauseButton({required this.state, required this.l10n});

  final PlayerState state;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCasting = ref.watch(isCastingProvider);
    // Use effective state so the icon reflects cast playback.
    final isPlaying = ref.watch(effectiveIsPlayingProvider);

    // Loading state shows a circular indicator.
    if (state.isLoading && !isCasting) {
      return SizedBox(
        width: RabeSizes.playButtonSize,
        height: RabeSizes.playButtonSize,
        child: const CircularProgressIndicator(
          color: RabeColors.accent,
          strokeWidth: 3,
        ),
      );
    }

    return RabePrimaryButton(
      icon: isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
      semanticLabel: isPlaying ? (l10n.pause) : (l10n.play),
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
    );
  }
}

// ──────────────────────────────────────────────
// CAST VOLUME SHEET
// ──────────────────────────────────────────────

/// Opens a bottom sheet with the cast volume slider.
void _showCastVolumeSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(RabeRadius.lg)),
    ),
    builder: (_) => const _CastVolumeSheetContent(),
  );
}

/// Content of the cast volume bottom sheet.
class _CastVolumeSheetContent extends ConsumerStatefulWidget {
  const _CastVolumeSheetContent();

  @override
  ConsumerState<_CastVolumeSheetContent> createState() =>
      _CastVolumeSheetContentState();
}

class _CastVolumeSheetContentState
    extends ConsumerState<_CastVolumeSheetContent> {
  bool _isDragging = false;
  double _localVolume = 50;

  @override
  Widget build(BuildContext context) {
    final deviceVolume = (ref.watch(castVolumeProvider) ?? 50).toDouble();
    final displayVolume = _isDragging ? _localVolume : deviceVolume;
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RabeSpacing.lg,
          vertical: RabeSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Title row.
            Text(
              l10n.castVolume,
              style: RabeTypography.title.copyWith(color: scheme.onSurface),
            ),
            const SizedBox(height: RabeSpacing.lg),
            // Slider row.
            Semantics(
              label: l10n.castVolume,
              slider: true,
              value: '${displayVolume.round()}%',
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(
                      displayVolume == 0
                          ? Icons.volume_off_rounded
                          : Icons.volume_down_rounded,
                      size: 20,
                      color: scheme.subtitleColor,
                    ),
                    iconSize: 20,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: RabeSizes.minTapTarget,
                      minHeight: RabeSizes.minTapTarget,
                    ),
                    tooltip: l10n.castVolumeDown,
                    onPressed: () {
                      final v = (displayVolume - 5).clamp(0.0, 100.0).round();
                      ref.read(castControllerProvider.notifier).setVolume(v);
                    },
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderThemeData(
                        activeTrackColor: RabeColors.accent,
                        inactiveTrackColor: scheme.onSurface.withValues(
                          alpha: 0.12,
                        ),
                        thumbColor: RabeColors.accent,
                        overlayColor: RabeColors.accent.withValues(alpha: 0.12),
                        trackHeight: 3,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 7,
                        ),
                      ),
                      child: Slider(
                        value: displayVolume,
                        min: 0,
                        max: 100,
                        divisions: 100,
                        label: '${displayVolume.round()}',
                        onChangeStart: (v) {
                          setState(() {
                            _isDragging = true;
                            _localVolume = v;
                          });
                        },
                        onChanged: (v) {
                          setState(() => _localVolume = v);
                        },
                        onChangeEnd: (v) {
                          setState(() => _isDragging = false);
                          ref
                              .read(castControllerProvider.notifier)
                              .setVolume(v.round());
                        },
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.volume_up_rounded,
                      size: 20,
                      color: scheme.subtitleColor,
                    ),
                    iconSize: 20,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: RabeSizes.minTapTarget,
                      minHeight: RabeSizes.minTapTarget,
                    ),
                    tooltip: l10n.castVolumeUp,
                    onPressed: () {
                      final v = (displayVolume + 5).clamp(0.0, 100.0).round();
                      ref.read(castControllerProvider.notifier).setVolume(v);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// ARCHIVE NOW PLAYING INFO
// ──────────────────────────────────────────────

/// Shows archive broadcast info with current track details.
///
/// When a track is currently playing, shows track title and artist.
/// Falls back to showing the broadcast/show name when no track
/// matches the current position.
class _ArchiveNowPlaying extends ConsumerWidget {
  const _ArchiveNowPlaying({required this.state, required this.l10n});

  final PlayerState state;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final currentTrack = ref.watch(effectiveArchiveTrackProvider);

    // Display track title/artist when available, otherwise show name.
    final displayTitle =
        currentTrack?.title ?? state.archiveTitle ?? (l10n.archive);
    final displaySubtitle = currentTrack?.artist;
    final showName = state.archiveShowName;

    return Semantics(
      liveRegion: true,
      label:
          '$displayTitle'
          '${displaySubtitle != null ? ', $displaySubtitle' : ''}'
          '${showName != null ? ', $showName' : ''}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Archive icon — visual anchor.
          Icon(
            Icons.library_music_rounded,
            size: 64,
            color: RabeColors.accent.withValues(alpha: 0.7),
            semanticLabel: l10n.archive,
          ),

          const SizedBox(height: RabeSpacing.xl),

          // Title — large, bold, headline-like.
          Text(
            displayTitle,
            style: RabeTypography.headline.copyWith(color: scheme.onSurface),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          // Artist subtitle (only when a track is playing).
          if (displaySubtitle != null) ...[
            const SizedBox(height: RabeSpacing.xs),
            Text(
              displaySubtitle,
              style: RabeTypography.subtitle.copyWith(
                color: Theme.of(context).brightness == Brightness.light
                    ? RabeColors.subtitleLight
                    : RabeColors.subtitleDark,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],

          // Archive badge + show name — below title/artist,
          // matching the position of the show-name row in the
          // live player layout.
          const SizedBox(height: RabeSpacing.md),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24,
                height: 1,
                color: scheme.onSurface.withValues(alpha: 0.15),
              ),
              const SizedBox(width: RabeSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: RabeSpacing.sm + 2,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: RabeColors.accent.withValues(alpha: 0.12),
                  borderRadius: RabeRadius.pillRadius,
                ),
                child: Text(
                  l10n.archiveLabel,
                  style: RabeTypography.badge.copyWith(
                    color: RabeColors.accent,
                  ),
                ),
              ),
              if (showName != null) ...[
                const SizedBox(width: RabeSpacing.sm),
                Flexible(
                  child: Text(
                    showName,
                    style: RabeTypography.label.copyWith(
                      color: RabeColors.accent,
                      fontSize: 14,
                      letterSpacing: 0.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              const SizedBox(width: RabeSpacing.sm),
              Container(
                width: 24,
                height: 1,
                color: scheme.onSurface.withValues(alpha: 0.15),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// ROUND ACTION BUTTON (shared)
// ──────────────────────────────────────────────

/// A round icon-only button used for player secondary actions.
///
/// Renders as a circle with a subtle surface tint, showing only
/// an icon in the accent colour. A tooltip provides the label.
class _RoundActionButton extends StatelessWidget {
  const _RoundActionButton({
    required this.icon,
    required this.tooltip,
    required this.semanticLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final String semanticLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: scheme.onSurface.withValues(alpha: 0.07),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: RabeSizes.minTapTarget,
              height: RabeSizes.minTapTarget,
              child: Icon(icon, size: 22, color: RabeColors.accent),
            ),
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// LIVE ACTION ROW
// ──────────────────────────────────────────────

/// Row of round icon buttons for live-mode secondary actions:
/// add-to-playlist (when Klangbecken), recently played, and
/// cast volume (when casting).
class _LiveActionRow extends ConsumerWidget {
  const _LiveActionRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canAdd = ref.watch(canAddToPlaylistProvider);
    final isCasting = ref.watch(isCastingProvider);
    final nowPlaying =
        ref.watch(nowPlayingStreamProvider).value ?? NowPlaying.empty;
    final l10n = context.l10n;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (canAdd) ...[
          _RoundActionButton(
            icon: Icons.favorite_border_rounded,
            tooltip: l10n.playlistAddToPlaylist,
            semanticLabel: l10n.playlistAddToPlaylist,
            onPressed: () {
              showAddToPlaylistSheet(
                context,
                title: nowPlaying.title,
                artist: nowPlaying.artist!,
                showName: nowPlaying.show,
              );
            },
          ),
          const SizedBox(width: RabeSpacing.md),
        ],
        _RoundActionButton(
          icon: Icons.history_rounded,
          tooltip: l10n.trackHistoryTitle,
          semanticLabel: l10n.trackHistoryTitle,
          onPressed: () => showTrackHistorySheet(context),
        ),
        if (isCasting) ...[
          const SizedBox(width: RabeSpacing.md),
          _RoundActionButton(
            icon: Icons.volume_up_rounded,
            tooltip: l10n.castVolume,
            semanticLabel: l10n.castVolume,
            onPressed: () => _showCastVolumeSheet(context),
          ),
        ],
      ],
    );
  }
}

// ──────────────────────────────────────────────
// SEEK BAR (archive only)
// ──────────────────────────────────────────────

/// A seek bar for archive playback, showing position and duration.
///
/// Works for both local and cast archive playback by reading from
/// effective position/duration providers and routing seek commands
/// to the appropriate backend.
///
/// Uses local drag state during interaction so the thumb tracks
/// the finger smoothly, sending the actual seek command only on
/// release (critical for UPnP where each seek is a SOAP request).
class _SeekBar extends ConsumerStatefulWidget {
  const _SeekBar();

  @override
  ConsumerState<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends ConsumerState<_SeekBar> {
  /// `true` while the user is actively dragging the thumb.
  bool _isDragging = false;

  /// Position value (in ms) shown while dragging.
  double _dragPositionMs = 0;

  @override
  Widget build(BuildContext context) {
    final position = ref.watch(effectivePositionProvider);
    final duration = ref.watch(effectiveDurationProvider);
    final isCasting = ref.watch(isCastingProvider);
    final scheme = Theme.of(context).colorScheme;
    final subtitleColor = Theme.of(context).brightness == Brightness.light
        ? RabeColors.subtitleLight
        : RabeColors.subtitleDark;

    // Ensure position doesn't exceed duration.
    final safePosition = position > duration ? duration : position;
    final durationMs = duration.inMilliseconds > 0
        ? duration.inMilliseconds
        : 1;

    final displayPosition = _isDragging
        ? Duration(milliseconds: _dragPositionMs.toInt())
        : safePosition;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Semantics(
          slider: true,
          label: context.l10n.archiveSeekBar,
          value: formatDuration(displayPosition),
          child: Column(
            children: [
              SliderTheme(
                data: SliderThemeData(
                  activeTrackColor: RabeColors.accent,
                  inactiveTrackColor: scheme.onSurface.withValues(alpha: 0.12),
                  thumbColor: RabeColors.accent,
                  overlayColor: RabeColors.accent.withValues(alpha: 0.12),
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 7,
                  ),
                ),
                child: Slider(
                  value: displayPosition.inMilliseconds.toDouble().clamp(
                    0,
                    durationMs.toDouble(),
                  ),
                  max: durationMs.toDouble(),
                  onChangeStart: (value) {
                    setState(() {
                      _isDragging = true;
                      _dragPositionMs = value;
                    });
                  },
                  onChanged: (value) {
                    setState(() => _dragPositionMs = value);
                    // For local playback, also seek in real-time for
                    // immediate feedback. For cast, defer to onChangeEnd
                    // to avoid flooding the device with SOAP requests.
                    if (!isCasting) {
                      ref
                          .read(audioHandlerProvider)
                          .seek(Duration(milliseconds: value.toInt()));
                    }
                  },
                  onChangeEnd: (value) {
                    setState(() => _isDragging = false);
                    final target = Duration(milliseconds: value.toInt());
                    if (isCasting) {
                      ref.read(castControllerProvider.notifier).seek(target);
                    } else {
                      ref.read(audioHandlerProvider).seek(target);
                    }
                  },
                ),
              ),

              // Time labels.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: RabeSpacing.xs),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      formatDuration(displayPosition),
                      style: RabeTypography.label.copyWith(
                        color: subtitleColor,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      formatDuration(duration),
                      style: RabeTypography.label.copyWith(
                        color: subtitleColor,
                        fontSize: 12,
                      ),
                    ),
                  ],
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
// BACK TO LIVE BUTTON
// ──────────────────────────────────────────────

// ──────────────────────────────────────────────
// VIEW SHOW BUTTON (archive → broadcast detail)
// ──────────────────────────────────────────────

// ──────────────────────────────────────────────
// ARCHIVE FOOTER (responsive: volume + actions)
// ──────────────────────────────────────────────

/// Footer for archive mode — just the round action buttons.
class _ArchiveFooter extends ConsumerWidget {
  const _ArchiveFooter({required this.state, required this.l10n});

  final PlayerState state;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ArchiveActions(state: state, l10n: l10n);
  }
}

/// Row of round icon buttons for archive secondary actions.
class _ArchiveActions extends ConsumerWidget {
  const _ArchiveActions({required this.state, required this.l10n});

  final PlayerState state;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCasting = ref.watch(isCastingProvider);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Back to live.
        _RoundActionButton(
          icon: Icons.radio,
          tooltip: l10n.archiveBackToLive,
          semanticLabel: l10n.archiveBackToLive,
          onPressed: () {
            final isCasting = ref.read(isCastingProvider);
            if (isCasting) {
              ref.read(castControllerProvider.notifier).switchToLive();
            } else {
              ref.read(audioHandlerProvider).switchToLive();
            }
          },
        ),
        // View show details.
        if (state.archiveBroadcastId != null) ...[
          const SizedBox(width: RabeSpacing.md),
          _RoundActionButton(
            icon: Icons.library_music_outlined,
            tooltip: l10n.viewArchiveShow,
            semanticLabel: l10n.viewArchiveShow,
            onPressed: () async {
              // Look the broadcast up by its own air date, not the day
              // currently open in the archive browser.
              final startedAt = state.archiveBroadcastStartedAt;
              if (startedAt == null) return;
              final navigator = Navigator.of(context);
              final List<ArchiveBroadcast> broadcasts;
              try {
                broadcasts = await ref
                    .read(archiveRepositoryProvider)
                    .fetchBroadcasts(startedAt);
              } catch (_) {
                return;
              }
              final broadcast = broadcasts
                  .where((b) => b.id == state.archiveBroadcastId)
                  .firstOrNull;
              if (broadcast != null && navigator.mounted) {
                navigator.push(
                  MaterialPageRoute<void>(
                    settings: const RouteSettings(name: '/broadcast-detail'),
                    builder: (_) => BroadcastDetailScreen(broadcast: broadcast),
                  ),
                );
              }
            },
          ),
        ],
        // Cast volume.
        if (isCasting) ...[
          const SizedBox(width: RabeSpacing.md),
          _RoundActionButton(
            icon: Icons.volume_up_rounded,
            tooltip: l10n.castVolume,
            semanticLabel: l10n.castVolume,
            onPressed: () => _showCastVolumeSheet(context),
          ),
        ],
      ],
    );
  }
}
