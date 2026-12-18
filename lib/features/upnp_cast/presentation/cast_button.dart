/// UPnP Cast — Cast button widget.
///
/// A reusable cast icon button that can be placed in the player
/// header and mini player bar. Shows different states:
/// - Default cast icon when no device is connected
/// - Connected (filled) icon when actively casting
/// - Opens the device picker bottom sheet on tap
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/tokens.dart';
import '../../../core/utils/l10n_extension.dart';
import 'cast_device_sheet.dart';
import 'upnp_cast_providers.dart';

/// A cast icon button that adapts its appearance based on
/// the current cast state.
///
/// Place this in the player header or any toolbar. Tapping it
/// opens the [CastDeviceSheet] bottom sheet for device selection
/// or to manage the active cast session.
class CastButton extends ConsumerWidget {
  const CastButton({
    super.key,
    this.iconSize = RabeSizes.settingsIconSize,
    this.color,
  });

  /// Size of the cast icon.
  final double iconSize;

  /// Override color. If null, uses accent when connected,
  /// surface foreground otherwise.
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCasting = ref.watch(isCastingProvider);
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    final effectiveColor =
        color ?? (isCasting ? RabeColors.accent : scheme.onSurface);

    return Semantics(
      button: true,
      label: isCasting ? l10n.castConnected : l10n.castToDevice,
      child: IconButton(
        icon: Icon(
          isCasting ? Icons.cast_connected : Icons.cast,
          size: iconSize,
          color: effectiveColor,
        ),
        tooltip: isCasting ? l10n.castConnected : l10n.castToDevice,
        onPressed: () => showCastDeviceSheet(context),
      ),
    );
  }
}
