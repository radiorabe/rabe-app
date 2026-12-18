/// Archive — Browse screen.
///
/// Lets users browse past broadcasts from the RAAR archive at
/// archiv.rabe.ch. Workflow:
///
///   1. Select a date (calendar picker)
///   2. Browse the day's program (list of broadcasts)
///   3. Tap a broadcast to expand details
///   4. Play audio if available
///
/// Design aligned with rabe.ch: editorial, bold, generous whitespace.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/rabe_drawer.dart';
import '../../../core/design_system/components/rabe_error_view.dart';
import '../../../core/design_system/components/pressable_scale.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/utils/format_helpers.dart';
import '../../../core/utils/l10n_extension.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/archive_broadcast.dart';
import 'archive_providers.dart';
import 'broadcast_detail_screen.dart';

/// The archive browsing screen.
class ArchiveScreen extends ConsumerWidget {
  const ArchiveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;

    return Scaffold(
      drawer: const RabeDrawer(currentRoute: RabeRoute.archive),
      body: SafeArea(
        child: Column(
          children: [
            _ArchiveHeader(l10n: l10n),
            _DateSelector(l10n: l10n),
            Expanded(
              child: GestureDetector(
                onHorizontalDragEnd: (details) {
                  final velocity = details.primaryVelocity ?? 0;
                  final selectedDate = ref.read(archiveSelectedDateProvider);
                  final now = DateTime.now();
                  final today = DateTime(now.year, now.month, now.day);
                  // Swipe left → next day, swipe right → previous day.
                  if (velocity < -200 && selectedDate.isBefore(today)) {
                    ref
                        .read(archiveSelectedDateProvider.notifier)
                        .set(selectedDate.add(const Duration(days: 1)));
                  } else if (velocity > 200) {
                    ref
                        .read(archiveSelectedDateProvider.notifier)
                        .set(selectedDate.subtract(const Duration(days: 1)));
                  }
                },
                child: const _BroadcastList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// HEADER
// ──────────────────────────────────────────────

class _ArchiveHeader extends StatelessWidget {
  const _ArchiveHeader({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(
        top: RabeSpacing.md,
        bottom: RabeSpacing.sm,
        left: RabeSpacing.lg,
        right: RabeSpacing.lg,
      ),
      child: Row(
        children: [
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
          Text(
            l10n.archive,
            style: RabeTypography.title.copyWith(color: scheme.onSurface),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// DATE SELECTOR
// ──────────────────────────────────────────────

class _DateSelector extends ConsumerWidget {
  const _DateSelector({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(archiveSelectedDateProvider);
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: RabeSpacing.lg,
        vertical: RabeSpacing.sm,
      ),
      child: Row(
        children: [
          // Previous day button.
          Semantics(
            button: true,
            label: l10n.archivePreviousDay,
            child: IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () {
                ref
                    .read(archiveSelectedDateProvider.notifier)
                    .set(selectedDate.subtract(const Duration(days: 1)));
              },
            ),
          ),

          // Date display / picker trigger.
          Expanded(
            child: Semantics(
              button: true,
              label: l10n.archiveSelectDate,
              child: InkWell(
                borderRadius: RabeRadius.cardRadius,
                onTap: () => _showDatePicker(context, ref, selectedDate),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: RabeSpacing.sm),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: RabeRadius.cardRadius,
                    border: Border.all(
                      color: scheme.onSurface.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      _formatDate(context, selectedDate),
                      style: RabeTypography.subtitle.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Next day button (disabled if already today).
          Semantics(
            button: true,
            label: l10n.archiveNextDay,
            child: IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: _isToday(selectedDate)
                  ? null
                  : () {
                      ref
                          .read(archiveSelectedDateProvider.notifier)
                          .set(selectedDate.add(const Duration(days: 1)));
                    },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showDatePicker(
    BuildContext context,
    WidgetRef ref,
    DateTime current,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      ref.read(archiveSelectedDateProvider.notifier).set(picked);
    }
  }

  String _formatDate(BuildContext context, DateTime date) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final dateOnly = DateTime(date.year, date.month, date.day);

    String prefix = '';
    if (dateOnly == today) {
      prefix = '${l10n.today} – ';
    } else if (dateOnly == yesterday) {
      prefix = '${l10n.archiveYesterday} – ';
    }

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$prefix$day.$month.${date.year}';
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }
}

// ──────────────────────────────────────────────
// BROADCAST LIST
// ──────────────────────────────────────────────

class _BroadcastList extends ConsumerWidget {
  const _BroadcastList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final broadcastsAsync = ref.watch(archiveBroadcastsProvider);
    final l10n = context.l10n;

    return broadcastsAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: RabeColors.accent),
      ),
      error: (error, _) => RabeErrorView(
        message: l10n.connectionError,
        retryLabel: l10n.retry,
        onRetry: () => ref.invalidate(archiveBroadcastsProvider),
      ),
      data: (broadcasts) {
        if (broadcasts.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(RabeSpacing.xl),
              child: Text(
                l10n.archiveNoBroadcasts,
                style: RabeTypography.subtitle.copyWith(
                  color: Theme.of(context).brightness == Brightness.light
                      ? RabeColors.subtitleLight
                      : RabeColors.subtitleDark,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(
            horizontal: RabeSpacing.lg,
            vertical: RabeSpacing.sm,
          ),
          itemCount: broadcasts.length,
          itemBuilder: (context, index) {
            return _BroadcastCard(broadcast: broadcasts[index]);
          },
        );
      },
    );
  }
}

// ──────────────────────────────────────────────
// BROADCAST CARD (expandable)
// ──────────────────────────────────────────────

class _BroadcastCard extends StatelessWidget {
  const _BroadcastCard({required this.broadcast});

  final ArchiveBroadcast broadcast;

  void _onTap(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BroadcastDetailScreen(broadcast: broadcast),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsets.only(bottom: RabeSpacing.sm),
      child: Semantics(
        button: true,
        label:
            '${broadcast.label}, ${broadcast.timeRange}'
            '${broadcast.audioAccess ? ', ${l10n.archiveAudioAvailable}' : ''}'
            ', ${l10n.archiveShowPage}',
        child: PressableScale(
          onTap: () => _onTap(context),
          child: Container(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: RabeRadius.cardRadius,
              border: Border.all(color: scheme.borderColor),
            ),
            child: Padding(
              padding: const EdgeInsets.all(RabeSpacing.md),
              child: Row(
                children: [
                  // Time label.
                  Text(
                    formatTime(broadcast.startedAt),
                    style: RabeTypography.label.copyWith(
                      color: RabeColors.accent,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: RabeSpacing.md),

                  // Show name and time range.
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          broadcast.label,
                          style: RabeTypography.subtitle.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          broadcast.timeRange,
                          style: RabeTypography.body.copyWith(
                            color:
                                Theme.of(context).brightness == Brightness.light
                                ? RabeColors.subtitleLight
                                : RabeColors.subtitleDark,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Audio badge.
                  if (broadcast.audioAccess)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: RabeSpacing.sm,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: RabeColors.accent.withValues(alpha: 0.12),
                        borderRadius: RabeRadius.pillRadius,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.headphones,
                            size: 14,
                            color: RabeColors.accent,
                            semanticLabel: l10n.archiveAudioAvailable,
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(width: RabeSpacing.xs),
                  Icon(
                    Icons.chevron_right,
                    color: scheme.onSurface.withValues(alpha: 0.4),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
