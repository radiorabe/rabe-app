import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rabe_app/features/program/data/rabe_program_repository.dart';

String _stamp(DateTime t) =>
    t.toIso8601String().substring(0, 19).replaceFirst('T', ' ');

void main() {
  test(
    'show times are read in the station timezone, not the device one',
    () async {
      // Station wall clock is UTC+2, served from a cache a few minutes stale.
      final nowUtc = DateTime.now().toUtc();
      final stationNow = nowUtc.add(const Duration(hours: 2, minutes: -6));
      final body = jsonEncode({
        'station': {'schedulerTime': _stamp(stationNow)},
        'shows': {
          'previous': <Object>[],
          'current': {
            'name': 'Show',
            'starts': '2026-07-01 14:00:00',
            'ends': '2026-07-01 16:00:00',
          },
          'next': <Object>[],
        },
      });
      final repo = RabeProgramRepository(
        httpClient: MockClient((_) async => http.Response(body, 200)),
      );

      final show = (await repo.fetchSchedule()).currentShow!;

      expect(show.starts.toUtc(), DateTime.utc(2026, 7, 1, 12));
      expect(show.ends.toUtc(), DateTime.utc(2026, 7, 1, 14));
      expect(show.starts.isUtc, isFalse);
    },
  );
}
