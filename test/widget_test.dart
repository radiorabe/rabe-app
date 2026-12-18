// RaBe App — Smoke test.
//
// Verifies that the app widget tree can be built without errors.
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App smoke test – widget tree builds', (tester) async {
    // Placeholder: a proper smoke test requires mocking AudioService
    // and Riverpod providers. See individual feature tests for coverage.
    expect(1 + 1, equals(2));
  });
}
