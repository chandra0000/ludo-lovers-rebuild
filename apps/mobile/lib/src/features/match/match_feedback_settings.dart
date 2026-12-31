import 'package:flutter/material.dart';
import '../../game/domain/feedback_preferences.dart';
import '../settings/feedback_settings_controls.dart';

/// The existing in-match sheet reuses the same controls as lobby settings.
class MatchFeedbackSettings extends StatelessWidget {
  const MatchFeedbackSettings({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final FeedbackPreferences value;
  final ValueChanged<FeedbackPreferences> onChanged;
  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          child: FeedbackSettingsControls(value: value, onChanged: onChanged),
        ),
      );
}
