/// UPnP Cast — SSDP device discovery.
///
/// Implements the Simple Service Discovery Protocol (SSDP) to find
/// UPnP Media Renderer devices on the local network.
///
/// Sends M-SEARCH multicast queries for multiple device types and
/// collects responses from devices such as Sonos speakers and other
/// DLNA-compatible speakers.
///
/// Uses raw UDP sockets from `dart:io` — no external dependencies.
///
/// On Android, a Wi-Fi multicast lock is acquired before scanning
/// because the driver drops multicast packets by default.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'multicast_lock_manager.dart';

/// Represents a raw SSDP discovery response before full parsing.
class SsdpResponse {
  const SsdpResponse({
    required this.location,
    required this.usn,
    required this.server,
  });

  /// URL of the device description XML.
  final String location;

  /// Unique Service Name.
  final String usn;

  /// Server header (often identifies the device type).
  final String server;
}

/// Discovers UPnP Media Renderer devices on the local network via SSDP.
///
/// Sends M-SEARCH multicast messages for multiple device types and
/// collects responses for a configurable duration. Deduplicates by
/// device description location URL.
class SsdpDiscovery {
  SsdpDiscovery({this.searchDuration = const Duration(seconds: 5)});

  /// How long to listen for responses after sending M-SEARCH.
  final Duration searchDuration;

  /// The SSDP multicast address.
  static const String _multicastAddress = '239.255.255.250';

  /// The SSDP multicast port.
  static const int _multicastPort = 1900;

  /// Search targets to discover media renderers.
  ///
  /// Sonos speakers only respond to `ZonePlayer:1` (their proprietary
  /// device type), not to `MediaRenderer:1`. Other DLNA speakers
  /// respond to `MediaRenderer:1`. We also search for any device with
  /// `AVTransport:1` capability as a catch-all.
  static const List<String> _searchTargets = [
    'urn:schemas-upnp-org:device:ZonePlayer:1',
    'urn:schemas-upnp-org:device:MediaRenderer:1',
    'urn:schemas-upnp-org:service:AVTransport:1',
  ];

  /// Builds an M-SEARCH message for the given search target.
  static String _buildMSearch(String searchTarget) =>
      'M-SEARCH * HTTP/1.1\r\n'
      'HOST: $_multicastAddress:$_multicastPort\r\n'
      'MAN: "ssdp:discover"\r\n'
      'MX: 3\r\n'
      'ST: $searchTarget\r\n'
      '\r\n';

  /// Discovers UPnP Media Renderer devices on the network.
  ///
  /// Returns a stream of [SsdpResponse] objects. The stream
  /// completes after [searchDuration] elapses.
  ///
  /// On Android, acquires a Wi-Fi multicast lock for the duration
  /// of the scan to ensure multicast packets are not dropped.
  Stream<SsdpResponse> discover() async* {
    // Deduplicate by device description LOCATION URL. Different search
    // targets may produce responses from the same physical device with
    // different USNs (e.g. device uuid vs. service uuid), but the
    // LOCATION always points to the same device description XML.
    final seenLocations = <String>{};
    final results = <SsdpResponse>[];

    // Acquire multicast lock on Android before opening the socket.
    await MulticastLockManager.acquire();

    RawDatagramSocket? socket;
    try {
      socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0, // Let the OS pick a port.
      );

      debugPrint('SSDP: Bound to port ${socket.port}, sending M-SEARCH…');

      final target = InternetAddress(_multicastAddress);

      // Send M-SEARCH for every search target, twice each for UDP
      // reliability. Stagger sends slightly so the network isn't
      // flooded with packets simultaneously.
      for (final st in _searchTargets) {
        final data = _buildMSearch(st).codeUnits;
        for (var attempt = 0; attempt < 2; attempt++) {
          try {
            socket.send(data, target, _multicastPort);
            debugPrint('SSDP: Sent M-SEARCH for $st (attempt $attempt)');
          } on SocketException catch (e) {
            debugPrint('SSDP: Send failed for $st: $e');
          }
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      }

      // Listen for responses until the search duration elapses.
      final completer = Completer<void>();
      Timer(searchDuration, () {
        if (!completer.isCompleted) completer.complete();
      });

      socket.listen(
        (event) {
          if (event == RawSocketEvent.read) {
            final datagram = socket!.receive();
            if (datagram == null) return;

            final response = String.fromCharCodes(datagram.data);
            final parsed = _parseSsdpResponse(response);
            if (parsed != null && !seenLocations.contains(parsed.location)) {
              seenLocations.add(parsed.location);
              results.add(parsed);
              debugPrint(
                'SSDP: Found device at ${parsed.location} '
                '(server: ${parsed.server})',
              );
            }
          }
        },
        onError: (Object e) {
          debugPrint('SSDP: Socket listen error: $e');
        },
      );

      // Wait for search to complete.
      await completer.future;

      // Small grace period for any in-flight responses.
      await Future<void>.delayed(const Duration(milliseconds: 300));

      debugPrint('SSDP: Discovery complete — ${results.length} device(s).');

      // Yield all collected responses.
      for (final r in results) {
        yield r;
      }
    } finally {
      socket?.close();
      // Release multicast lock after scanning is done.
      await MulticastLockManager.release();
    }
  }

  /// Parses an SSDP HTTP response into an [SsdpResponse].
  ///
  /// Returns null if required headers are missing.
  SsdpResponse? _parseSsdpResponse(String response) {
    final headers = <String, String>{};

    for (final line in response.split('\r\n')) {
      final colonIndex = line.indexOf(':');
      if (colonIndex > 0) {
        final key = line.substring(0, colonIndex).trim().toLowerCase();
        final value = line.substring(colonIndex + 1).trim();
        headers[key] = value;
      }
    }

    final location = headers['location'];
    final usn = headers['usn'];

    if (location == null || usn == null) return null;

    return SsdpResponse(
      location: location,
      usn: usn,
      server: headers['server'] ?? '',
    );
  }
}
