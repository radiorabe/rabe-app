/// UPnP Cast — Adopt device dialog.
///
/// Shown at app startup when one or more speakers on the local
/// network are detected as already streaming RaBe. Offers the
/// user a choice to take control of a device without
/// interrupting its playback.
///
/// - Single device: shows a confirmation prompt with the device
///   name and a "Take control" / "Not now" choice.
/// - Multiple devices: shows a list for the user to pick which
///   speaker to control, with a dismiss option.
///
/// Design aligned with rabe.ch: bold headline, accent highlights,
/// generous spacing, rounded corners.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/tokens.dart';
import '../../../core/networking/archive_client_provider.dart';
import '../../../core/utils/l10n_extension.dart';
import '../../player/presentation/player_providers.dart';
import '../domain/cast_state.dart';
import '../domain/upnp_device.dart';
import 'cast_startup_scan.dart';
import 'upnp_cast_providers.dart';

/// Shows the adopt-device dialog when speakers are streaming RaBe.
///
/// Returns the adopted [DetectedRabeDevice], or `null` if dismissed.
Future<DetectedRabeDevice?> showCastAdoptDialog(
  BuildContext context, {
  required List<DetectedRabeDevice> devices,
}) {
  return showDialog<DetectedRabeDevice>(
    context: context,
    barrierDismissible: true,
    builder: (_) => _CastAdoptDialog(devices: devices),
  );
}

class _CastAdoptDialog extends ConsumerWidget {
  const _CastAdoptDialog({required this.devices});

