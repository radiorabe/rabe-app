/// Now Playing — Data source (RaBe stream metadata).
///
/// Polls the RaBe songticker API every ~15 seconds via
/// [RabeSongtickerClient] and caches the last known value.
library;

import 'dart:async';

import 'package:http/http.dart' as http;

import '../../../core/networking/rabe_songticker_client.dart';
import '../domain/now_playing.dart';
import '../domain/now_playing_repository.dart';

/// Concrete implementation polling songticker.rabe.ch for metadata.
class RabeNowPlayingRepository implements NowPlayingRepository {
  RabeNowPlayingRepository({
    http.Client? httpClient,
    this.pollInterval = const Duration(seconds: 15),
  }) : _client = RabeSongtickerClient(httpClient: httpClient);

  final RabeSongtickerClient _client;
  final Duration pollInterval;

  NowPlaying _lastKnown = NowPlaying.empty;
  Timer? _timer;
  final _controller = StreamController<NowPlaying>.broadcast();

  @override
  NowPlaying get lastKnown => _lastKnown;

  @override
  Stream<NowPlaying> get nowPlayingStream {
    // Start polling on first listener.
    _ensurePolling();
    return _controller.stream;
  }

  @override
  Future<NowPlaying> refresh() async {
    try {
      final nowPlaying = await _client.fetchNowPlaying();
      _update(nowPlaying);
      return nowPlaying;
    } catch (_) {
      // Silently fall back to last known value.
      // The UI shows "Live on RaBe" when metadata is empty.
    }
    return _lastKnown;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.close();
    _client.close();
  }

  // ── Private helpers ────────────────────────

  void _ensurePolling() {
    if (_timer != null && _timer!.isActive) return;

    // Initial fetch.
    refresh();

    _timer = Timer.periodic(pollInterval, (_) => refresh());
  }

  void _update(NowPlaying value) {
    if (value != _lastKnown) {
      _lastKnown = value;
      _controller.add(value);
    }
  }
}
