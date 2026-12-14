import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/feedback_preferences.dart';

/// One ordered preference boundary shared by lobby and match screen lifetimes.
class FeedbackPreferencesStore {
  const FeedbackPreferencesStore();
  static const storageKey = 'game_feedback_preferences_v1';
  static Future<void>? _pending;

  static Future<T> _ordered<T>(Future<T> Function() action) {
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

  Future<FeedbackPreferences> load() => _ordered(() async {
        final preferences = await SharedPreferences.getInstance();
        // Other preference stores share the plugin cache. Read acknowledged state.
        await preferences.reload();
        final encoded = preferences.get(storageKey);
        if (encoded == null) return const FeedbackPreferences();
        if (encoded is String) {
          try {
            final json = jsonDecode(encoded);
            if (json is! Map<String, dynamic>) {
              throw const FormatException('Invalid feedback settings.');
            }
            return FeedbackPreferences.fromJson(json);
          } on FormatException {
            // Remove only malformed feedback data, retaining match/name settings.
          }
        }
        try {
          if (!await preferences.remove(storageKey)) {
            throw StateError('Game feedback settings could not be removed.');
          }
        } catch (_) {
          await preferences.reload();
          rethrow;
        }
        return const FeedbackPreferences();
      });

  Future<void> save(FeedbackPreferences value) => _ordered(() async {
        final preferences = await SharedPreferences.getInstance();
        try {
          if (!await preferences.setString(
            storageKey,
            jsonEncode(value.toJson()),
          )) {
            throw StateError('Game feedback settings could not be saved.');
          }
        } catch (_) {
          await preferences.reload();
          rethrow;
        }
      });
}
