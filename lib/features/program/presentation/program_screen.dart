/// Program — Calendar-style schedule screen.
///
/// Displays the full RaBe program schedule in a calendar view:
///
/// ┌─────────────────────────────────────┐
/// │  ←  Program                         │  ← Header
/// ├─────────────────────────────────────┤
/// │  [Mo] [Di] [Mi] [Do] [Fr] [Sa] [So]│  ← Horizontal day selector
/// ├─────────────────────────────────────┤
/// │  ┌─ 08:00 ──────────────────────┐   │
/// │  │  der Morgen                  │   │  ← Timeline blocks
/// │  └──────────────────────────────┘   │
/// │  ┌─ 11:00 ──────────────────────┐   │
/// │  │  RaBe-Info                   │   │
/// │  └──────────────────────────────┘   │
/// │  ...                                │
/// └─────────────────────────────────────┘
///
/// Design aligned with rabe.ch: editorial, bold, high-contrast.
/// Current show highlighted with accent. Tapping opens rabe.ch.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design_system/components/rabe_drawer.dart';
import '../../../core/design_system/components/pressable_scale.dart';
import '../../../core/design_system/components/rabe_error_view.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/utils/format_helpers.dart';
import '../../../core/utils/l10n_extension.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/broadcast_source.dart';
import '../domain/program_schedule.dart';
import '../domain/show.dart';
import 'program_providers.dart';

/// Screen displaying the program schedule in a calendar view.
class ProgramScreen extends ConsumerWidget {
  const ProgramScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheduleAsync = ref.watch(programScheduleProvider);
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      drawer: const RabeDrawer(currentRoute: RabeRoute.program),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ─────────────────────
            _ProgramHeader(l10n: l10n, scheme: scheme),

