/// Core — Shared archive client provider.
///
/// Exposes a single [RabeArchiveClient] instance via Riverpod
/// so that multiple features (archive browser, track history, etc.)
/// share the same HTTP client.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'rabe_archive_client.dart';

/// Provides the shared [RabeArchiveClient] singleton.
///
/// Features should use this provider instead of creating their
/// own client instances.
final archiveClientProvider = Provider<RabeArchiveClient>((ref) {
  final client = RabeArchiveClient();
  ref.onDispose(client.dispose);
  return client;
});
