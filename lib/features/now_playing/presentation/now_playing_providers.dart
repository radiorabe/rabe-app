/// Now Playing — Riverpod providers.
///
/// Exposes the now-playing stream to the UI layer via Riverpod
/// and syncs metadata to the audio notification.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../player/presentation/player_providers.dart';
import '../data/rabe_now_playing_repository.dart';
import '../domain/now_playing.dart';
import '../domain/now_playing_repository.dart';

/// Provides the [NowPlayingRepository] singleton.
final nowPlayingRepositoryProvider = Provider<NowPlayingRepository>((ref) {
  final repo = RabeNowPlayingRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

/// Streams [NowPlaying] updates to the UI.
final nowPlayingStreamProvider = StreamProvider<NowPlaying>((ref) {
  final repo = ref.watch(nowPlayingRepositoryProvider);
  return repo.nowPlayingStream;
});

/// Syncs [NowPlaying] metadata into the lock-screen / notification
/// media controls whenever the songticker data changes.
///
/// This provider must be watched (e.g. via [ref.watch] in the app
/// root or player screen) so it stays alive.
final nowPlayingNotificationSyncProvider = Provider<void>((ref) {
  final handler = ref.watch(audioHandlerProvider);

  // When casting, the cast notification sync provider handles
  // metadata and playback-state overrides — skip here to avoid
  // conflicting updates.
  if (handler.isCastActive) return;

  final nowPlayingAsync = ref.watch(nowPlayingStreamProvider);

  nowPlayingAsync.whenData((nowPlaying) {
    if (nowPlaying.isNotEmpty) {
      handler.updateNowPlayingMetadata(
        title: nowPlaying.title,
        artist: nowPlaying.subtitle,
      );
    } else {
      // Fallback: show generic branding when metadata is unavailable.
      handler.updateNowPlayingMetadata(title: 'RaBe Radio', artist: 'Live');
    }
  });
});