  final List<DetectedRabeDevice> devices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final isMultiple = devices.length > 1;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: RabeRadius.cardRadius),
      backgroundColor: scheme.surface,
      titlePadding: const EdgeInsets.fromLTRB(
        RabeSpacing.lg,
        RabeSpacing.lg,
        RabeSpacing.lg,
        RabeSpacing.xs,
      ),
      contentPadding: const EdgeInsets.fromLTRB(
        RabeSpacing.lg,
        RabeSpacing.xs,
        RabeSpacing.lg,
        RabeSpacing.sm,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        RabeSpacing.lg,
        RabeSpacing.xs,
        RabeSpacing.lg,
        RabeSpacing.md,
      ),

      // ── Title ─────────────────────────
      title: Row(
        children: [
          Icon(
            Icons.cast_connected,
            color: RabeColors.accent,
            size: 24,
            semanticLabel: l10n.castAdoptTitle,
          ),
          const SizedBox(width: RabeSpacing.sm),
          Expanded(
            child: Text(
              l10n.castAdoptTitle,
              style: RabeTypography.title.copyWith(color: scheme.onSurface),
            ),
          ),
        ],
      ),

      // ── Content ─────────────────────────
      // SizedBox with a definite width prevents AlertDialog's
      // IntrinsicWidth from querying the shrink-wrapping viewport
      // (which does not support intrinsic dimensions).
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isMultiple
                  ? l10n.castAdoptMessageMultiple
                  : l10n.castAdoptMessage,
              style: RabeTypography.body.copyWith(
                color: scheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            if (isMultiple) ...[
              const SizedBox(height: RabeSpacing.md),
              // Constrain the device list height for many devices.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.3,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: devices.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    color: scheme.onSurface.withValues(alpha: 0.06),
                  ),
                  itemBuilder: (_, index) {
                    final detected = devices[index];
                    return _DeviceListItem(
                      device: detected.device,
                      isArchive: detected.mode == CastPlaybackMode.archive,
                      onTap: () => _adoptDevice(context, ref, detected),
                    );
                  },
                ),
              ),
            ] else ...[
              const SizedBox(height: RabeSpacing.md),
              _SingleDeviceBanner(
                device: devices.first.device,
                isArchive: devices.first.mode == CastPlaybackMode.archive,
              ),
            ],
          ],
        ),
      ),

      // ── Actions ─────────────────────────
      actions: [
        // Dismiss button — always shown.
        TextButton(
          onPressed: () {
            ref.read(startupScanProvider.notifier).clear();
            Navigator.of(context).pop();
          },
          child: Text(
            l10n.castAdoptDismiss,
            style: RabeTypography.label.copyWith(color: scheme.subtitleColor),
          ),
        ),
        // "Take control" button — only for single device.
        if (!isMultiple)
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: RabeColors.accent,
              foregroundColor: RabeColors.liveBadgeText,
              shape: RoundedRectangleBorder(
                borderRadius: RabeRadius.cardRadius,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: RabeSpacing.lg,
                vertical: RabeSpacing.sm,
              ),
            ),
            onPressed: () => _adoptDevice(context, ref, devices.first),
            child: Text(
              l10n.castAdoptTakeControl,
              style: RabeTypography.label.copyWith(
                color: RabeColors.liveBadgeText,
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _adoptDevice(
    BuildContext context,
    WidgetRef ref,
    DetectedRabeDevice detected,
  ) async {
    // Read everything up front: the dialog can be dismissed while the
    // device calls below are in flight, which invalidates [ref].
    final audioHandler = ref.read(audioHandlerProvider);
    final repo = ref.read(upnpCastRepositoryProvider);
    final archiveClient = ref.read(archiveClientProvider);
    final startupScan = ref.read(startupScanProvider.notifier);

    // Pause local audio before adopting.
    final wasPlaying = audioHandler.currentState.isPlaying;
    await audioHandler.pause();

    final success = await repo.adoptDevice(
      detected.device,
      mode: detected.mode,
    );

    if (!success) {
      // Restore local playback if adoption failed.
      if (wasPlaying) await audioHandler.play();
    } else if (detected.mode == CastPlaybackMode.archive &&
        detected.currentUri != null) {
      // Resolve archive metadata (show name, broadcast ID, etc.)
      // so the player can show "go back to show" and other
      // archive-specific controls. Non-blocking — the adoption
      // has already succeeded.
      resolveArchiveMetadata(
        archiveClient: archiveClient,
        repo: repo,
        currentUri: detected.currentUri!,
      );
    }

    startupScan.clear();

    if (context.mounted) {
      Navigator.of(context).pop(success ? detected : null);
    }
  }
}

// ──────────────────────────────────────────────
// SINGLE DEVICE BANNER
// ──────────────────────────────────────────────

class _SingleDeviceBanner extends StatelessWidget {
  const _SingleDeviceBanner({required this.device, this.isArchive = false});

  final UpnpDevice device;
  final bool isArchive;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(RabeSpacing.md),
      decoration: BoxDecoration(
        color: RabeColors.accent.withValues(alpha: 0.08),
        borderRadius: RabeRadius.cardRadius,
      ),
      child: Row(
        children: [
          Icon(
            device.isGroup ? Icons.speaker_group : Icons.speaker,
            color: RabeColors.accent,
            size: 28,
            semanticLabel: device.displayName,
          ),
          const SizedBox(width: RabeSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.displayName,
                  style: RabeTypography.subtitle.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isArchive
                      ? l10n.castAdoptPlayingRabeArchive
                      : l10n.castAdoptPlayingRabe,
                  style: RabeTypography.label.copyWith(
                    color: RabeColors.accent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// MULTI-DEVICE LIST ITEM
// ──────────────────────────────────────────────

class _DeviceListItem extends StatelessWidget {
  const _DeviceListItem({
    required this.device,
    required this.onTap,
    this.isArchive = false,
  });

  final UpnpDevice device;
  final VoidCallback onTap;
  final bool isArchive;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label:
          '${device.displayName}, ${isArchive ? l10n.castAdoptPlayingRabeArchive : l10n.castAdoptPlayingRabe}',
      child: ListTile(
        leading: Icon(
          device.isGroup ? Icons.speaker_group : Icons.speaker,
          color: RabeColors.accent,
          size: 28,
        ),
        title: Text(
          device.displayName,
          style: RabeTypography.body.copyWith(
            color: scheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          isArchive
              ? l10n.castAdoptPlayingRabeArchive
              : l10n.castAdoptPlayingRabe,
          style: RabeTypography.label.copyWith(
            color: RabeColors.accent,
            fontSize: 12,
          ),
        ),
        trailing: Text(
          l10n.castAdoptTakeControl,
          style: RabeTypography.label.copyWith(color: RabeColors.accent),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: RabeSpacing.sm,
          vertical: RabeSpacing.xs,
        ),
        shape: RoundedRectangleBorder(borderRadius: RabeRadius.cardRadius),
        onTap: onTap,
      ),
    );
  }
}
