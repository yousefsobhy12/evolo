import 'package:evolo/dev/debug_flags.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    // A static flag leaks between tests: always leave it off.
    DebugFlags.simulateSlowLoading = false;
  });

  test('is off by default', () {
    expect(DebugFlags.simulateSlowLoading, isFalse);
  });

  test('can be turned on and off', () {
    DebugFlags.simulateSlowLoading = true;
    expect(DebugFlags.simulateSlowLoading, isTrue);

    DebugFlags.simulateSlowLoading = false;
    expect(DebugFlags.simulateSlowLoading, isFalse);
  });

  test('delaySubscription runs at once when slow loading is off', () {
    var called = 0;
    DebugFlags.delaySubscription(
      isClosed: () => false,
      subscribe: () => called++,
    );

    expect(called, 1);
  });

  test('delaySubscription waits two seconds when slow loading is on', () {
    fakeAsync((async) {
      DebugFlags.simulateSlowLoading = true;
      var called = 0;
      DebugFlags.delaySubscription(
        isClosed: () => false,
        subscribe: () => called++,
      );

      expect(called, 0);
      async.elapse(const Duration(seconds: 1));
      expect(called, 0);
      async.elapse(const Duration(seconds: 1));
      expect(called, 1);
    });
  });

  test('delaySubscription skips the subscription when closed meanwhile', () {
    fakeAsync((async) {
      DebugFlags.simulateSlowLoading = true;
      var closed = false;
      var called = 0;
      DebugFlags.delaySubscription(
        isClosed: () => closed,
        subscribe: () => called++,
      );

      async.elapse(const Duration(seconds: 1));
      closed = true;
      async.elapse(const Duration(seconds: 1));

      expect(called, 0);
    });
  });
}
