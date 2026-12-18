/// UPnP Cast — Sonos Zone Group Topology client.
///
/// Queries a Sonos speaker's ZoneGroupTopology service to discover
/// which speakers are grouped together and who the group coordinator is.
///
/// When Sonos speakers are grouped (e.g. "Living Room + Bedroom"),
/// AVTransport commands must be sent to the **group coordinator**.
/// This client resolves that information so the UI can show groups
/// as castable targets and route commands correctly.
library;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

/// Represents a single member of a Sonos zone group.
class ZoneGroupMember {
  const ZoneGroupMember({
    required this.uuid,
    required this.zoneName,
    required this.location,
  });

  /// The Sonos device UUID (e.g. "RINCON_48A6B88A8E4A01400").
  final String uuid;

  /// The room name configured in the Sonos app (e.g. "Living Room").
  final String zoneName;

  /// The device description URL (e.g. "http://192.168.1.50:1400/xml/device_description.xml").
  final String location;
}

/// Represents a Sonos zone group (one or more speakers playing in sync).
class ZoneGroup {
  const ZoneGroup({required this.coordinatorUuid, required this.members});

  /// UUID of the group coordinator — the device that controls playback.
  final String coordinatorUuid;

  /// All speakers in the group, including the coordinator.
  final List<ZoneGroupMember> members;

  /// The coordinator member.
  ZoneGroupMember get coordinator =>
      members.firstWhere((m) => m.uuid == coordinatorUuid);

  /// Whether this is a multi-speaker group.
  bool get isGroup => members.length > 1;

  /// A display name for the group (e.g. "Living Room + Bedroom").
  String get displayName => members.map((m) => m.zoneName).join(' + ');
}

/// Queries the Sonos ZoneGroupTopology service to discover speaker groups.
class SonosZoneTopology {
  SonosZoneTopology({http.Client? httpClient})
    : _client = httpClient ?? http.Client();

  final http.Client _client;

  static const _serviceType =
      'urn:schemas-upnp-org:service:ZoneGroupTopology:1';

  /// Queries the zone group state from a Sonos device.
  ///
  /// The [deviceBaseUrl] should be the base URL of any Sonos device
  /// on the network (e.g. "http://192.168.1.50:1400"). All Sonos
  /// devices share the same group topology, so any one will do.
  ///
  /// Returns all zone groups, or an empty list on failure.
  Future<List<ZoneGroup>> getZoneGroups(String deviceBaseUrl) async {
    final controlUrl = '$deviceBaseUrl/ZoneGroupTopology/Control';
    debugPrint('Sonos: GetZoneGroupState → $controlUrl');

    final body =
        '<?xml version="1.0" encoding="utf-8"?>'
        '<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"'
        ' s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">'
        '<s:Body>'
        '<u:GetZoneGroupState xmlns:u="$_serviceType">'
        '</u:GetZoneGroupState>'
        '</s:Body>'
        '</s:Envelope>';

    try {
      final response = await _client
          .post(
            Uri.parse(controlUrl),
            headers: {
              'Content-Type': 'text/xml; charset="utf-8"',
              'SOAPAction': '"$_serviceType#GetZoneGroupState"',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) {
        debugPrint(
          'Sonos: GetZoneGroupState failed '
          '(HTTP ${response.statusCode})',
        );
        return [];
      }

      return _parseZoneGroupState(response.body);
    } catch (e) {
      debugPrint('Sonos: GetZoneGroupState exception: $e');
      return [];
    }
  }

  /// Parses the SOAP response containing the zone group state.
  ///
  /// The zone group XML is HTML-encoded inside the SOAP response's
  /// `<ZoneGroupState>` element and must be decoded before parsing.
  List<ZoneGroup> _parseZoneGroupState(String soapResponse) {
    try {
      final soapDoc = XmlDocument.parse(soapResponse);

      // Find the ZoneGroupState element — contains HTML-encoded XML.
      final stateElement = soapDoc
          .findAllElements('ZoneGroupState')
          .firstOrNull;
      if (stateElement == null) {
        debugPrint('Sonos: No ZoneGroupState element in response');
        return [];
      }

      // Decode the HTML-encoded XML.
      final zoneXml = stateElement.innerText;
      if (zoneXml.isEmpty) {
        debugPrint('Sonos: ZoneGroupState is empty');
        return [];
      }

      final zoneDoc = XmlDocument.parse(zoneXml);
      final groups = <ZoneGroup>[];

      for (final groupElement in zoneDoc.findAllElements('ZoneGroup')) {
        final coordinatorUuid = groupElement.getAttribute('Coordinator') ?? '';
        if (coordinatorUuid.isEmpty) continue;

        final members = <ZoneGroupMember>[];
        for (final memberElement in groupElement.findAllElements(
          'ZoneGroupMember',
        )) {
          final uuid = memberElement.getAttribute('UUID') ?? '';
          final zoneName = memberElement.getAttribute('ZoneName') ?? '';
          final location = memberElement.getAttribute('Location') ?? '';

          if (uuid.isEmpty || location.isEmpty) continue;

          members.add(
            ZoneGroupMember(uuid: uuid, zoneName: zoneName, location: location),
          );
        }

        if (members.isNotEmpty) {
          groups.add(
            ZoneGroup(coordinatorUuid: coordinatorUuid, members: members),
          );
        }
      }

      debugPrint(
        'Sonos: Found ${groups.length} zone group(s): '
        '${groups.map((g) => '${g.displayName} (${g.members.length} members)').join(', ')}',
      );

      return groups;
    } catch (e) {
      debugPrint('Sonos: Failed to parse zone group state: $e');
      return [];
    }
  }

  /// Clean up resources.
  void dispose() {
    _client.close();
  }
}
