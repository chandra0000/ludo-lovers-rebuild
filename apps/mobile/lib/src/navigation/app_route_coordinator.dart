/// One pending application destination, including its return/reload operation.
/// The route owner retains navigation and widget lifecycle responsibilities.
class AppRouteCoordinator {
  bool _opening = false;
  bool _disposed = false;

  Future<void> open(Future<void> Function() action) async {
    if (_opening || _disposed) return;
    _opening = true;
    try {
      await action();
    } finally {
      _opening = false;
    }
  }

  void dispose() => _disposed = true;
}
