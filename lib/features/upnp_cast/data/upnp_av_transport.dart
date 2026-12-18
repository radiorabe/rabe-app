/// UPnP Cast — AVTransport SOAP client.
///
/// Implements UPnP AVTransport:1 SOAP actions for controlling
/// playback on a UPnP Media Renderer device.
///
/// Supports:
/// - SetAVTransportURI (set stream URL with DIDL-Lite metadata)
/// - Play, Pause, Stop
/// - GetTransportInfo (query playback state)
///
/// Sonos-specific:
/// - Uses `x-rincon-mp3radio:` URI prefix for radio-style display
/// - Wraps metadata in DIDL-Lite with proper Sonos service descriptor
///
/// Uses the `http` and `xml` packages already in the project.
library;

import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

/// Controls playback on a UPnP Media Renderer via AVTransport SOAP actions.
///
/// This class directly sends SOAP HTTP requests to the device's
/// AVTransport control URL, avoiding the need for external UPnP libraries.
class UpnpAvTransport {
  UpnpAvTransport({http.Client? httpClient})
    : _client = httpClient ?? http.Client();

  final http.Client _client;

  /// AVTransport service type URN.
  static const _serviceType = 'urn:schemas-upnp-org:service:AVTransport:1';

  /// Sets the stream URI on the device and starts playback.
  ///
  /// For Sonos devices, [forceRadio] converts `http:`/`https:` URIs
  /// to `x-rincon-mp3radio:` for proper radio display mode.
  ///
  /// [title] is shown on the device's display (e.g. "RaBe Radio").
  Future<bool> setAVTransportURIAndPlay({
    required String controlUrl,
    required String streamUri,
    String title = 'RaBe Radio',
    String artist = 'Live',
    bool forceRadio = true,
  }) async {
    // Optionally convert URI to Sonos radio format.
    final uri = forceRadio ? _toRadioUri(streamUri) : streamUri;
    final metadata = _buildDidlMetadata(
      title: title,
      artist: artist,
      isRadio: forceRadio,
    );

    final success = await _setAVTransportURI(
      controlUrl: controlUrl,
      uri: uri,
      metadata: metadata,
    );

    if (!success) return false;

    return play(controlUrl: controlUrl);
  }

  /// Sets the AVTransport URI without starting playback.
  Future<bool> _setAVTransportURI({
    required String controlUrl,
    required String uri,
    required String metadata,
  }) async {
    final body = _buildSoapEnvelope(
      action: 'SetAVTransportURI',
      arguments: {
        'InstanceID': '0',
        'CurrentURI': _xmlEscape(uri),
        'CurrentURIMetaData': _xmlEscape(metadata),
      },
    );

    return _sendSoapAction(
      controlUrl: controlUrl,
      action: 'SetAVTransportURI',
      body: body,
    );
  }

  /// Starts playback on the device.
  Future<bool> play({required String controlUrl}) async {
    final body = _buildSoapEnvelope(
      action: 'Play',
      arguments: {'InstanceID': '0', 'Speed': '1'},
    );

    return _sendSoapAction(controlUrl: controlUrl, action: 'Play', body: body);
  }

  /// Pauses playback on the device.
  Future<bool> pause({required String controlUrl}) async {
    final body = _buildSoapEnvelope(
      action: 'Pause',
      arguments: {'InstanceID': '0'},
    );

    return _sendSoapAction(controlUrl: controlUrl, action: 'Pause', body: body);
  }

  /// Stops playback on the device.
  Future<bool> stop({required String controlUrl}) async {
    final body = _buildSoapEnvelope(
      action: 'Stop',
      arguments: {'InstanceID': '0'},
    );

    return _sendSoapAction(controlUrl: controlUrl, action: 'Stop', body: body);
  }

