/// Queer Mode — Riverpod providers.
///
/// Watches the now-playing stream and activates queer mode
/// when the current show name matches a predefined trigger.
/// The mode deactivates automatically when the show ends.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../now_playing/presentation/now_playing_providers.dart';
import '../domain/queer_mode_triggers.dart';

/// Whether queer mode (rainbow theme) is currently active.
///
/// Returns `true` when the current live show matches one of
/// the names in [queerModeShowTriggers].
final queerModeActiveProvider = Provider<bool>((ref) {
  final nowPlayingAsync = ref.watch(nowPlayingStreamProvider);

  return nowPlayingAsync.when(
    data: (nowPlaying) {
      final show = nowPlaying.show?.toLowerCase() ?? '';
      final title = nowPlaying.title.toLowerCase();

      // Check both show name and title for trigger words.
      for (final trigger in queerModeShowTriggers) {
        final t = trigger.toLowerCase();
        if (show.contains(t) || title.contains(t)) {
          return true;
        }
      }
      return false;
    },
    loading: () => false,
    error: (_, _) => false,
  );
});
