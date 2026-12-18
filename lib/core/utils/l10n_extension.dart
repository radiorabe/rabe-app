/// Localization convenience extension.
///
/// Provides `context.l10n` shorthand so widgets never
/// need to write the full `AppLocalizations.of(context)`.
library;

import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';

/// Shorthand to access localized strings.
extension LocalizationExtension on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
