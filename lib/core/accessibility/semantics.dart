/// Accessibility helpers.
///
/// Centralised semantic utilities so every feature
/// produces consistent, accessible output.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';

/// Convenience extension for common accessibility patterns.
extension RabeSemantics on Widget {
  /// Wraps this widget in a [Semantics] node with the given label.
  Widget withSemanticLabel(String label) {
    return Semantics(label: label, child: this);
  }

  /// Marks this widget as a live region so screen readers
  /// announce changes automatically (e.g. "Now Playing" updates).
  Widget asLiveRegion({String? label}) {
    return Semantics(liveRegion: true, label: label, child: this);
  }
}

/// Announces a text string to assistive technologies.
///
/// Use this when metadata changes (e.g. new song title) so
/// screen readers inform the user without focus change.
Future<void> announceToAccessibility(
  BuildContext context,
  String message,
) async {
  final view = View.of(context);
  await SemanticsService.sendAnnouncement(
    view,
    message,
    Directionality.of(context),
  );
}
