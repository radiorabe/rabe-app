/// Program — LibreTime API client.
///
/// Fetches and parses the "live-info-v2" JSON from the RaBe
/// LibreTime endpoint:
///   https://songticker.rabe.ch/libretime/live-info-v2.json
///
/// Responsible only for HTTP transport + JSON parsing.
/// The repository layer handles domain mapping and error handling.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'live_info_dto.dart';

/// Client for the RaBe LibreTime live-info-v2 API.
///
/// Fetches the full schedule (previous, current, next shows)
/// from the LibreTime JSON endpoint.
class RabeLibretimeClient {
  RabeLibretimeClient({http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;

  /// The LibreTime endpoint returning the full schedule.
  static const String _endpoint =
      'https://songticker.rabe.ch/libretime/live-info-v2.json';

  /// Fetches the current live-info-v2 schedule.
  ///
  /// Throws on network errors or non-200 responses so the
  /// repository can decide how to handle failures.
  Future<LiveInfoResponse> fetchLiveInfo() async {
    final response = await _httpClient
        .get(Uri.parse(_endpoint))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('LibreTime API returned status ${response.statusCode}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return LiveInfoResponse.fromJson(json);
  }

  /// Release the underlying HTTP client.
  void close() => _httpClient.close();
}
