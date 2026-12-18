/// UPnP Cast — Device description XML parser.
///
/// Fetches and parses UPnP device description XML to extract:
/// - Device identity (name, manufacturer, model)
/// - Service control URLs (AVTransport, RenderingControl)
/// - Sonos-specific fields (roomName)
///
/// Uses the `http` and `xml` packages already in the project.
library;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

import '../domain/upnp_device.dart';
import 'ssdp_discovery.dart';

/// Fetches a device description XML and parses it into a [UpnpDevice].
class UpnpDeviceParser {
  UpnpDeviceParser({http.Client? httpClient})
    : _client = httpClient ?? http.Client();

  final http.Client _client;

  /// UPnP XML namespaces.
  static const _deviceNs = 'urn:schemas-upnp-org:device-1-0';

  /// Fetches the device description from [response.location] and
  /// parses it into a [UpnpDevice].
  ///
  /// Returns null if the device cannot be reached or parsed.
  Future<UpnpDevice?> parseDevice(SsdpResponse response) async {
    try {
      final uri = Uri.parse(response.location);
      debugPrint('UPnP: Fetching device description from $uri');
      final httpResponse = await _client
          .get(uri)
          .timeout(const Duration(seconds: 5));

      if (httpResponse.statusCode != 200) {
        debugPrint(
          'UPnP: Device description returned ${httpResponse.statusCode}',
        );
        return null;
      }

      final document = XmlDocument.parse(httpResponse.body);
      final device = _parseDeviceXml(document, uri, response.usn);
      if (device != null) {
        debugPrint(
          'UPnP: Parsed "${device.displayName}" '
          '(${device.manufacturer ?? "unknown"}) '
          'AVT=${device.avTransportControlUrl != null} '
          'RC=${device.renderingControlUrl != null}',
        );
      } else {
        debugPrint('UPnP: Parsed device from $uri but no AVTransport found');
      }
      return device;
    } catch (e) {
      debugPrint('UPnP: Failed to parse device at ${response.location}: $e');
      return null;
    }
  }

  /// Parses the device description XML into a [UpnpDevice].
  UpnpDevice? _parseDeviceXml(XmlDocument document, Uri baseUri, String usn) {
    final root = document.rootElement;

    // Find the root device element.
    final device = root
        .findAllElements('device', namespaceUri: _deviceNs)
        .firstOrNull;
    if (device == null) return null;

    final friendlyName =
        _textContent(device, 'friendlyName') ?? 'Unknown Device';
    final manufacturer = _textContent(device, 'manufacturer');
    final modelName = _textContent(device, 'modelName');
    final modelNumber = _textContent(device, 'modelNumber');

    // Sonos-specific: roomName element (outside the standard UPnP namespace).
    final roomName = _textContent(device, 'roomName');

    // Find service control URLs.
    String? avTransportUrl;
    String? renderingControlUrl;

    // Search through the device and all embedded devices for services.
    final allDevices = [
      device,
      ...device.findAllElements('device', namespaceUri: _deviceNs),
    ];

    for (final dev in allDevices) {
      final services = dev.findAllElements('service', namespaceUri: _deviceNs);
      for (final service in services) {
        final serviceType = _textContent(service, 'serviceType') ?? '';
        final controlUrl = _textContent(service, 'controlURL');

        if (controlUrl == null) continue;

        final fullUrl = _resolveUrl(baseUri, controlUrl);

        if (serviceType.contains('AVTransport')) {
          avTransportUrl = fullUrl;
        } else if (serviceType.contains('RenderingControl') &&
            !serviceType.contains('GroupRenderingControl')) {
          // Must exclude Sonos GroupRenderingControl — it uses a
          // different action set and returns UPnP error 401 for
          // standard RenderingControl:1 calls like GetVolume.
          renderingControlUrl = fullUrl;
        }
      }
    }

    // Only return devices that have AVTransport (can play audio).
    if (avTransportUrl == null) return null;

    // Try to find an icon URL.
    String? iconUrl;
    final icons = device.findAllElements('icon', namespaceUri: _deviceNs);
    for (final icon in icons) {
      final mimeType = _textContent(icon, 'mimetype') ?? '';
      final url = _textContent(icon, 'url');
      if (url != null && mimeType.contains('png')) {
        iconUrl = _resolveUrl(baseUri, url);
        break;
      }
    }
    // Fall back to any icon.
    if (iconUrl == null) {
      for (final icon in icons) {
        final url = _textContent(icon, 'url');
        if (url != null) {
          iconUrl = _resolveUrl(baseUri, url);
          break;
        }
      }
    }

    return UpnpDevice(
      friendlyName: friendlyName,
      location: baseUri.toString(),
      usn: usn,
      manufacturer: manufacturer,
      modelName: modelName,
      modelNumber: modelNumber,
      roomName: roomName,
      avTransportControlUrl: avTransportUrl,
      renderingControlUrl: renderingControlUrl,
      iconUrl: iconUrl,
    );
  }

  /// Extracts text content from a child element by local name.
  String? _textContent(XmlElement parent, String localName) {
    // Search both with and without namespace — Sonos uses custom namespaces
    // for some fields like roomName.
    for (final child in parent.children.whereType<XmlElement>()) {
      if (child.localName == localName) {
        final text = child.innerText.trim();
        return text.isNotEmpty ? text : null;
      }
    }
    return null;
  }

  /// Resolves a potentially relative URL against the device's base URI.
  String _resolveUrl(Uri baseUri, String url) {
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    // Build base URL from device location (scheme + authority).
    final base = Uri(
      scheme: baseUri.scheme,
      host: baseUri.host,
      port: baseUri.port,
    );
    if (url.startsWith('/')) {
      return base.resolve(url).toString();
    }
    return baseUri.resolve(url).toString();
  }

  /// Clean up resources.
  void dispose() {
    _client.close();
  }
}
