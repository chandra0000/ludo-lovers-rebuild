/// Match and feedback share one plugin cache. Reloads must not run inside an
/// acknowledged write's optimistic-cache window. Single-isolate ordering only.
abstract final class PreferencesOperationQueue {
  static Future<void>? _pending;

  static Future<T> run<T>(Future<T> Function() action) {
    final previous = _pending;
    final result = previous == null ? action() : previous.then((_) => action());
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
}
