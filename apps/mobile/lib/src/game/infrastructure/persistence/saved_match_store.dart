import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/persistence/saved_match.dart';

/// Ordered, acknowledged match storage shared by every screen lifetime.
class SavedMatchStore {
  const SavedMatchStore();
  static const _storageKey = 'saved_local_match_v1';
  static Future<void>? _pending;
  static int _generation = 0;

  static Future<T> _ordered<T>(Future<T> Function() operation) {
    final previous = _pending;
    final result =
        previous == null ? operation() : previous.then((_) => operation());
    late final Future<void> tail;
    void release() {
      if (identical(_pending, tail)) _pending = null;
    }

    tail = result.then<void>(
      (_) => release(),
      onError: (Object _, StackTrace __) => release(),
    );
    _pending = tail;
    return result;
  }

  /// New owners and explicit removal supersede late writes from older screens.
  Future<void> Function(SavedMatch) createWriter() {
    final generation = ++_generation;
    return (match) => _save(match, generation);
  }

  Future<void> save(SavedMatch match) => _save(match, null);

  Future<void> _save(SavedMatch match, int? writer) => _ordered(() async {
        final preferences = await SharedPreferences.getInstance();
        if (writer != null && writer != _generation) {
          throw StateError('Saved match writer was superseded');
        }
        try {
          if (!await preferences.setString(_storageKey, match.encode())) {
            throw StateError('Local match storage rejected the write');
          }
        } catch (_) {
          await preferences.reload();
          rethrow;
        }
      });

  Future<SavedMatch?> load({bool refresh = false}) => _ordered(() async {
        final preferences = await SharedPreferences.getInstance();
        if (refresh) await preferences.reload();
        final encoded = preferences.get(_storageKey);
        if (encoded == null) return null;
        if (encoded is String) {
          try {
            return SavedMatch.decode(encoded);
          } on FormatException {
            // Corrupt data is removed inside this same operation, without requeueing.
          } on ArgumentError {
            // Invalid restored enum or identity data is not resumable.
          } on StateError {
            // Invalid restored state is not exposed as a guessed match.
          }
        }
        ++_generation;
        await _remove(preferences);
        return null;
      });

  Future<void> clear() {
    ++_generation;
    return _ordered(() async => _remove(await SharedPreferences.getInstance()));
  }

  Future<void> _remove(SharedPreferences preferences) async {
    try {
      if (!await preferences.remove(_storageKey)) {
        throw StateError('Local match storage rejected removal');
      }
    } catch (_) {
      await preferences.reload();
      rethrow;
    }
  }
}
