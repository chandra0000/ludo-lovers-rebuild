import 'package:flutter/foundation.dart';

import '../../game/domain/persistence/saved_match.dart';
import '../../game/infrastructure/persistence/saved_match_store.dart';

/// Serializes match snapshots so earlier asynchronous writes cannot overwrite
/// newer accepted states. A failed write does not poison subsequent saves.
class MatchPersistenceController {
  MatchPersistenceController({Future<void> Function(SavedMatch)? save})
      : _save = save ?? const SavedMatchStore().createWriter(),
        _usesSharedStore = save == null;

  final Future<void> Function(SavedMatch) _save;
  final bool _usesSharedStore;
  Future<void> _queue = Future<void>.value();

  /// Outcome of the last completed write; null before the first completion.
  bool? get lastSaveSucceeded => _lastSaveSucceeded;
  bool? _lastSaveSucceeded;

  Future<void> persist(SavedMatch snapshot) {
    Future<void> write() async {
      try {
        await _save(snapshot);
        _lastSaveSucceeded = true;
      } catch (error) {
        _lastSaveSucceeded = false;
        debugPrint('Could not persist local match: $error');
      }
    }

    // Default writes enqueue immediately at the shared boundary. Per-screen
    // deferral could issue an obsolete save after a newer match's write.
    if (_usesSharedStore) return write();
    _queue = _queue.then((_) => write());
    return _queue;
  }
}
