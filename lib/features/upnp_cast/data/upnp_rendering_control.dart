/// UPnP Cast — RenderingControl SOAP client.
///
/// Implements UPnP RenderingControl:1 SOAP actions for
/// controlling volume on a UPnP Media Renderer device.
///
/// Uses the `http` package already in the project.
library;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

/// Controls volume on a UPnP Media Renderer via RenderingControl SOAP actions.
class UpnpRenderingControl {
  UpnpRenderingControl({http.Client? httpClient})
    : _client = httpClient ?? http.Client();

  final http.Client _client;

  /// RenderingControl service type URN.
  static const _serviceType = 'urn:schemas-upnp-org:service:RenderingControl:1';

  /// Gets the current volume level (0–100).
  ///
  /// Returns null on failure.
  Future<int?> getVolume({required String controlUrl}) async {
    debugPrint('UPnP RC: GetVolume → $controlUrl');
    final body = _buildSoapEnvelope(
      action: 'GetVolume',
      arguments: {'InstanceID': '0', 'Channel': 'Master'},
    );

    try {
      final response = await _client
          .post(
            Uri.parse(controlUrl),
            headers: {
              'Content-Type': 'text/xml; charset="utf-8"',
              'SOAPAction': '"$_serviceType#GetVolume"',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) {
        debugPrint(
          'UPnP RC: GetVolume failed '
          '(HTTP ${response.statusCode}): ${response.body}',
        );
        return null;
      }

      final doc = XmlDocument.parse(response.body);
      final volumeElement = doc.findAllElements('CurrentVolume').firstOrNull;
      if (volumeElement == null) {
        debugPrint('UPnP RC: GetVolume — no CurrentVolume in response');
        return null;
      }
      final vol = int.tryParse(volumeElement.innerText);
      debugPrint('UPnP RC: GetVolume = $vol');
      return vol;
    } catch (e) {
      debugPrint('UPnP RC: GetVolume exception: $e');
      return null;
    }
  }

  /// Sets the volume level (0–100).
  Future<bool> setVolume({
    required String controlUrl,
    required int volume,
  }) async {
    final clampedVolume = volume.clamp(0, 100);
    debugPrint('UPnP RC: SetVolume($clampedVolume) → $controlUrl');
    final body = _buildSoapEnvelope(
      action: 'SetVolume',
      arguments: {
        'InstanceID': '0',
        'Channel': 'Master',
        'DesiredVolume': '$clampedVolume',
      },
    );

    return _sendSoapAction(
      controlUrl: controlUrl,
      action: 'SetVolume',
      body: body,
    );
  }

  /// Gets the current mute state.
  ///
  /// Returns null on failure.
  Future<bool?> getMute({required String controlUrl}) async {
    final body = _buildSoapEnvelope(
      action: 'GetMute',
      arguments: {'InstanceID': '0', 'Channel': 'Master'},
    );

    try {
      final response = await _client
          .post(
            Uri.parse(controlUrl),
            headers: {
              'Content-Type': 'text/xml; charset="utf-8"',
              'SOAPAction': '"$_serviceType#GetMute"',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) return null;

      final doc = XmlDocument.parse(response.body);
      final muteElement = doc.findAllElements('CurrentMute').firstOrNull;
      if (muteElement == null) return null;
      return muteElement.innerText == '1';
    } catch (_) {
      return null;
    }
  }

  /// Sets or clears mute.
  Future<bool> setMute({required String controlUrl, required bool mute}) async {
    final body = _buildSoapEnvelope(
      action: 'SetMute',
      arguments: {
        'InstanceID': '0',
        'Channel': 'Master',
        'DesiredMute': mute ? '1' : '0',
      },
    );

    return _sendSoapAction(
      controlUrl: controlUrl,
      action: 'SetMute',
      body: body,
    );
  }

  // ── SOAP helpers ──────────────────────────

  Future<bool> _sendSoapAction({
    required String controlUrl,
    required String action,
    required String body,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse(controlUrl),
            headers: {
              'Content-Type': 'text/xml; charset="utf-8"',
              'SOAPAction': '"$_serviceType#$action"',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) {
        debugPrint(
          'UPnP RC: $action failed '
          '(HTTP ${response.statusCode}): ${response.body}',
        );
      }
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('UPnP RC: $action exception: $e');
      return false;
    }
  }

  String _buildSoapEnvelope({
    required String action,
    required Map<String, String> arguments,
  }) {
    final args = arguments.entries
        .map((e) => '<${e.key}>${e.value}</${e.key}>')
        .join();

    return '<?xml version="1.0" encoding="utf-8"?>'
        '<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"'
        ' s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">'
        '<s:Body>'
        '<u:$action xmlns:u="$_serviceType">'
        '$args'
        '</u:$action>'
        '</s:Body>'
        '</s:Envelope>';
  }

  /// Clean up resources.
  void dispose() {
    _client.close();
  }
}
