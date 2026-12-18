/// Track History — Bottom sheet widget.
///
/// Displays the last 20 played tracks in a modal bottom sheet.
/// Opened from the player screen when in live mode.
/// Refreshes automatically when a song changes via
/// [recentTracksProvider], and also every 30 seconds of
/// inactivity (no user taps inside the sheet).
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/tokens.dart';
import '../../../core/utils/format_helpers.dart';
import '../../../core/utils/l10n_extension.dart';
import 'track_history_providers.dart';

/// Shows the track history as a draggable bottom sheet.
///
/// Call this from the player screen to open the history popup.
void showTrackHistorySheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _TrackHistorySheet(),
  );
}

class _TrackHistorySheet extends ConsumerStatefulWidget {
  const _TrackHistorySheet();

  @override
  ConsumerState<_TrackHistorySheet> createState() => _TrackHistorySheetState();
}

class _TrackHistorySheetState extends ConsumerState<_TrackHistorySheet> {
  /// How long to wait after the last user interaction before
  /// automatically refreshing the track list.
  static const _autoRefreshDelay = Duration(seconds: 30);

  Timer? _inactivityTimer;

  @override
  void initState() {
    super.initState();
    _resetInactivityTimer();
  }

  @override
  void dispose() {
    _inactivityTimer?.cancel();
    super.dispose();
  }

  /// Resets the inactivity timer. Called whenever the user
  /// interacts with the sheet (scroll, tap, drag).
  void _resetInactivityTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer.periodic(_autoRefreshDelay, (_) {
      ref.invalidate(recentTracksProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final recentTracksAsync = ref.watch(recentTracksProvider);

    // Wrap the entire sheet in a Listener so any pointer
    // activity (scroll, tap, drag) resets the idle timer.
    return Listener(
      onPointerDown: (_) => _resetInactivityTimer(),
      onPointerMove: (_) => _resetInactivityTimer(),
      child: DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(RabeRadius.lg),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle.
                Padding(
                  padding: const EdgeInsets.only(top: RabeSpacing.sm),
                  child: Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.onSurface.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),

                // Header row.
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: RabeSpacing.lg,
                    vertical: RabeSpacing.md,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.history_rounded,
                        color: RabeColors.accent,
                        size: RabeSizes.settingsIconSize,
                        semanticLabel: l10n.trackHistoryTitle,
                      ),
                      const SizedBox(width: RabeSpacing.sm),
                      Expanded(
                        child: Text(
                          l10n.trackHistoryTitle,
                          style: RabeTypography.title.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      // Close button.
                      Semantics(
                        button: true,
                        label: l10n.trackHistoryClose,
                        child: IconButton(
                          icon: const Icon(Icons.close_rounded),
                          iconSize: RabeSizes.settingsIconSize,
                          tooltip: l10n.trackHistoryClose,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ),
                    ],
                  ),
                ),

                Divider(height: 1, color: scheme.borderColor),

                // Track list.
                Expanded(
                  child: recentTracksAsync.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(RabeSpacing.xl),
                        child: CircularProgressIndicator(
                          color: RabeColors.accent,
                          strokeWidth: 3,
                        ),
                      ),
                    ),
                    error: (error, _) => Center(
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
                              l10n.trackHistoryError,
                              style: RabeTypography.subtitle.copyWith(
                                color: scheme.onSurface,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: RabeSpacing.md),
                            TextButton(
                              onPressed: () =>
                                  ref.invalidate(recentTracksProvider),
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
                    ),
                    data: (tracks) {
                      if (tracks.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(RabeSpacing.lg),
                            child: Text(
                              l10n.trackHistoryEmpty,
                              style: RabeTypography.subtitle.copyWith(
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.light
                                    ? RabeColors.subtitleLight
                                    : RabeColors.subtitleDark,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(
                          vertical: RabeSpacing.sm,
                        ),
                        itemCount: tracks.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          indent: RabeSpacing.lg + 40 + RabeSpacing.md,
                          color: scheme.onSurface.withValues(alpha: 0.06),
                        ),
                        itemBuilder: (context, index) {
                          final track = tracks[index];
                          return _TrackHistoryTile(track: track, index: index);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// A single row in the track history list.
class _TrackHistoryTile extends StatelessWidget {
  const _TrackHistoryTile({required this.track, required this.index});

  final dynamic track;
  final int index;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final subtitleColor = Theme.of(context).brightness == Brightness.light
        ? RabeColors.subtitleLight
        : RabeColors.subtitleDark;

    final title = (track.title as String).isNotEmpty
        ? track.title as String
        : context.l10n.unknownShow;
    final artist = (track.artist as String).isNotEmpty
        ? track.artist as String
        : null;
    final time = formatTime(track.startedAt as DateTime);

    return Semantics(
      label:
          '$title'
          '${artist != null ? ', $artist' : ''}'
          ', $time',
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RabeSpacing.lg,
          vertical: RabeSpacing.sm + 2,
        ),
        child: Row(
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
                ],
              ),
            ),

            const SizedBox(width: RabeSpacing.sm),

            // Time.
            Text(
              time,
              style: RabeTypography.label.copyWith(
                color: subtitleColor,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
