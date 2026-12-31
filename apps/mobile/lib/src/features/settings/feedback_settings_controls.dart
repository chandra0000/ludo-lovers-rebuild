import 'package:flutter/material.dart';
import '../../game/domain/feedback_preferences.dart';
import '../../theme/app_typography.dart';

class FeedbackSettingsControls extends StatefulWidget {
  const FeedbackSettingsControls({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });
  final FeedbackPreferences value;
  final bool enabled;
  final ValueChanged<FeedbackPreferences> onChanged;
  @override
  State<FeedbackSettingsControls> createState() =>
      _FeedbackSettingsControlsState();
}

class _FeedbackSettingsControlsState extends State<FeedbackSettingsControls> {
  late FeedbackPreferences _value = widget.value;
  @override
  void didUpdateWidget(covariant FeedbackSettingsControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _value = widget.value;
  }

  void _change(FeedbackPreferences value) {
    setState(() => _value = value);
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'GAME FEEDBACK',
              style: AppTypography.status,
            ),
          ),
          SwitchListTile(
            key: const Key('game_sound'),
            title: const Text('Game sounds'),
            subtitle: const Text('Game audio'),
            value: _value.sound,
            onChanged: widget.enabled
                ? (v) => _change(_value.copyWith(sound: v))
                : null,
          ),
          SwitchListTile(
            key: const Key('game_haptics'),
            title: const Text('Haptic feedback'),
            value: _value.haptics,
            onChanged: widget.enabled
                ? (v) => _change(_value.copyWith(haptics: v))
                : null,
          ),
          SwitchListTile(
            key: const Key('game_reduce_motion'),
            title: const Text('Reduce game motion'),
            subtitle: const Text(
              'System reduced-motion settings always take priority',
            ),
            value: _value.reduceMotion,
            onChanged: widget.enabled
                ? (v) => _change(_value.copyWith(reduceMotion: v))
                : null,
          ),
        ],
      );
}