            // ── Content ────────────────────
            Expanded(
              child: scheduleAsync.when(
                // Keep the last schedule on screen if a refresh fails.
                skipError: true,
                data: (schedule) =>
                    _CalendarView(schedule: schedule, l10n: l10n),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => RabeErrorView(
                  message: l10n.connectionError,
                  retryLabel: l10n.retry,
                  onRetry: () => ref.invalidate(programScheduleProvider),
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
// HEADER
// ──────────────────────────────────────────────

class _ProgramHeader extends StatelessWidget {
  const _ProgramHeader({required this.l10n, required this.scheme});

  final AppLocalizations l10n;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: RabeSpacing.sm,
        right: RabeSpacing.lg,
        top: RabeSpacing.md,
        bottom: RabeSpacing.xs,
      ),
      child: Row(
        children: [
          // Hamburger menu — opens the navigation drawer.
          Semantics(
            button: true,
            label: l10n.openNavigation,
            child: IconButton(
              icon: const Icon(Icons.menu),
              tooltip: l10n.openNavigation,
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),

          const SizedBox(width: RabeSpacing.xs),

          // Screen title — editorial, bold.
          Text(
            l10n.program,
            style: RabeTypography.title.copyWith(color: scheme.onSurface),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// CALENDAR VIEW
// ──────────────────────────────────────────────

class _CalendarView extends StatefulWidget {
  const _CalendarView({required this.schedule, required this.l10n});

  final ProgramSchedule schedule;
  final AppLocalizations l10n;

  @override
  State<_CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<_CalendarView> {
  late final Map<DateTime, List<Show>> _groupedShows;
  late final List<DateTime> _days;
  late int _selectedDayIndex;
  final ScrollController _timelineScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _groupedShows = _groupByDay(widget.schedule.allShows);
    _days = _groupedShows.keys.toList()..sort();

    // Default to today, or the first day with shows.
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _selectedDayIndex = _days.indexWhere((d) => d == today);
    if (_selectedDayIndex < 0) {
      // Fall back to the closest future day, or the last available.
      _selectedDayIndex = _days.indexWhere((d) => !d.isBefore(today));
      if (_selectedDayIndex < 0) _selectedDayIndex = 0;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrentShow();
    });
  }

  @override
  void dispose() {
    _timelineScrollController.dispose();
    super.dispose();
  }

  void _scrollToCurrentShow() {
    final shows = _showsForSelectedDay;
    if (shows.isEmpty || !_timelineScrollController.hasClients) return;

    // Find the currently airing show.
    final onAirIndex = shows.indexWhere((s) => s.isOnAir);
    if (onAirIndex < 0) return;

    // Each show tile is approximately 88px high.
    const tileHeight = 88.0;
    final targetOffset = onAirIndex * tileHeight;
    final maxScroll = _timelineScrollController.position.maxScrollExtent;
    _timelineScrollController.animateTo(
      targetOffset.clamp(0.0, maxScroll),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  List<Show> get _showsForSelectedDay {
    if (_days.isEmpty) return [];
    return _groupedShows[_days[_selectedDayIndex]] ?? [];
  }

  void _selectDay(int index) {
    setState(() => _selectedDayIndex = index);
    // Reset scroll for new day.
    if (_timelineScrollController.hasClients) {
      _timelineScrollController.jumpTo(0);
    }
    // Scroll to current show if it's today.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrentShow();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_days.isEmpty) {
      return Center(
        child: Text(
          widget.l10n.noProgramData,
          style: RabeTypography.body.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      );
    }

    return Column(
      children: [
        // ── Day selector strip ───────────
        _DaySelector(
          days: _days,
          selectedIndex: _selectedDayIndex,
          l10n: widget.l10n,
          onDaySelected: _selectDay,
        ),

        // ── Timeline (swipe left/right to change day) ──
        Expanded(
          child: GestureDetector(
            onHorizontalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0;
              // Swipe left → next day, swipe right → previous day.
              if (velocity < -200 && _selectedDayIndex < _days.length - 1) {
                _selectDay(_selectedDayIndex + 1);
              } else if (velocity > 200 && _selectedDayIndex > 0) {
                _selectDay(_selectedDayIndex - 1);
              }
            },
            child: _Timeline(
              shows: _showsForSelectedDay,
              scrollController: _timelineScrollController,
              l10n: widget.l10n,
              broadcastSource: widget.schedule.broadcastSource,
            ),
          ),
        ),
      ],
    );
  }

  Map<DateTime, List<Show>> _groupByDay(List<Show> shows) {
    final map = <DateTime, List<Show>>{};
    for (final show in shows) {
      final dayKey = DateTime(
        show.starts.year,
        show.starts.month,
        show.starts.day,
      );
      map.putIfAbsent(dayKey, () => []).add(show);
    }
    return map;
  }
}

// ──────────────────────────────────────────────
// DAY SELECTOR STRIP
// ──────────────────────────────────────────────

class _DaySelector extends StatefulWidget {
  const _DaySelector({
    required this.days,
    required this.selectedIndex,
    required this.l10n,
    required this.onDaySelected,
  });

  final List<DateTime> days;
  final int selectedIndex;
  final AppLocalizations l10n;
  final ValueChanged<int> onDaySelected;

  @override
  State<_DaySelector> createState() => _DaySelectorState();
}

class _DaySelectorState extends State<_DaySelector> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToSelected();
    });
  }

  @override
  void didUpdateWidget(covariant _DaySelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToSelected();
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSelected() {
    if (!_scrollController.hasClients) return;
    // Chip is 56px wide + 8px right margin = 64px per item.
    // ListView has 16px horizontal padding.
    const chipWidth = 56.0;
    const chipMargin = RabeSpacing.sm; // 8
    const listPadding = RabeSpacing.md; // 16
    const itemExtent = chipWidth + chipMargin;

    final screenWidth = MediaQuery.of(context).size.width;
    // Center the selected chip within the visible area.
    final targetOffset =
        listPadding +
        widget.selectedIndex * itemExtent -
        (screenWidth - chipWidth) / 2;
    final maxScroll = _scrollController.position.maxScrollExtent;
    _scrollController.animateTo(
      targetOffset.clamp(0.0, maxScroll),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: scheme.borderColor)),
      ),
      child: SizedBox(
        height: 80,
        child: ListView.builder(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: RabeSpacing.md,
            vertical: RabeSpacing.sm,
          ),
          itemCount: widget.days.length,
          itemBuilder: (context, index) {
            final day = widget.days[index];
            final isSelected = index == widget.selectedIndex;
            final isToday = day == today;

            return Padding(
              padding: const EdgeInsets.only(right: RabeSpacing.sm),
              child: _DayChip(
                date: day,
                isSelected: isSelected,
                isToday: isToday,
                l10n: widget.l10n,
                onTap: () => widget.onDaySelected(index),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// DAY CHIP
// ──────────────────────────────────────────────

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.date,
    required this.isSelected,
    required this.isToday,
    required this.l10n,
    required this.onTap,
  });

  final DateTime date;
  final bool isSelected;
  final bool isToday;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final bgColor = isSelected ? RabeColors.accent : Colors.transparent;
    final textColor = isSelected ? Colors.white : scheme.onSurface;
    final dayNumberColor = isSelected
        ? Colors.white
        : isToday
        ? RabeColors.accent
        : scheme.onSurface;

    final weekdayShort = _weekdayShort(date.weekday, l10n);
    final dayNumber = date.day.toString();

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$weekdayShort ${date.day}${isToday ? ', ${l10n.today}' : ''}',
      child: Material(
        color: bgColor,
        borderRadius: RabeRadius.cardRadius,
        child: InkWell(
          borderRadius: RabeRadius.cardRadius,
          onTap: onTap,
          child: SizedBox(
            width: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  weekdayShort,
                  style: RabeTypography.label.copyWith(
                    color: textColor.withValues(alpha: isSelected ? 0.9 : 0.6),
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dayNumber,
                  style: RabeTypography.subtitle.copyWith(
                    color: dayNumberColor,
                    fontWeight: isToday || isSelected
                        ? FontWeight.w800
                        : FontWeight.w600,
                    fontSize: 18,
                  ),
                ),
                // Today dot indicator.
                if (isToday && !isSelected)
                  Container(
                    margin: const EdgeInsets.only(top: 3),
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: RabeColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _weekdayShort(int weekday, AppLocalizations l10n) {
    // Short 2-letter abbreviations, locale-aware.
    final full = _weekdayName(weekday, l10n);
    return full.length >= 2 ? full.substring(0, 2).toUpperCase() : full;
  }

  String _weekdayName(int weekday, AppLocalizations l10n) {
    switch (weekday) {
      case DateTime.monday:
        return l10n.monday;
      case DateTime.tuesday:
        return l10n.tuesday;
      case DateTime.wednesday:
        return l10n.wednesday;
      case DateTime.thursday:
        return l10n.thursday;
      case DateTime.friday:
        return l10n.friday;
      case DateTime.saturday:
        return l10n.saturday;
      case DateTime.sunday:
        return l10n.sunday;
      default:
        return '';
    }
  }
}

// ──────────────────────────────────────────────
// TIMELINE
// ──────────────────────────────────────────────

class _Timeline extends StatelessWidget {
  const _Timeline({
    required this.shows,
    required this.scrollController,
    required this.l10n,
    required this.broadcastSource,
  });

  final List<Show> shows;
  final ScrollController scrollController;
  final AppLocalizations l10n;
  final BroadcastSource broadcastSource;

  @override
  Widget build(BuildContext context) {
    if (shows.isEmpty) {
      return Center(
        child: Text(
          l10n.noProgramData,
          style: RabeTypography.body.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      );
    }

    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.only(
        top: RabeSpacing.md,
        bottom: RabeSpacing.xxl,
      ),
      itemCount: shows.length,
      itemBuilder: (context, index) {
        final show = shows[index];
        final isFirst = index == 0;
        final isLast = index == shows.length - 1;

        return _TimelineEntry(
          show: show,
          l10n: l10n,
          isFirst: isFirst,
          isLast: isLast,
          broadcastSource: broadcastSource,
        );
      },
    );
  }
}

// ──────────────────────────────────────────────
// TIMELINE ENTRY (single show row)
// ──────────────────────────────────────────────

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({
    required this.show,
    required this.l10n,
    required this.isFirst,
    required this.isLast,
    required this.broadcastSource,
  });

  final Show show;
  final AppLocalizations l10n;
  final bool isFirst;
  final bool isLast;
  final BroadcastSource broadcastSource;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isOnAir = show.isOnAir;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: RabeSpacing.lg),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Left: time + timeline rail ──
            _TimelineRail(
              time: formatTime(show.starts),
              isOnAir: isOnAir,
              isFirst: isFirst,
              isLast: isLast,
            ),

            const SizedBox(width: RabeSpacing.md),

            // ── Right: show block (only this is tappable) ──
            Expanded(
              child: _ShowBlock(
                show: show,
                isOnAir: isOnAir,
                scheme: scheme,
                l10n: l10n,
                broadcastSource: broadcastSource,
                onTap: show.hasUrl ? () => _openShowUrl(context) : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openShowUrl(BuildContext context) async {
    if (!show.hasUrl) return;
    final uri = Uri.parse(show.url!);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

// ──────────────────────────────────────────────
// TIMELINE RAIL (vertical line + time label + dot)
// ──────────────────────────────────────────────

class _TimelineRail extends StatelessWidget {
  const _TimelineRail({
    required this.time,
    required this.isOnAir,
    required this.isFirst,
    required this.isLast,
  });

  final String time;
  final bool isOnAir;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final railColor = scheme.onSurface.withValues(alpha: 0.12);
    final dotColor = isOnAir ? RabeColors.accent : railColor;

    return SizedBox(
      width: 52,
      child: Column(
        children: [
          // Time label at the top.
          Text(
            time,
            style: RabeTypography.label.copyWith(
              color: isOnAir
                  ? RabeColors.accent
                  : scheme.onSurface.withValues(alpha: 0.5),
              fontWeight: isOnAir ? FontWeight.w800 : FontWeight.w600,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 4),

          // Dot on the rail.
          Container(
            width: isOnAir ? 12 : 8,
            height: isOnAir ? 12 : 8,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
              border: isOnAir
                  ? Border.all(
                      color: RabeColors.accent.withValues(alpha: 0.3),
                      width: 3,
                    )
                  : null,
            ),
          ),

          // Vertical rail line.
          Expanded(
            child: Container(
              width: 2,
              color: isLast ? Colors.transparent : railColor,
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// SHOW BLOCK (content card in the timeline)
// ──────────────────────────────────────────────

class _ShowBlock extends StatelessWidget {
  const _ShowBlock({
    required this.show,
    required this.isOnAir,
    required this.scheme,
    required this.l10n,
    required this.broadcastSource,
    this.onTap,
  });

  final Show show;
  final bool isOnAir;
  final ColorScheme scheme;
  final AppLocalizations l10n;
  final BroadcastSource broadcastSource;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: show.hasUrl,
      label:
          '${show.name}, '
          '${formatTime(show.starts)} – ${formatTime(show.ends)}'
          '${isOnAir ? ', ${l10n.onAirNow}' : ''}'
          '${show.genre.isNotEmpty ? ', ${show.genre}' : ''}',
      child: PressableScale(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: RabeSpacing.sm),
          padding: const EdgeInsets.symmetric(
            horizontal: RabeSpacing.md,
            vertical: RabeSpacing.md - 2,
          ),
          decoration: BoxDecoration(
            color: isOnAir
                ? RabeColors.accent.withValues(alpha: 0.10)
                : scheme.surface,
            borderRadius: RabeRadius.cardRadius,
            border: isOnAir
                ? Border.all(
                    color: RabeColors.accent.withValues(alpha: 0.35),
                    width: 1.5,
                  )
                : Border.all(color: scheme.onSurface.withValues(alpha: 0.06)),
          ),
          child: Row(
            children: [
              // Show info.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Show name.
                    Row(
                      children: [
                        if (isOnAir) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: RabeColors.accent,
                              borderRadius: BorderRadius.circular(
                                RabeRadius.sm,
                              ),
                            ),
                            child: Text(
                              broadcastSource.label(l10n),
                              style: RabeTypography.badge.copyWith(
                                color: Colors.white,
                                fontSize: 9,
                              ),
                            ),
                          ),
                          const SizedBox(width: RabeSpacing.sm),
                        ],
                        Expanded(
                          child: Text(
                            show.name,
                            style: RabeTypography.subtitle.copyWith(
                              color: scheme.onSurface,
                              fontWeight: isOnAir
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 4),

                    // Time range + genre.
                    Row(
                      children: [
                        Text(
                          '${formatTime(show.starts)} – ${formatTime(show.ends)}',
                          style: RabeTypography.label.copyWith(
                            color: scheme.hintColor,
                            fontWeight: FontWeight.w400,
                            fontSize: 12,
                          ),
                        ),
                        if (show.genre.isNotEmpty) ...[
                          Text(
                            '  ·  ',
                            style: RabeTypography.label.copyWith(
                              color: scheme.onSurface.withValues(alpha: 0.3),
                              fontSize: 12,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              show.genre,
                              style: RabeTypography.label.copyWith(
                                color: scheme.hintColor,
                                fontWeight: FontWeight.w400,
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // Chevron if tappable.
              if (show.hasUrl)
                Padding(
                  padding: const EdgeInsets.only(left: RabeSpacing.sm),
                  child: Icon(
                    Icons.chevron_right,
                    color: scheme.onSurface.withValues(alpha: 0.25),
                    size: 20,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
