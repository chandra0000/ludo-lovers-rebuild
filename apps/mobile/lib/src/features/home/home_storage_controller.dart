import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../game/domain/persistence/saved_match.dart';
import '../../game/domain/player_color.dart';
import '../../game/infrastructure/persistence/player_name_preferences.dart';
import '../../game/infrastructure/persistence/saved_match_store.dart';

abstract interface class HomeStorage {
  Future<SavedMatch?> loadMatch({bool refresh = false});
  Future<Map<PlayerColor, String>> loadNames();
  Future<void> clearMatch();
}

class LocalHomeStorage implements HomeStorage {
  const LocalHomeStorage();
  @override
  Future<SavedMatch?> loadMatch({bool refresh = false}) =>
      const SavedMatchStore().load(refresh: refresh);
  @override
  Future<Map<PlayerColor, String>> loadNames() =>
      const PlayerNamePreferences().load();
  @override
  Future<void> clearMatch() => const SavedMatchStore().clear();
}

enum HomeMatchStorageProblem { read, removal }

/// Lobby-only I/O coordination. It does not dispatch gameplay commands.
class HomeStorageController extends ChangeNotifier {
  HomeStorageController({
    this.storage = const LocalHomeStorage(),
    this.readDeadline = const Duration(seconds: 8),
  });
  final HomeStorage storage;
  final Duration readDeadline;
  SavedMatch? savedMatch;
  Map<PlayerColor, String> names = const {};
  HomeMatchStorageProblem? matchProblem;
  bool namesFailed = false;
  bool loadingMatch = true;
  bool loadingNames = true;
  bool discarding = false;
  bool slowRemoval = false;
  bool _disposed = false;
  bool _requiresFreshMatchRead = false;
  int _matchEpoch = 0;
  int _namesEpoch = 0;
  Timer? _removalNotice;
  final _cancelReads = <VoidCallback>{};

  bool get loading => loadingMatch || loadingNames;
  bool get failed => matchProblem != null || namesFailed;
  bool get ready => !loading && !failed && !discarding;

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<T> _read<T>(Future<T> Function() load) async {
    final result = Completer<T>();
    final timeout = Timer(readDeadline, () {
      if (!result.isCompleted) {
        result.completeError(TimeoutException('Local data read unconfirmed'));
      }
    });
    void cancel() {
      timeout.cancel();
      if (!result.isCompleted) {
        result.completeError(StateError('Lobby disposed'));
      }
    }

    _cancelReads.add(cancel);
    // Attach both handlers even when disposal/timeout wins. The platform read
    // cannot be cancelled, and a late platform error must remain consumed.
    Future<T>.sync(load).then<void>(
      (value) {
        if (!result.isCompleted) result.complete(value);
      },
      onError: (Object error, StackTrace stack) {
        if (!result.isCompleted) result.completeError(error, stack);
      },
    );
    try {
      return await result.future;
    } finally {
      timeout.cancel();
      _cancelReads.remove(cancel);
    }
  }

  Future<void> reload() async {
    await Future.wait([refreshMatch(), refreshNames()]);
  }

  Future<void> refreshMatch() async {
    if (_disposed || discarding) return;
    final epoch = ++_matchEpoch;
    loadingMatch = true;
    _emit();
    try {
      final saved = await _read(
        () => storage.loadMatch(refresh: _requiresFreshMatchRead),
      );
      if (_disposed || epoch != _matchEpoch) return;
      savedMatch = saved;
      _requiresFreshMatchRead = false;
      matchProblem = null;
    } catch (_) {
      if (_disposed || epoch != _matchEpoch) return;
      matchProblem = HomeMatchStorageProblem.read;
    } finally {
      if (!_disposed && epoch == _matchEpoch) {
        loadingMatch = false;
        _emit();
      }
    }
  }

  Future<void> refreshNames() async {
    if (_disposed || discarding) return;
    final epoch = ++_namesEpoch;
    loadingNames = true;
    _emit();
    try {
      final loaded = await _read(storage.loadNames);
      if (_disposed || epoch != _namesEpoch) return;
      names = Map.unmodifiable(loaded);
      namesFailed = false;
    } catch (_) {
      if (_disposed || epoch != _namesEpoch) return;
      namesFailed = true;
    } finally {
      if (!_disposed && epoch == _namesEpoch) {
        loadingNames = false;
        _emit();
      }
    }
  }

  Future<void> discard() async {
    if (_disposed || !ready || savedMatch == null) return;
    final epoch = ++_matchEpoch;
    _requiresFreshMatchRead = true;
    discarding = true;
    slowRemoval = false;
    _emit();
    // A platform write cannot be cancelled by Future.timeout. Keep match entry
    // guarded until its actual acknowledgement, including after this notice.
    _removalNotice = Timer(readDeadline, () {
      if (_disposed || epoch != _matchEpoch || !discarding) return;
      slowRemoval = true;
      _emit();
    });
    try {
      await storage.clearMatch();
      if (_disposed || epoch != _matchEpoch) return;
      savedMatch = null;
      _requiresFreshMatchRead = false;
      matchProblem = null;
    } catch (_) {
      if (_disposed || epoch != _matchEpoch) return;
      matchProblem = HomeMatchStorageProblem.removal;
    } finally {
      _removalNotice?.cancel();
      if (!_disposed && epoch == _matchEpoch) {
        discarding = false;
        slowRemoval = false;
        _emit();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _matchEpoch++;
    _namesEpoch++;
    _removalNotice?.cancel();
    for (final cancel in _cancelReads.toList()) {
      cancel();
    }
    super.dispose();
  }
}
