/// Deterministic 32-bit seeded PRNG (Mulberry32) with serializable state.
///
/// Using 32-bit unsigned masking ensures identical sequences across all Dart
/// runtimes (Android, iOS, desktop VM, tests) regardless of integer width.
class SeededRng {
  SeededRng(int seed) : _state = seed & _mask32;

  SeededRng.fromState(int state) : _state = state & _mask32;

  static const int _mask32 = 0xFFFFFFFF;

  int _state;

  /// Current serializable generator state.
  int get state => _state;

  /// Returns the next unsigned 32-bit integer in `[0, 2^32 - 1]`.
  int nextUint32() {
    _state = (_state + 0x6D2B79F5) & _mask32;
    var t = _state;
    t = _mul32(t ^ (t >>> 15), t | 1);
    t = (t ^ (t + _mul32(t ^ (t >>> 7), t | 61))) & _mask32;
    return (t ^ (t >>> 14)) & _mask32;
  }

  /// Returns a double in `[0.0, 1.0)`.
  double nextDouble() => nextUint32() / 4294967296.0;

  /// Returns an integer in `[0, max - 1]`.
  int nextInt(int max) {
    if (max <= 0) {
      throw RangeError.value(max, 'max', 'Must be positive');
    }
    return nextUint32() % max;
  }

  /// Creates an independent copy at the exact same state.
  SeededRng copy() => SeededRng.fromState(_state);

  /// 32-bit integer multiplication safe against 64-bit signed overflow.
  static int _mul32(int a, int b) {
    final aLo = a & 0xFFFF;
    final aHi = (a >>> 16) & 0xFFFF;
    final bLo = b & 0xFFFF;
    final bHi = (b >>> 16) & 0xFFFF;
    final lo = aLo * bLo;
    final mid = ((aHi * bLo) + (aLo * bHi)) & 0xFFFF;
    return (lo + (mid << 16)) & _mask32;
  }
}
