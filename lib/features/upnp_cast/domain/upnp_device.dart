/// UPnP Cast — Domain model for discovered UPnP devices.
///
/// Represents a UPnP Media Renderer discovered via SSDP,
/// such as a Sonos speaker. Contains all the information
/// needed to control the device via AVTransport and
/// RenderingControl services.
library;

/// Immutable model representing a discovered UPnP media renderer.
///
/// Supports Sonos speakers and other DLNA-compatible devices
/// that expose AVTransport and RenderingControl services.
class UpnpDevice {
  const UpnpDevice({
    required this.friendlyName,
    required this.location,
    required this.usn,
    this.manufacturer,
    this.modelName,
    this.modelNumber,
    this.roomName,
    this.avTransportControlUrl,
    this.renderingControlUrl,
    this.iconUrl,
    this.groupMemberNames = const [],
    this.groupMemberRenderingUrls = const {},
  });

  /// Human-readable device name (e.g. "Living Room", "Kitchen").
  final String friendlyName;

  /// The URL of the device description XML.
  final String location;

  /// Unique Service Name — identifies this specific device instance.
  final String usn;

  /// Device manufacturer (e.g. "Sonos, Inc.").
  final String? manufacturer;

  /// Model name (e.g. "Sonos One").
  final String? modelName;

  /// Model number.
  final String? modelNumber;

  /// Room name (Sonos-specific, from `<roomName>` element).
  final String? roomName;

  /// Full URL for AVTransport SOAP control.
  final String? avTransportControlUrl;

  /// Full URL for RenderingControl SOAP control.
  final String? renderingControlUrl;

  /// Device icon URL, if available.
  final String? iconUrl;

  /// Room names of all speakers in a Sonos group.
  ///
  /// Empty for standalone speakers or non-Sonos devices.
  /// For a group, contains the names of all members including
  /// the coordinator (e.g. ["Living Room", "Bedroom"]).
  final List<String> groupMemberNames;

  /// Per-member rendering control URLs for Sonos groups.
  ///
  /// Maps member room name → full RenderingControl SOAP URL.
  /// Used to set volume on each speaker individually for
  /// proportional group volume control.
  /// Empty for standalone speakers or non-Sonos devices.
  final Map<String, String> groupMemberRenderingUrls;

  /// Whether this device appears to be a Sonos speaker.
  bool get isSonos => manufacturer?.toLowerCase().contains('sonos') == true;

  /// Whether this entry represents a multi-speaker Sonos group.
  bool get isGroup => groupMemberNames.length > 1;

  /// The display name — for groups shows combined names,
  /// otherwise prefers Sonos room name, falls back to friendly name.
  String get displayName {
    if (isGroup) return groupMemberNames.join(' + ');
    return roomName ?? friendlyName;
  }

  /// Whether this device supports playback control.
  bool get canPlay => avTransportControlUrl != null;

  /// Whether this device supports volume control.
  bool get canControlVolume => renderingControlUrl != null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpnpDevice &&
          runtimeType == other.runtimeType &&
          usn == other.usn;

  @override
  int get hashCode => usn.hashCode;

  @override
  String toString() => 'UpnpDevice($displayName, usn: $usn)';
}
