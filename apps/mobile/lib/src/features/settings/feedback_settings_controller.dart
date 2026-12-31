import 'package:flutter/foundation.dart';
import '../../game/domain/feedback_preferences.dart';
import '../../game/infrastructure/persistence/feedback_preferences_store.dart';

/// Device preferences only; never owns a match or dispatches game commands.
class FeedbackSettingsController extends ChangeNotifier {
  FeedbackSettingsController({
    Future<FeedbackPreferences> Function()? load,
    Future<void> Function(FeedbackPreferences)? save,
  })  : _load = load ?? const FeedbackPreferencesStore().load,
        _save = save ?? const FeedbackPreferencesStore().save;
  final Future<FeedbackPreferences> Function() _load;
  final Future<void> Function(FeedbackPreferences) _save;
  FeedbackPreferences _value = const FeedbackPreferences();
  bool _ready = false;
  bool _loading = false;
  bool _loadFailed = false;
  bool _saveFailed = false;
  bool _hasSaved = false;
  int _revision = 0;
  int _writes = 0;
  bool _disposed = false;
  bool get saving => _writes > 0;
  FeedbackPreferences get value => _value;
  bool get ready => _ready;
  bool get loading => _loading;
  bool get loadFailed => _loadFailed;
  bool get saveFailed => _saveFailed;
  bool get hasSaved => _hasSaved;

  Future<void> load() async {
    if (_disposed || _loading || _ready) return;
    _loading = true;
    _loadFailed = false;
    notifyListeners();
    try {
      final restored = await _load();
      if (_disposed) return;
      _value = restored;
      _ready = true;
    } catch (_) {
      if (!_disposed) _loadFailed = true;
    } finally {
      if (!_disposed) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> change(FeedbackPreferences next) async {
    if (_disposed || !_ready) return;
    _value = next;
    final revision = ++_revision;
    _writes++;
    _saveFailed = false;
    _hasSaved = false;
    notifyListeners();
    try {
      await _save(next);
      if (!_disposed && revision == _revision) _hasSaved = true;
    } catch (_) {
      if (!_disposed && revision == _revision) _saveFailed = true;
    } finally {
      if (!_disposed) {
        _writes--;
        notifyListeners();
      }
    }
  }

  Future<void> retrySave() => change(_value);

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
