/// UPnP Cast — Device picker bottom sheet.
///
/// Shows a modal bottom sheet listing discovered UPnP media
/// renderers on the local network. The user can tap a device
/// to start casting the live RaBe stream to it.
///
/// If currently casting, shows the active device with a
/// disconnect option.
///
/// Design aligned with rabe.ch: editorial, bold, generous whitespace.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/tokens.dart';
import '../../../core/utils/l10n_extension.dart';
import '../data/upnp_cast_repository.dart';
import '../domain/cast_state.dart';
import '../domain/upnp_device.dart';
import 'upnp_cast_providers.dart';

/// Shows the cast device picker bottom sheet.
///
/// Call this from the player screen's cast button.
void showCastDeviceSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(RabeRadius.lg)),
    ),
    builder: (_) => const _CastDeviceSheet(),
  );
}

class _CastDeviceSheet extends ConsumerStatefulWidget {
  const _CastDeviceSheet();

  @override
  ConsumerState<_CastDeviceSheet> createState() => _CastDeviceSheetState();
}

class _CastDeviceSheetState extends ConsumerState<_CastDeviceSheet> {
  bool _hasStartedDiscovery = false;

  @override
  void initState() {
    super.initState();
    // Start discovery when the sheet opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startDiscovery();
    });
  }

  void _startDiscovery() {
    if (_hasStartedDiscovery) return;
    _hasStartedDiscovery = true;
    ref.read(castControllerProvider.notifier).discoverDevices();
  }

  @override
  Widget build(BuildContext context) {
    final castState = ref.watch(castControllerProvider);
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    // Exclude the currently connected device from the discovery list
    // so the user only sees other available targets.
    // Compare by location URL rather than == (which uses USN),
    // because the USN can vary between SSDP scans depending on
    // which search target response is received first.
    final activeLocation = castState.activeDevice?.location;
    final availableDevices = castState.isCasting && activeLocation != null
        ? castState.discoveredDevices
              .where((d) => d.location != activeLocation)
              .toList()
        : castState.discoveredDevices;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RabeSpacing.lg,
          vertical: RabeSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Handle bar ─────────────────
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: RabeSpacing.md),
                decoration: BoxDecoration(
                  color: scheme.onSurface.withValues(alpha: 0.2),
                  borderRadius: RabeRadius.pillRadius,
                ),
              ),
            ),

            // ── Header ─────────────────────
            Row(
              children: [
                Icon(
                  Icons.cast,
                  color: RabeColors.accent,
                  size: 24,
                  semanticLabel: l10n.castToDevice,
                ),
                const SizedBox(width: RabeSpacing.sm),
                Text(
                  l10n.castToDevice,
                  style: RabeTypography.title.copyWith(color: scheme.onSurface),
                ),
                const Spacer(),
                // Refresh button.
                if (castState.discoveryStatus != DiscoveryStatus.scanning)
                  Semantics(
                    button: true,
                    label: l10n.castRefresh,
                    child: IconButton(
                      icon: const Icon(Icons.refresh_rounded, size: 22),
                      tooltip: l10n.castRefresh,
                      onPressed: () {
                        _hasStartedDiscovery = false;
                        _startDiscovery();
                      },
                    ),
                  ),
              ],
            ),

            const SizedBox(height: RabeSpacing.md),

            // ── Currently casting banner ────
            if (castState.isCasting && castState.activeDevice != null)
              _ActiveDeviceBanner(
                device: castState.activeDevice!,
                onDisconnect: () async {
                  await ref.read(castControllerProvider.notifier).disconnect();
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),

            // ── Scanning indicator ──────────
            if (castState.discoveryStatus == DiscoveryStatus.scanning) ...[
              const SizedBox(height: RabeSpacing.sm),
              Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: RabeColors.accent,
                    ),
                  ),
                  const SizedBox(width: RabeSpacing.sm),
                  Text(
                    l10n.castSearching,
                    style: RabeTypography.body.copyWith(
                      color: scheme.subtitleColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: RabeSpacing.sm),
            ],

            // ── Device list ─────────────────
            if (availableDevices.isNotEmpty) ...[
              const SizedBox(height: RabeSpacing.xs),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.4,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: availableDevices.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    color: scheme.onSurface.withValues(alpha: 0.06),
                  ),
                  itemBuilder: (context, index) {
                    final device = availableDevices[index];
                    final isActive = castState.activeDevice == device;

                    return _DeviceTile(
                      device: device,
                      isActive: isActive,
                      isConnecting:
                          castState.isConnecting &&
                          castState.activeDevice == device,
                      onTap: isActive
                          ? null
                          : () => _connectToDevice(context, device),
                    );
                  },
                ),
              ),
            ],

            // ── Empty state ─────────────────
            if (availableDevices.isEmpty &&
                castState.discoveryStatus != DiscoveryStatus.scanning) ...[
              const SizedBox(height: RabeSpacing.xl),
              Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.speaker_outlined,
                      size: 48,
                      color: scheme.onSurface.withValues(alpha: 0.25),
                    ),
                    const SizedBox(height: RabeSpacing.sm),
                    Text(
                      l10n.castNoDevices,
                      style: RabeTypography.body.copyWith(
                        color: scheme.onSurface.withValues(alpha: 0.5),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: RabeSpacing.xl),
            ],

            // ── Error state ─────────────────
            if (castState.connectionStatus == CastConnectionStatus.error) ...[
              const SizedBox(height: RabeSpacing.sm),
              Text(
                l10n.connectionError,
                style: RabeTypography.body.copyWith(color: RabeColors.error),
              ),
            ],

            const SizedBox(height: RabeSpacing.md),
          ],
        ),
      ),
    );
  }

  Future<void> _connectToDevice(BuildContext context, UpnpDevice device) async {
    final success = await ref
        .read(castControllerProvider.notifier)
        .castToDevice(device);
    if (success && context.mounted) {
      Navigator.of(context).pop();
    }
  }
}

