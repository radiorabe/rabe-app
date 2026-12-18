/// Core — RaBe Songticker API client.
///
/// Fetches and parses the "now playing" XML from the RaBe
/// songticker endpoint:
///   https://songticker.rabe.ch/songticker/0.9.3/current.xml
///
/// The XML schema looks like:
/// ```xml
/// <ticker>
///   <show id="...">
///     <name>Klangbecken</name>
///     <link xlink:href="https://rabe.ch/klangbecken">…</link>
///     <startTime>…</startTime>
///     <endTime>…</endTime>
///   </show>
///   <track id="...">
///     <show ref="...">Klangbecken</show>
///     <artist>DJ Koze</artist>
///     <title>Buschtaxi</title>
///     <startTime>…</startTime>
///     <endTime>…</endTime>
///   </track>
/// </ticker>
/// ```
library;

import 'dart:convert' show utf8;

import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

import '../../features/now_playing/domain/now_playing.dart';

/// Client for the RaBe songticker XML API.
///
/// Responsible only for HTTP transport + XML parsing.
/// The repository layer handles polling, caching, and streaming.
class RabeSongtickerClient {
  RabeSongtickerClient({http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;

  /// The songticker endpoint returning the current track/show.
  static const String _endpoint =
      'https://songticker.rabe.ch/songticker/0.9.3/current.xml';

  /// Fetches the current "now playing" metadata.
  ///
  /// Returns [NowPlaying.empty] if the request fails or the
  /// response cannot be parsed.
  Future<NowPlaying> fetchNowPlaying() async {
    final response = await _httpClient
        .get(Uri.parse(_endpoint))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      return NowPlaying.empty;
    }

    // Decode as UTF-8 explicitly. The server returns Content-Type: text/xml
    // without a charset parameter, so response.body would default to Latin-1
    // (per HTTP/1.1 RFC 2616 §3.7.1), corrupting multi-byte characters like
    // smart quotes (e.g. ' → â€™).
    final body = utf8.decode(response.bodyBytes);
    return _parseXml(body);
  }

  /// Release the underlying HTTP client.
  void close() => _httpClient.close();

  // ── XML parsing ────────────────────────────

  /// Parses the songticker XML into a [NowPlaying] value.
  NowPlaying _parseXml(String body) {
    try {
      final document = XmlDocument.parse(body);
      final ticker = document.rootElement;

      // ── Show element ──
      final showElement = ticker.getElement('show');
      final showName = _text(showElement, 'name');
      final showUrl = _linkHref(showElement);
      final showStartTime = _dateTime(showElement, 'startTime');
      final showEndTime = _dateTime(showElement, 'endTime');

      // ── Track element ──
      final trackElement = ticker.getElement('track');
      final artist = _text(trackElement, 'artist');
      final title = _text(trackElement, 'title') ?? '';
      final trackStartTime = _dateTime(trackElement, 'startTime');
      final trackEndTime = _dateTime(trackElement, 'endTime');

      if (title.isEmpty) return NowPlaying.empty;

      return NowPlaying(
        title: title,
        artist: artist,
        show: showName,
        showUrl: showUrl,
        trackStartTime: trackStartTime,
        trackEndTime: trackEndTime,
        showStartTime: showStartTime,
        showEndTime: showEndTime,
      );
    } catch (_) {
      return NowPlaying.empty;
    }
  }

  /// Extracts text content of a child element.
  String? _text(XmlElement? parent, String childName) {
    final child = parent?.getElement(childName);
    final value = child?.innerText.trim();
    return (value != null && value.isNotEmpty) ? value : null;
  }

  /// Extracts the xlink:href attribute from a <link> child element.
  String? _linkHref(XmlElement? parent) {
    final link = parent?.getElement('link');
    if (link == null) return null;

    // The href lives in the xlink namespace.
    final href = link.getAttribute(
      'href',
      namespaceUri: 'http://www.w3.org/1999/xlink',
    );
    return (href != null && href.isNotEmpty) ? href : null;
  }

  /// Parses an ISO 8601 timestamp from a child element.
  DateTime? _dateTime(XmlElement? parent, String childName) {
    final raw = _text(parent, childName);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }
}
