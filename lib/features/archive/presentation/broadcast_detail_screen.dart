/// Archive — Broadcast detail screen.
///
/// Dedicated page shown when a user taps a broadcast from the
/// archive. Displays:
///   1. Broadcast info (title, time, show name, description)
///   2. Play button (auto-selects quality from settings)
///   3. Track list / playlist with seek-to-track support
///
/// The play button selects the audio file whose bitrate best
/// matches the user's preferred [StreamQuality] setting. When
/// playing, the user can tap any track in the playlist to jump
/// to that position in the stream.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/tokens.dart';
import '../../../core/utils/format_helpers.dart';
import '../../../core/utils/l10n_extension.dart';
import '../../../l10n/app_localizations.dart';
import '../../player/presentation/player_providers.dart';
import '../../settings/domain/stream_quality.dart';
import '../../settings/presentation/settings_providers.dart';
import '../../upnp_cast/presentation/upnp_cast_providers.dart';
import '../domain/archive_audio_file.dart';
import '../domain/archive_broadcast.dart';
import '../domain/archive_track.dart';
import 'archive_providers.dart';

/// Shows full details for a single archived broadcast.
class BroadcastDetailScreen extends ConsumerWidget {
  const BroadcastDetailScreen({super.key, required this.broadcast});

  /// The broadcast to display.
  final ArchiveBroadcast broadcast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final broadcast = this.broadcast;

    // Derive playing state from the effective player state so it
    // works for both local and cast playback.
    final effectiveState = ref.watch(effectivePlayerStateProvider);
    final isPlayingThisBroadcast =
        effectiveState.isArchive &&
        effectiveState.archiveBroadcastId == broadcast.id;

    final audioFilesAsync = ref.watch(archiveAudioFilesProvider(broadcast.id));
    final tracksAsync = ref.watch(archiveBroadcastTracksProvider(broadcast.id));
    // Resolve tracks list for passing to playArchive handler.
    final resolvedTracks = tracksAsync.value ?? const <ArchiveTrack>[];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _DetailHeader(broadcast: broadcast, l10n: l10n, scheme: scheme),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: RabeSpacing.lg,
                  vertical: RabeSpacing.sm,
                ),
                children: [
                  // ── Broadcast info ──
                  _BroadcastInfo(broadcast: broadcast, scheme: scheme),

                  const SizedBox(height: RabeSpacing.lg),

                  // ── Play button ──
                  audioFilesAsync.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: RabeSpacing.md),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: RabeColors.accent,
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                    ),
                    error: (_, _) => Text(
                      l10n.archiveAudioError,
                      style: RabeTypography.body.copyWith(
                        color: RabeColors.error,
                      ),
                    ),
                    data: (audioFiles) {
                      if (audioFiles.isEmpty && !broadcast.audioAccess) {
                        return _NoAudioMessage(l10n: l10n);
                      }
                      return _PlaySection(
                        broadcast: broadcast,
                        audioFiles: audioFiles,
                        tracks: resolvedTracks,
                        isPlaying: isPlayingThisBroadcast,
                      );
                    },
                  ),

                  const SizedBox(height: RabeSpacing.xl),

                  // ── Track list / Playlist ──
                  tracksAsync.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: RabeSpacing.md),
                        child: CircularProgressIndicator(
                          color: RabeColors.accent,
                        ),
                      ),
                    ),
                    error: (_, _) => Text(
                      l10n.archiveTracksError,
                      style: RabeTypography.body.copyWith(
                        color: RabeColors.error,
                      ),
                    ),
                    data: (tracks) {
                      if (tracks.isEmpty) {
                        return _NoTracksMessage(l10n: l10n);
                      }
                      return _TrackList(
                        tracks: tracks,
                        broadcast: broadcast,
                        isPlaying: isPlayingThisBroadcast,
                      );
                    },
                  ),

                  const SizedBox(height: RabeSpacing.xxl),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── HEADER ──────────────────────────────────────

class _DetailHeader extends StatelessWidget {
  const _DetailHeader({
    required this.broadcast,
    required this.l10n,
    required this.scheme,
  });

