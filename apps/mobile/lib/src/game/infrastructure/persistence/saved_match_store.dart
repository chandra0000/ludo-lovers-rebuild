import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/persistence/saved_match.dart';

class SavedMatchStore {
  const SavedMatchStore();

  static const _storageKey = 'saved_local_match_v1';

  Future<void> save(SavedMatch match) async {
    final preferences = await SharedPreferences.getInstance();
    final persisted = await preferences.setString(_storageKey, match.encode());
    if (!persisted) {
      throw StateError('Local match storage rejected the write');
    }
  }

  Future<SavedMatch?> load({bool refresh = false}) async {
    final preferences = await SharedPreferences.getInstance();
    if (refresh) await preferences.reload();
    final encoded = preferences.get(_storageKey);
    if (encoded == null) return null;
    if (encoded is! String) {
      await preferences.remove(_storageKey);
      return null;
    }
    try {
      return SavedMatch.decode(encoded);
    } on FormatException {
      await preferences.remove(_storageKey);
      return null;
    } on ArgumentError {
      await preferences.remove(_storageKey);
      return null;
    } on StateError {
      await preferences.remove(_storageKey);
      return null;
    }
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    try {
      if (!await preferences.remove(_storageKey)) {
        throw StateError('Local match storage rejected removal');
      }
    } catch (_) {
      // The plugin changes its cache before native acknowledgement. Reconcile
      // it after any rejected or thrown removal; never report false success.
      await preferences.reload();
      rethrow;
    }
  }
}
