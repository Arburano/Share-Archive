/// Request budget of one provider model on its free tier.
class RateLimit {
  const RateLimit({required this.perMinute, required this.perDay});

  final int perMinute;
  final int perDay;
}

/// Small integer counters kept on this device (request counts, retry
/// attempts); never in `Inbox/`.
abstract interface class CounterStore {
  int read(String key);
  void write(String key, int value);
}

class MemoryCounterStore implements CounterStore {
  final _values = <String, int>{};

  @override
  int read(String key) => _values[key] ?? 0;

  @override
  void write(String key, int value) => _values[key] = value;
}

/// Sliding-minute and per-day budgets per provider key (docs/providers.md).
///
/// Free-tier daily quotas reset at midnight Pacific time; the day boundary
/// is approximated as UTC−8.
class RateLimiter {
  RateLimiter(this.limits, {CounterStore? store, DateTime Function()? clock})
    : _store = store ?? MemoryCounterStore(),
      _clock = clock ?? DateTime.now;

  final Map<String, RateLimit> limits;
  final CounterStore _store;
  final DateTime Function() _clock;
  final _recent = <String, List<DateTime>>{};
  final _blockedUntil = <String, DateTime>{};

  static const _dayOffset = Duration(hours: -8);

  /// Reserves one request for [key]. Returns `null` when the request may go
  /// now, otherwise the earliest time to try again.
  DateTime? tryAcquire(String key) {
    final limit = limits[key];
    if (limit == null) throw ArgumentError('No rate limit for $key');
    final now = _clock().toUtc();

    final blocked = _blockedUntil[key];
    if (blocked != null) {
      if (now.isBefore(blocked)) return blocked;
      _blockedUntil.remove(key);
    }

    if (usedToday(key) >= limit.perDay) return nextDayStart(now);

    final recent = _recent.putIfAbsent(key, () => [])
      ..removeWhere((t) => now.difference(t) >= const Duration(minutes: 1));
    if (recent.length >= limit.perMinute) {
      return recent.first.add(const Duration(minutes: 1));
    }

    recent.add(now);
    _store.write(_dayKey(key, now), usedToday(key) + 1);
    return null;
  }

  /// The provider refused with a quota error: wait until [until].
  void blockUntil(String key, DateTime until) {
    final current = _blockedUntil[key];
    if (current == null || until.isAfter(current)) {
      _blockedUntil[key] = until.toUtc();
    }
  }

  /// Requests sent for [key] in the current quota day.
  int usedToday(String key) => _store.read(_dayKey(key, _clock().toUtc()));

  /// Start of the next quota day after [now].
  static DateTime nextDayStart(DateTime now) {
    final shifted = now.toUtc().add(_dayOffset);
    return DateTime.utc(
      shifted.year,
      shifted.month,
      shifted.day + 1,
    ).subtract(_dayOffset);
  }

  static String _dayKey(String key, DateTime now) {
    final d = now.add(_dayOffset);
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return 'usage.$key.${d.year}-$m-$day';
  }
}