  /// Queries the current media info (AVTransport GetMediaInfo).
  ///
  /// Returns the current stream URI that the device is playing,
  /// or null on failure. Useful for detecting whether a device
  /// is already streaming a known URL (e.g. RaBe live stream).
  Future<String?> getCurrentURI({required String controlUrl}) async {
    final body = _buildSoapEnvelope(
      action: 'GetMediaInfo',
      arguments: {'InstanceID': '0'},
    );

    try {
      final response = await _client
          .post(
            Uri.parse(controlUrl),
            headers: {
              'Content-Type': 'text/xml; charset="utf-8"',
              'SOAPAction': '"$_serviceType#GetMediaInfo"',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) return null;

      final doc = XmlDocument.parse(response.body);
      final uriElement = doc.findAllElements('CurrentURI').firstOrNull;
      return uriElement?.innerText;
    } catch (_) {
      return null;
    }
  }

  /// Queries the current transport state.
  ///
  /// Returns a string like "PLAYING", "PAUSED_PLAYBACK", "STOPPED",
  /// "TRANSITIONING", or null on failure.
  Future<String?> getTransportState({required String controlUrl}) async {
    final body = _buildSoapEnvelope(
      action: 'GetTransportInfo',
      arguments: {'InstanceID': '0'},
    );

    try {
      final response = await _client
          .post(
            Uri.parse(controlUrl),
            headers: {
              'Content-Type': 'text/xml; charset="utf-8"',
              'SOAPAction': '"$_serviceType#GetTransportInfo"',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) return null;

      final doc = XmlDocument.parse(response.body);
      final stateElement = doc
          .findAllElements('CurrentTransportState')
          .firstOrNull;
      return stateElement?.innerText;
    } catch (_) {
      return null;
    }
  }

  /// Seeks to a position in the current track.
  ///
  /// [position] is the target position as a [Duration].
  /// Uses the REL_TIME seek mode (relative to track start).
  Future<bool> seek({
    required String controlUrl,
    required Duration position,
  }) async {
    final target = _formatUpnpDuration(position);
    final body = _buildSoapEnvelope(
      action: 'Seek',
      arguments: {'InstanceID': '0', 'Unit': 'REL_TIME', 'Target': target},
    );

    return _sendSoapAction(controlUrl: controlUrl, action: 'Seek', body: body);
  }

  /// Queries the current playback position and track duration.
  ///
  /// Returns a record with [position] and [duration], or null
  /// on failure.
  Future<({Duration position, Duration duration})?> getPositionInfo({
    required String controlUrl,
  }) async {
    final body = _buildSoapEnvelope(
      action: 'GetPositionInfo',
      arguments: {'InstanceID': '0'},
    );

    try {
      final response = await _client
          .post(
            Uri.parse(controlUrl),
            headers: {
              'Content-Type': 'text/xml; charset="utf-8"',
              'SOAPAction': '"$_serviceType#GetPositionInfo"',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) return null;

      final doc = XmlDocument.parse(response.body);
      final relTime = doc.findAllElements('RelTime').firstOrNull?.innerText;
      final trackDuration = doc
          .findAllElements('TrackDuration')
          .firstOrNull
          ?.innerText;

      return (
        position: _parseUpnpDuration(relTime),
        duration: _parseUpnpDuration(trackDuration),
      );
    } catch (_) {
      return null;
    }
  }

  /// Formats a [Duration] as `HH:MM:SS` for UPnP Seek targets.
  static String _formatUpnpDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  /// Parses a UPnP time string (`H:MM:SS` or `HH:MM:SS`) to [Duration].
  static Duration _parseUpnpDuration(String? time) {
    if (time == null || time == 'NOT_IMPLEMENTED') return Duration.zero;
    final parts = time.split(':');
    if (parts.length != 3) return Duration.zero;
    final hours = int.tryParse(parts[0]) ?? 0;
    final minutes = int.tryParse(parts[1]) ?? 0;
    // Remove fractional seconds if present.
    final secondsPart = parts[2].split('.')[0];
    final seconds = int.tryParse(secondsPart) ?? 0;
    return Duration(hours: hours, minutes: minutes, seconds: seconds);
  }

  // ── SOAP helpers ──────────────────────────

  /// Sends a SOAP action to the device's control URL.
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

      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Builds a SOAP envelope for an AVTransport action.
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

  /// Builds DIDL-Lite metadata for a radio stream.
  ///
  /// This metadata tells Sonos (and other DLNA renderers) to display
  /// the stream as a radio station with the given title and artist.
  /// Builds DIDL-Lite metadata for a stream or audio file.
  ///
  /// When [isRadio] is true (default), uses `audioBroadcast` class
  /// and includes the Sonos radio service descriptor. When false
  /// (e.g. archive content), uses `musicTrack` class which enables
  /// seeking on DLNA renderers.
  String _buildDidlMetadata({
    required String title,
    String? artist,
    bool isRadio = true,
  }) {
    final escapedTitle = _xmlEscape(title);
    final artistElement = artist != null
        ? '<dc:creator>${_xmlEscape(artist)}</dc:creator>'
        : '';
    final upnpClass = isRadio
        ? 'object.item.audioItem.audioBroadcast'
        : 'object.item.audioItem.musicTrack';
    final sonosDesc = isRadio
        ? '<desc id="cdudn" nameSpace="urn:schemas-rinconnetworks-com:'
              'metadata-1-0/">SA_RINCON65031_</desc>'
        : '';

    return '<DIDL-Lite xmlns:dc="http://purl.org/dc/elements/1.1/"'
        ' xmlns:upnp="urn:schemas-upnp-org:metadata-1-0/upnp/"'
        ' xmlns:r="urn:schemas-rinconnetworks-com:metadata-1-0/"'
        ' xmlns="urn:schemas-upnp-org:metadata-1-0/DIDL-Lite/">'
        '<item id="R:0/0/0" parentID="R:0/0" restricted="true">'
        '<dc:title>$escapedTitle</dc:title>'
        '$artistElement'
        '<upnp:class>$upnpClass</upnp:class>'
        '$sonosDesc'
        '</item>'
        '</DIDL-Lite>';
  }

  /// Converts an HTTP(S) URI to `x-rincon-mp3radio:` format.
  ///
  /// Sonos requires this prefix for HTTP streams to display in
  /// radio format with proper station name and controls.
  String _toRadioUri(String uri) {
    if (uri.startsWith('https://')) {
      return 'x-rincon-mp3radio:${uri.substring(6)}';
    }
    if (uri.startsWith('http://')) {
      return 'x-rincon-mp3radio:${uri.substring(5)}';
    }
    return uri;
  }

  /// Escapes XML special characters in a string.
  String _xmlEscape(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  /// Clean up resources.
  void dispose() {
    _client.close();
  }
}