  final ArchiveBroadcast broadcast;
  final AppLocalizations l10n;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: RabeSpacing.md,
        bottom: RabeSpacing.sm,
        left: RabeSpacing.xs,
        right: RabeSpacing.lg,
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: l10n.archiveGoBack,
            child: IconButton(
              icon: const Icon(Icons.arrow_back),
              iconSize: RabeSizes.settingsIconSize,
              tooltip: l10n.archiveGoBack,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: RabeSpacing.xs),
          Expanded(
            child: Text(
              broadcast.label,
              style: RabeTypography.title.copyWith(color: scheme.onSurface),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ── BROADCAST INFO ──────────────────────────────

class _BroadcastInfo extends StatelessWidget {
  const _BroadcastInfo({required this.broadcast, required this.scheme});

  final ArchiveBroadcast broadcast;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final subtitleColor = Theme.of(context).brightness == Brightness.light
        ? RabeColors.subtitleLight
        : RabeColors.subtitleDark;

    final dateStr = _formatDate(broadcast.startedAt);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Show name (if different from broadcast label).
        if (broadcast.show.name != broadcast.label) ...[
          Text(
            broadcast.show.name,
            style: RabeTypography.label.copyWith(
              color: RabeColors.accent,
              fontSize: 14,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: RabeSpacing.sm),
        ],

        // Date and time range.
        Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: subtitleColor,
              semanticLabel: l10n.archiveBroadcastDate(dateStr),
            ),
            const SizedBox(width: RabeSpacing.xs),
            Text(
              '$dateStr  ·  ${broadcast.timeRange}',
              style: RabeTypography.body.copyWith(color: subtitleColor),
            ),
          ],
        ),

        // People.
        if (broadcast.people != null && broadcast.people!.isNotEmpty) ...[
          const SizedBox(height: RabeSpacing.sm),
          Row(
            children: [
              Icon(
                Icons.person_outline,
                size: 16,
                color: subtitleColor,
                semanticLabel: l10n.archivePeople,
              ),
              const SizedBox(width: RabeSpacing.xs),
              Expanded(
                child: Text(
                  broadcast.people!,
                  style: RabeTypography.body.copyWith(color: subtitleColor),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],

        // Description / details text.
        if (broadcast.hasDetails) ...[
          const SizedBox(height: RabeSpacing.lg),
          Text(
            l10n.archiveShowDetails,
            style: RabeTypography.subtitle.copyWith(
              color: scheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: RabeSpacing.sm),
          Text(
            _stripHtml(broadcast.details!),
            style: RabeTypography.body.copyWith(color: scheme.onSurface),
          ),
        ],

        // Show-level details (if different from broadcast details).
        if (broadcast.show.details != null &&
            broadcast.show.details!.isNotEmpty &&
            broadcast.show.details != broadcast.details) ...[
          const SizedBox(height: RabeSpacing.lg),
          Text(
            _stripHtml(broadcast.show.details!),
            style: RabeTypography.body.copyWith(
              color: Theme.of(context).brightness == Brightness.light
                  ? RabeColors.subtitleLight
                  : RabeColors.subtitleDark,
            ),
          ),
        ],
      ],
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

  String _stripHtml(String html) {
    return html
        .replaceAll(RegExp(r'<br\s*/?>'), '\n')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .trim();
  }
}

// ── PLAY SECTION ────────────────────────────────

class _PlaySection extends ConsumerWidget {
  const _PlaySection({
    required this.broadcast,
    required this.audioFiles,
    required this.tracks,
    required this.isPlaying,
  });

  final ArchiveBroadcast broadcast;
  final List<ArchiveAudioFile> audioFiles;
  final List<ArchiveTrack> tracks;
  final bool isPlaying;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final quality =
        ref.watch(streamQualityProvider).value ?? StreamQuality.medium;

    // Select the audio file that best matches the preferred quality.
    final selectedFile = _selectFileForQuality(audioFiles, quality);
    if (selectedFile == null) {
      return _NoAudioMessage(l10n: l10n);
    }

    return Semantics(
      button: true,
      label: '${l10n.archivePlay}: ${broadcast.label}',
      child: SizedBox(
        width: double.infinity,
        child: Material(
          color: isPlaying
              ? RabeColors.accent.withValues(alpha: 0.85)
              : RabeColors.accent,
          borderRadius: RabeRadius.cardRadius,
          child: InkWell(
            borderRadius: RabeRadius.cardRadius,
            onTap: () {
              final isCasting = ref.read(isCastingProvider);
              if (isCasting) {
                ref
                    .read(castControllerProvider.notifier)
                    .playArchive(
                      audioUrl: selectedFile.playUrl,
                      title: broadcast.label,
                      showName: broadcast.show.name,
                      broadcastId: broadcast.id,
                      tracks: tracks,
                      broadcastStartedAt: broadcast.startedAt,
                    );
              } else {
                final handler = ref.read(audioHandlerProvider);
                handler.playArchive(
                  audioUrl: selectedFile.playUrl,
                  title: broadcast.label,
                  showName: broadcast.show.name,
                  broadcastId: broadcast.id,
                  tracks: tracks,
                  broadcastStartedAt: broadcast.startedAt,
                );
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: RabeSpacing.md,
                vertical: RabeSpacing.sm + 2,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isPlaying ? Icons.replay_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                  const SizedBox(width: RabeSpacing.sm),
                  Flexible(
                    child: Text(
                      l10n.archivePlay,
                      style: RabeTypography.subtitle.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: RabeSpacing.sm),
                  Text(
                    '(${selectedFile.qualityLabel})',
                    style: RabeTypography.body.copyWith(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Selects the audio file whose bitrate best matches the
  /// user's preferred [StreamQuality].
  ///
  /// Quality mapping:
  /// - low → prefer ≤128 kbps
  /// - medium → prefer ≤192 kbps
  /// - high → prefer highest available
  ArchiveAudioFile? _selectFileForQuality(
    List<ArchiveAudioFile> files,
    StreamQuality quality,
  ) {
    if (files.isEmpty) return null;

    final targetBitrate = switch (quality) {
      StreamQuality.low => 128,
      StreamQuality.medium => 192,
      StreamQuality.high => 320,
    };

    // Sort by how close the bitrate is to the target.
    final sorted = [...files]
      ..sort((a, b) {
        final diffA = (a.bitrate - targetBitrate).abs();
        final diffB = (b.bitrate - targetBitrate).abs();
        return diffA.compareTo(diffB);
      });

    return sorted.first;
  }
}

// ── NO AUDIO MESSAGE ────────────────────────────

class _NoAudioMessage extends StatelessWidget {
  const _NoAudioMessage({required this.l10n});
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: RabeSpacing.sm),
      child: Text(
        l10n.archiveNoAudio,
        style: RabeTypography.body.copyWith(
          color: Theme.of(context).brightness == Brightness.light
              ? RabeColors.subtitleLight
              : RabeColors.subtitleDark,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }
}

// ── NO TRACKS MESSAGE ───────────────────────────

class _NoTracksMessage extends StatelessWidget {
  const _NoTracksMessage({required this.l10n});
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: RabeSpacing.sm),
      child: Text(
        l10n.archiveNoTracks,
        style: RabeTypography.body.copyWith(
          color: Theme.of(context).brightness == Brightness.light
              ? RabeColors.subtitleLight
              : RabeColors.subtitleDark,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }
}

// ── TRACK LIST ──────────────────────────────────

class _TrackList extends StatelessWidget {
  const _TrackList({
    required this.tracks,
    required this.broadcast,
    required this.isPlaying,
  });

  final List<ArchiveTrack> tracks;
  final ArchiveBroadcast broadcast;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header.
        Text(
          l10n.archivePlaylist,
          style: RabeTypography.subtitle.copyWith(
            color: scheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: RabeSpacing.sm),

        // Track items.
        for (int i = 0; i < tracks.length; i++)
          _TrackItem(
            track: tracks[i],
            index: i + 1,
            broadcast: broadcast,
            isPlaying: isPlaying,
          ),
      ],
    );
  }
}

// ── TRACK ITEM ──────────────────────────────────

class _TrackItem extends ConsumerWidget {
  const _TrackItem({
    required this.track,
    required this.index,
    required this.broadcast,
    required this.isPlaying,
  });

  final ArchiveTrack track;
  final int index;
  final ArchiveBroadcast broadcast;
  final bool isPlaying;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final subtitleColor = Theme.of(context).brightness == Brightness.light
        ? RabeColors.subtitleLight
        : RabeColors.subtitleDark;

    // Calculate the offset into the broadcast where this track starts.
    final offset = track.offsetFrom(broadcast.startedAt);
    final offsetStr = formatDuration(offset);

    return Semantics(
      button: isPlaying,
      label:
          '${l10n.archiveTrackNumber(index)}: '
          '${track.title}, ${track.artist}'
          '${isPlaying ? ', ${l10n.archiveJumpToTrack}' : ''}',
      child: InkWell(
        borderRadius: RabeRadius.cardRadius,
        onTap: isPlaying ? () => _seekToTrack(ref, context) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: RabeSpacing.sm,
            horizontal: RabeSpacing.sm,
          ),
          child: Row(
            children: [
              // Track number.
              SizedBox(
                width: 28,
                child: Text(
                  '$index',
                  style: RabeTypography.label.copyWith(
                    color: subtitleColor,
                    fontSize: 13,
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
                      style: RabeTypography.body.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      track.artist,
                      style: RabeTypography.body.copyWith(
                        color: subtitleColor,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Timestamp offset.
              const SizedBox(width: RabeSpacing.sm),
              Text(
                offsetStr,
                style: RabeTypography.label.copyWith(
                  color: subtitleColor,
                  fontSize: 12,
                ),
              ),

              // Seek icon (only when playing).
              if (isPlaying) ...[
                const SizedBox(width: RabeSpacing.xs),
                Icon(
                  Icons.play_circle_outline,
                  size: 20,
                  color: RabeColors.accent,
                  semanticLabel: l10n.archiveJumpToTrack,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _seekToTrack(WidgetRef ref, BuildContext context) {
    final offset = track.offsetFrom(broadcast.startedAt);

    // Clamp offset to non-negative.
    final safeOffset = offset.isNegative ? Duration.zero : offset;

    final isCasting = ref.read(isCastingProvider);
    if (isCasting) {
      ref.read(castControllerProvider.notifier).seek(safeOffset);
    } else {
      final handler = ref.read(audioHandlerProvider);
      handler.seek(safeOffset);
    }

    // Announce to accessibility.
    final l10n = context.l10n;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.archiveNowPlayingTrack(track.title, track.artist)),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
