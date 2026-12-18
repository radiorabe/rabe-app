/// RaBe Drawer — shared navigation drawer.
///
/// Provides consistent side-drawer navigation across all screens.
/// Extensible: add new items here for future pages (Archive, etc.).
///
/// Design aligned with rabe.ch: editorial, bold, generous whitespace.
library;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_shell.dart';
import '../../../core/utils/l10n_extension.dart';
import '../../../features/archive/presentation/archive_screen.dart';
import '../../../features/history/presentation/history_screen.dart';
import '../../../features/playlists/presentation/playlists_screen.dart';
import '../../../features/program/presentation/program_screen.dart';
import '../../../features/settings/presentation/settings_screen.dart';
import '../tokens.dart';
import 'rabe_logo.dart';

/// The shared navigation drawer used across all app screens.
///
/// Navigates between screens using [Navigator.pushReplacement]
/// so screens swap rather than stack (except when already on
/// the target screen, in which case the drawer simply closes).
class RabeDrawer extends StatelessWidget {
  const RabeDrawer({super.key, required this.currentRoute});

  /// Identifies which screen is currently active, so we can
  /// highlight it and avoid unnecessary navigation.
  final RabeRoute currentRoute;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Drawer header ────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(
                RabeSpacing.lg,
                RabeSpacing.xl,
                RabeSpacing.lg,
                RabeSpacing.md,
              ),
              child: Row(
                children: [
                  RabeLogo(size: 32, semanticLabel: l10n.appTitle),
                  const SizedBox(width: RabeSpacing.sm),
                  Text(
                    'RaBe',
                    style: RabeTypography.title.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),

            Divider(color: scheme.borderColor, height: 1),

            const SizedBox(height: RabeSpacing.sm),

            // ── Navigation items ─────────────
            _DrawerItem(
              icon: Icons.play_circle_outline,
              label: l10n.nowPlaying,
              isActive: currentRoute == RabeRoute.player,
              onTap: () => _navigateTo(context, RabeRoute.player),
            ),

            _DrawerItem(
              icon: Icons.calendar_today_outlined,
              label: l10n.program,
              isActive: currentRoute == RabeRoute.program,
              onTap: () => _navigateTo(context, RabeRoute.program),
            ),

            _DrawerItem(
              icon: Icons.library_music_outlined,
              label: l10n.archive,
              isActive: currentRoute == RabeRoute.archive,
              onTap: () => _navigateTo(context, RabeRoute.archive),
            ),

            _DrawerItem(
              icon: Icons.history_rounded,
              label: l10n.history,
              isActive: currentRoute == RabeRoute.history,
              onTap: () => _navigateTo(context, RabeRoute.history),
            ),

            _DrawerItem(
              icon: Icons.queue_music_rounded,
              label: l10n.playlists,
              isActive: currentRoute == RabeRoute.playlists,
              onTap: () => _navigateTo(context, RabeRoute.playlists),
            ),

            _DrawerItem(
              icon: Icons.settings_outlined,
              label: l10n.settings,
              isActive: currentRoute == RabeRoute.settings,
              onTap: () => _navigateTo(context, RabeRoute.settings),
            ),

            const Spacer(),

            // ── Footer — e.g. link to rabe.ch ──
            Divider(color: scheme.borderColor, height: 1),

            _DrawerItem(
              icon: Icons.open_in_new,
              label: l10n.visitRabeCh,
              isActive: false,
              onTap: () {
                Navigator.of(context).pop();
                launchUrl(
                  Uri.parse('https://rabe.ch'),
                  mode: LaunchMode.externalApplication,
                );
              },
            ),

            const SizedBox(height: RabeSpacing.sm),
          ],
        ),
      ),
    );
  }

  void _navigateTo(BuildContext context, RabeRoute route) {
    // Close the drawer first.
    Navigator.of(context).pop();

    // If already on this route, do nothing.
    if (route == currentRoute) return;

    // Use the shell's navigator so the mini player persists.
    final nav = AppShell.navigatorKey.currentState;
    if (nav == null) return;

    if (route == RabeRoute.player) {
      // Pop back to the root PlayerScreen.
      nav.popUntil((route) => route.isFirst);
      return;
    }

    final String routeName;
    final Widget target;
    switch (route) {
      case RabeRoute.player:
        // Already handled above.
        return;
      case RabeRoute.program:
        routeName = '/program';
        target = const ProgramScreen();
      case RabeRoute.archive:
        routeName = '/archive';
        target = const ArchiveScreen();
      case RabeRoute.history:
        routeName = '/history';
        target = const HistoryScreen();
      case RabeRoute.playlists:
        routeName = '/playlists';
        target = const PlaylistsScreen();
      case RabeRoute.settings:
        routeName = '/settings';
        target = const SettingsScreen();
    }

    // Pop to the root PlayerScreen, then push the new screen on
    // top. This keeps the back gesture working: swiping back
    // returns to the player instead of closing the app.
    nav.popUntil((route) => route.isFirst);
    nav.push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: routeName),
        builder: (_) => target,
      ),
    );
  }
}

/// Identifies the currently active screen for drawer highlighting.
enum RabeRoute { player, program, archive, playlists, history, settings }

/// A single item in the navigation drawer.
///
/// Ensures ≥48×48 tap target and semantic labeling.
/// Active item is highlighted with the accent color.
class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = isActive ? RabeColors.accent : scheme.onSurface;

    return Semantics(
      button: true,
      label: label,
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(
          label,
          style: RabeTypography.subtitle.copyWith(
            color: color,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        selected: isActive,
        selectedTileColor: RabeColors.accent.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(borderRadius: RabeRadius.cardRadius),
        contentPadding: const EdgeInsets.symmetric(horizontal: RabeSpacing.lg),
        minTileHeight: RabeSizes.minTapTarget,
        onTap: onTap,
      ),
    );
  }
}
