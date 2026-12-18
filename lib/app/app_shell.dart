/// App Shell — Persistent navigation wrapper with mini player.
///
/// Wraps the entire app navigation in a scaffold that shows
/// a [MiniPlayerBar] at the bottom when the user is on any
/// screen other than the full player screen.
///
/// This ensures audio controls remain accessible regardless
/// of which page is currently displayed.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/l10n_extension.dart';
import '../../features/now_playing/presentation/now_playing_providers.dart';
import '../../features/player/domain/player_state.dart';
import '../../features/player/presentation/mini_player_bar.dart';
import '../../features/player/presentation/player_providers.dart';
import '../../features/player/presentation/player_screen.dart';
import '../../features/settings/presentation/settings_providers.dart';
import '../../features/upnp_cast/presentation/cast_adopt_dialog.dart';
import '../../features/upnp_cast/presentation/cast_startup_scan.dart';
import '../../features/upnp_cast/presentation/upnp_cast_providers.dart';

/// Provider that tracks the current route for the shell.
///
/// The mini player is only shown when the user is NOT on the
/// player screen. This provider is updated by the shell's
/// navigator observer.
class _CurrentRouteIsPlayerNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  void set(bool value) => state = value;
}

final currentRouteIsPlayerProvider =
    NotifierProvider<_CurrentRouteIsPlayerNotifier, bool>(
      _CurrentRouteIsPlayerNotifier.new,
    );

/// Navigator observer that tracks whether we're on the player screen.
///
/// Only page routes count: a bottom sheet or dialog opened on top of the
/// player is still "on the player".
class _ShellRouteObserver extends NavigatorObserver {
  _ShellRouteObserver(this.ref);
  final WidgetRef ref;

  final _pages = <Route<dynamic>>[];

  bool get isOnPlayer =>
      _pages.isEmpty || _pages.last.settings.name == PlayerScreen.routeName;

  void _update({Route<dynamic>? removed, Route<dynamic>? added}) {
    final index = removed == null ? -1 : _pages.indexOf(removed);
    if (index >= 0) _pages.removeAt(index);
    if (added is PageRoute) {
      _pages.insert(index >= 0 ? index : _pages.length, added);
    }
    // Deferred: observers are notified while the navigator is building.
    Future.microtask(
      () => ref.read(currentRouteIsPlayerProvider.notifier).set(isOnPlayer),
    );
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(added: route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _update(removed: oldRoute, added: newRoute);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(removed: route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(removed: route);
}

/// The app shell — provides a persistent [MiniPlayerBar] across
/// all screens, and a [Navigator] for page transitions.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  /// Global navigator key for the shell's inner navigator.
  static final navigatorKey = GlobalKey<NavigatorState>();

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with SingleTickerProviderStateMixin {
  late final _ShellRouteObserver _observer;
  late final AnimationController _miniPlayerAnim;
  late final CurvedAnimation _sizeAnim;
  late final CurvedAnimation _fadeAnim;

  /// Tracks whether the mini player should currently be visible,
  /// so we only call forward / reverse when the value changes.
  bool _shouldShowMini = false;

  /// Whether the adopt dialog is currently shown — prevents duplicates.
  bool _adoptDialogShown = false;

  @override
  void initState() {
    super.initState();
    _observer = _ShellRouteObserver(ref);
    _miniPlayerAnim = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _sizeAnim = CurvedAnimation(
      parent: _miniPlayerAnim,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _fadeAnim = CurvedAnimation(
      parent: _miniPlayerAnim,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
    // Rebuild when the dismiss animation completes so we can remove
    // the MiniPlayerBar widget from the tree (avoids provider churn).
    _miniPlayerAnim.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && mounted) {
        setState(() {});
      }
    });

    // Kick off the startup scan for speakers already playing RaBe.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(startupScanProvider.notifier).scan();

      // Listen for scan results and show adopt dialog if devices found.
      ref.listenManual(startupScanProvider, (previous, next) {
        if (!next.hasCompleted ||
            next.devicesPlayingRabe.isEmpty ||
            _adoptDialogShown) {
          return;
        }
        _adoptDialogShown = true;
        final navContext = AppShell.navigatorKey.currentContext ?? context;
        showCastAdoptDialog(navContext, devices: next.devicesPlayingRabe);
      });
    });
  }

  @override
  void dispose() {
    _fadeAnim.dispose();
    _sizeAnim.dispose();
    _miniPlayerAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds on route changes; the observer holds the current answer.
    ref.watch(currentRouteIsPlayerProvider);
    final isOnPlayer = _observer.isOnPlayer;

    final playerState = ref.watch(effectivePlayerStateProvider);
    final isCasting = ref.watch(isCastingProvider);

    // Apply the stream quality setting to the local player.
    ref.listen(streamQualityProvider, (_, next) {
      final quality = next.value;
      if (quality != null) ref.read(audioHandlerProvider).setQuality(quality);
    });

    // Tell the user when playback fails instead of silently pausing.
    ref.listen(currentPlayerStateProvider.select((s) => s.hasError), (
      _,
      hasError,
    ) {
      if (!hasError) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.connectionError)));
    });

    // Keep notification metadata in sync — always active regardless
    // of which screen is visible.
    ref.watch(castNotificationSyncProvider);
    if (playerState.isLive) {
      ref.watch(nowPlayingNotificationSyncProvider);
    }

    // Show mini player when not on the player screen AND audio has
    // something meaningful to display (local or cast).
    final shouldShow =
        !isOnPlayer &&
        (playerState.isPlaying ||
            playerState.isLoading ||
            isCasting ||
            (playerState.status == PlayerStatus.paused &&
                (playerState.isArchive ||
                    playerState.position > Duration.zero)));

    // Drive the animation when visibility changes.
    if (shouldShow != _shouldShowMini) {
      _shouldShowMini = shouldShow;
      if (shouldShow) {
        _miniPlayerAnim.forward();
      } else {
        _miniPlayerAnim.reverse();
      }
    }

    // Route the system back gesture to the inner navigator while it has
    // something to pop; otherwise the root navigator closes the app.
    return NavigatorPopHandler<Object?>(
      onPopWithResult: (_) => AppShell.navigatorKey.currentState?.maybePop(),
      child: ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Column(
          children: [
            Expanded(
              child: Navigator(
                key: AppShell.navigatorKey,
                observers: [_observer],
                onGenerateRoute: (settings) {
                  return MaterialPageRoute<void>(
                    settings: const RouteSettings(name: PlayerScreen.routeName),
                    builder: (_) => const PlayerScreen(),
                  );
                },
              ),
            ),
            // Animate the mini player in / out. Sits below the Navigator
            // so the Scaffold drawer renders above it naturally.
            // SizeTransition smoothly grows/shrinks the layout space so
            // the Navigator resizes gradually (no jump when removed).
            if (_shouldShowMini || !_miniPlayerAnim.isDismissed)
              SizeTransition(
                sizeFactor: _sizeAnim,
                alignment: AlignmentDirectional.bottomStart,
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: MiniPlayerBar(onTap: _navigateToPlayer),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _navigateToPlayer() {
    // Pop back to the root PlayerScreen rather than replacing
    // the stack, so the back gesture continues to work.
    AppShell.navigatorKey.currentState?.popUntil((route) => route.isFirst);
  }
}
