// Copyright (c) 2012, the Dart project authors. All rights reserved.
// Adapted from Dart SDK's VM math_patch.dart under the BSD license bundled at
// assets/licenses/dart-sdk-mwc-LICENSE. BigInt preserves native 64-bit semantics.

/// Versioned continuation of the pinned Dart VM's seeded human dice sequence.
/// This is local randomness metadata, never an online authority or rule profile.
class LocalDiceState {
  const LocalDiceState._(this.low, this.high);
  static const algorithm = 'dart-vm-mwc@1';
  static final _mask32 = (BigInt.one << 32) - BigInt.one;
  static final _mask64 = (BigInt.one << 64) - BigInt.one;
  static final _multiplier = BigInt.from(0xffffda61);
  final int low;
  final int high;

  static BigInt _advance(BigInt value) =>
      (_multiplier * (value & _mask32) + (value >> 32)) & _mask64;
  static LocalDiceState _fromBits(BigInt value) {
    if (value <= BigInt.zero ||
        value >= (_multiplier << 32) - BigInt.one) {
      throw const FormatException('Degenerate local dice state');
    }
    return LocalDiceState._(
        (value & _mask32).toInt(), (value >> 32).toInt());
  }

  factory LocalDiceState.seeded(int seed) {
    var n = BigInt.from(seed) & _mask64;
    n = ((~n) + (n << 21)) & _mask64;
    n = n ^ (n >> 24);
    n = (n * BigInt.from(265)) & _mask64;
    n = n ^ (n >> 14);
    n = (n * BigInt.from(21)) & _mask64;
    n = n ^ (n >> 28);
    n = (n + (n << 31)) & _mask64;
    if (n == BigInt.zero) n = BigInt.from(0x5a17);
    for (var i = 0; i < 4; i++) {
      n = _advance(n);
    }
    return _fromBits(n);
  }

  /// Same rejection sampling as Random(seed).nextInt(6) + 1 on pinned native VM.
  (LocalDiceState, int) next() {
    var bits = (BigInt.from(high) << 32) | BigInt.from(low);
    int sample;
    int result;
    do {
      bits = _advance(bits);
      sample = (bits & _mask32).toInt();
      result = sample % 6;
    } while (sample - result + 6 > 0x100000000);
    return (_fromBits(bits), result + 1);
  }

  Map<String, Object> toJson() =>
      {'algorithm': algorithm, 'low': low, 'high': high};

  factory LocalDiceState.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['algorithm'] != algorithm ||
        value['low'] is! int ||
        value['high'] is! int) {
      throw const FormatException('Malformed local dice state');
    }
    final low = value['low'] as int;
    final high = value['high'] as int;
    if (low < 0 ||
        low > 0xffffffff ||
        high < 0 ||
        high > 0xffffffff ||
        (low == 0 && high == 0)) {
      throw const FormatException('Invalid local dice state');
    }
    return _fromBits((BigInt.from(high) << 32) | BigInt.from(low));
  }
}