// ──────────────────────────────────────────────
// ACTIVE DEVICE BANNER
// ──────────────────────────────────────────────

class _ActiveDeviceBanner extends StatelessWidget {
  const _ActiveDeviceBanner({required this.device, required this.onDisconnect});

  final UpnpDevice device;
  final VoidCallback onDisconnect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(RabeSpacing.md),
      decoration: BoxDecoration(
        color: RabeColors.accent.withValues(alpha: 0.1),
        borderRadius: RabeRadius.cardRadius,
      ),
      child: Row(
        children: [
          Icon(
            Icons.cast_connected,
            color: RabeColors.accent,
            size: 24,
            semanticLabel: l10n.castConnected,
          ),
          const SizedBox(width: RabeSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.castConnected,
                  style: RabeTypography.label.copyWith(
                    color: RabeColors.accent,
                  ),
                ),
                Text(
                  device.displayName,
                  style: RabeTypography.subtitle.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: l10n.castDisconnect,
            child: TextButton(
              onPressed: onDisconnect,
              child: Text(
                l10n.castDisconnect,
                style: RabeTypography.label.copyWith(color: RabeColors.error),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// DEVICE TILE
// ──────────────────────────────────────────────

class _DeviceTile extends ConsumerWidget {
  const _DeviceTile({
    required this.device,
    required this.isActive,
    required this.isConnecting,
    this.onTap,
  });

  final UpnpDevice device;
  final bool isActive;
  final bool isConnecting;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    // Check if this device is currently playing RaBe.
    final detection = ref.watch(deviceRabePlaybackProvider(device));
    final RabePlaybackDetection? rabePlayback = detection.value;

    final name = device.displayName;
    final isGroup = device.isGroup;

    // Subtitle: RaBe streaming status takes priority, then group
    // member count, then model name.
    final String? subtitle;
    if (rabePlayback != null) {
      subtitle = rabePlayback.mode == CastPlaybackMode.archive
          ? l10n.castAdoptPlayingRabeArchive
          : l10n.castAdoptPlayingRabe;
    } else if (isGroup) {
      subtitle = l10n.castGroupMembers(device.groupMemberNames.length);
    } else {
      subtitle = device.modelName;
    }

    return Semantics(
      button: !isActive,
      label: isActive
          ? '$name, ${l10n.castConnected}'
          : rabePlayback != null
          ? '$name, ${subtitle ?? ''}'
          : name,
      child: ListTile(
        leading: Icon(
          isGroup ? Icons.speaker_group : Icons.speaker,
          color: isActive ? RabeColors.accent : scheme.onSurface,
          size: 28,
        ),
        title: Text(
          name,
          style: RabeTypography.body.copyWith(
            color: scheme.onSurface,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: RabeTypography.label.copyWith(
                  color: rabePlayback != null
                      ? RabeColors.accent
                      : scheme.onSurface.withValues(alpha: 0.5),
                  fontSize: 12,
                ),
              )
            : null,
        trailing: isConnecting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: RabeColors.accent,
                ),
              )
            : isActive
            ? const Icon(
                Icons.cast_connected,
                color: RabeColors.accent,
                size: 22,
              )
            : null,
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
