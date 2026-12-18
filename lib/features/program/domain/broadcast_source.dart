/// Program — Broadcast source type.
///
/// Represents the current audio source from the LibreTime
/// live-info-v2 API `sources` field.
library;

import '../../../l10n/app_localizations.dart';

/// The active broadcast source determining what is currently on air.
///
/// LibreTime reports three possible sources:
/// - [liveDj] — a live DJ is broadcasting in the studio.
/// - [masterDj] — a master DJ / external source is connected.
/// - [scheduledPlay] — automated/scheduled playout (pre-recorded).
enum BroadcastSource {
  /// A live DJ is broadcasting from the studio.
  liveDj,

  /// A master DJ or external source is connected.
  masterDj,

  /// Automated scheduled playout (pre-recorded content).
  scheduledPlay;

  /// Returns the localized display label for this source.
  String label(AppLocalizations l10n) => switch (this) {
    BroadcastSource.liveDj => l10n.liveDjLabel,
    BroadcastSource.masterDj => l10n.masterDjLabel,
    BroadcastSource.scheduledPlay => l10n.scheduledPlayLabel,
  };

  /// Determines the active [BroadcastSource] from the API's `sources` map.
  ///
  /// Priority: liveDj > masterDj > scheduledPlay.
  /// Falls back to [scheduledPlay] if nothing is explicitly "on".
  static BroadcastSource fromSourcesMap({
    required String liveDj,
    required String masterDj,
    required String scheduledPlay,
  }) {
    if (liveDj.toLowerCase() == 'on') return BroadcastSource.liveDj;
    if (masterDj.toLowerCase() == 'on') return BroadcastSource.masterDj;
    return BroadcastSource.scheduledPlay;
  }
}
