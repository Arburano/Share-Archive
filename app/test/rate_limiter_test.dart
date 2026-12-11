import 'package:flutter_test/flutter_test.dart';
import 'package:share_archive/core/rate_limiter.dart';

void main() {
  late DateTime now;
  late RateLimiter limiter;

  setUp(() {
    now = DateTime.utc(2026, 12, 6, 12);
    limiter = RateLimiter({
      'g': const RateLimit(perMinute: 2, perDay: 3),
    }, clock: () => now);
  });

  test('allows up to the per-minute budget, then names the wait', () {
    expect(limiter.tryAcquire('g'), isNull);
    now = now.add(const Duration(seconds: 10));
    expect(limiter.tryAcquire('g'), isNull);
    expect(limiter.tryAcquire('g'), DateTime.utc(2026, 12, 6, 12, 1));
    now = DateTime.utc(2026, 12, 6, 12, 1);
    expect(limiter.tryAcquire('g'), isNull);
  });

  test('stops at the daily budget until midnight Pacific (08:00 UTC)', () {
    for (var i = 0; i < 3; i++) {
      expect(limiter.tryAcquire('g'), isNull);
      now = now.add(const Duration(minutes: 5));
    }
    expect(limiter.usedToday('g'), 3);
    expect(limiter.tryAcquire('g'), DateTime.utc(2026, 12, 7, 8));
    now = DateTime.utc(2026, 12, 7, 8);
    expect(limiter.usedToday('g'), 0);
    expect(limiter.tryAcquire('g'), isNull);
  });

  test('daily counts survive a new limiter with the same store', () {
    final store = MemoryCounterStore();
    final a = RateLimiter(
      {'g': const RateLimit(perMinute: 10, perDay: 10)},
      store: store,
      clock: () => now,
    );
    a
      ..tryAcquire('g')
      ..tryAcquire('g');
    final b = RateLimiter(
      {'g': const RateLimit(perMinute: 10, perDay: 10)},
      store: store,
      clock: () => now,
    );
    expect(b.usedToday('g'), 2);
  });

  test('blockUntil holds requests after a provider 429', () {
    final until = now.add(const Duration(seconds: 34));
    limiter.blockUntil('g', until);
    expect(limiter.tryAcquire('g'), until);
    now = until;
    expect(limiter.tryAcquire('g'), isNull);
  });

  test('nextDayStart crosses month ends', () {
    expect(
      RateLimiter.nextDayStart(DateTime.utc(2026, 12, 31, 20)),
      DateTime.utc(2027, 1, 1, 8),
    );
    expect(
      RateLimiter.nextDayStart(DateTime.utc(2026, 12, 6, 7, 59)),
      DateTime.utc(2026, 12, 6, 8),
    );
  });
}
