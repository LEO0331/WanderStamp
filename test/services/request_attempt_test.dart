import 'package:flutter_test/flutter_test.dart';
import 'package:wander_stamp/services/request_attempt.dart';

void main() {
  test('retry keeps its key until a successful result clears it', () {
    final first = RequestAttempt.getOrCreate();
    expect(first, matches(RegExp(r'^[A-Za-z0-9_-]{43}$')));
    expect(RequestAttempt.getOrCreate(), first);
    RequestAttempt.complete('not-the-active-key');
    expect(RequestAttempt.getOrCreate(), first);
    RequestAttempt.complete(first);
    final next = RequestAttempt.getOrCreate();
    expect(next, isNot(first));
    RequestAttempt.complete(next);
  });
}
