import '../../game/domain/ludo_game.dart';
import '../../game/domain/mode_registry.dart';
import '../../game/domain/feedback_preferences.dart';
import 'match_feedback_settings.dart';
import 'package:flutter/material.dart';
import '../../theme/app_typography.dart';

/// Presentation-only match menus. Callbacks remain owned by MatchScreen.
class MatchDialogs {
  const MatchDialogs._();

  static Future<String?> showMoreMenu(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF17120B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.help_outline, color: Color(0xFFFFC857)),
              title: const Text('Match rules'),
              onTap: () => Navigator.of(sheetContext).pop('rules'),
            ),
            ListTile(
              leading: const Icon(Icons.tune, color: Color(0xFFFFC857)),
              title: const Text('Game feedback'),
              onTap: () => Navigator.of(sheetContext).pop('feedback'),
            ),
            ListTile(
              leading: const Icon(Icons.restart_alt, color: Color(0xFFFFC857)),
              title: const Text('Restart match'),
              onTap: () => Navigator.of(sheetContext).pop('restart'),
            ),
            ListTile(
              leading: const Icon(Icons.exit_to_app, color: Color(0xFFFFC857)),
              title: const Text('Exit match'),
              onTap: () => Navigator.of(sheetContext).pop('exit'),
            ),
          ],
        ),
      ),
    );
  }

  static Future<bool?> confirmExit(
    BuildContext context, {
    required bool saved,
  }) =>
      _confirm(
        context,
        dialogKey: const Key('confirm_exit_match'),
        title: 'Leave match?',
        message: saved
            ? 'Progress saved on this device. Resume this match from Home.'
            : 'Progress could not be saved. Stay and try again, or leave without guaranteed recovery.',
        cancelKey: const Key('cancel_exit_match'),
        confirmKey: const Key('confirm_leave_match'),
        cancelLabel: 'STAY',
        confirmLabel: 'LEAVE',
      );

  static Future<bool?> confirmRestart(BuildContext context) => _confirm(
        context,
        dialogKey: const Key('confirm_restart_match'),
        title: 'Restart match?',
        message: 'The current local match progress will be replaced.',
        cancelKey: const Key('cancel_restart_match'),
        confirmKey: const Key('confirm_restart_action'),
        cancelLabel: 'CANCEL',
        confirmLabel: 'RESTART',
      );

  static Future<bool?> _confirm(
    BuildContext context, {
    required Key dialogKey,
    required String title,
    required String message,
    required Key cancelKey,
    required Key confirmKey,
    required String cancelLabel,
    required String confirmLabel,
  }) =>
      showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          key: dialogKey,
          scrollable: true,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          backgroundColor: const Color(0xFF17120B),
          title:
              Text(title, style: AppTypography.heading.copyWith(fontSize: 26)),
          content: Text(message),
          actions: [
            TextButton(
              key: cancelKey,
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(cancelLabel),
            ),
            FilledButton(
              key: confirmKey,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(confirmLabel),
            ),
          ],
        ),
      );
  static void showRules(BuildContext context, LudoGame game) {
        final profile = game.ruleProfile;
        final summary =
            '${ModeRegistry.definition(game.configuration.mode).description}\n\n'
            'Profile: ${profile.id}@${profile.version}. Exact finish required.\n'
            'Bonus on six: ${profile.extraTurnOnSix ? 'yes' : 'no'}; '
            'capture: ${profile.extraTurnOnCapture ? 'yes' : 'no'}; '
            'finish: ${profile.extraTurnOnFinish ? 'yes' : 'no'}.\n'
            'Third-six forfeiture: ${profile.threeConsecutiveSixesPenalty ? 'yes' : 'no'}.\n'
            '${game.configuration.isTeamUp ? 'All eight team pawns must finish. Friendly losses do not earn capture bonuses.' : 'Finish ${game.configuration.finishTarget} pawns to win.'}';
        showDialog<void>(
          context: context,
          builder: (dialog) => Theme(
            data: ThemeData.dark(),
            child: AlertDialog(
              title: const Text('Match rules'),
              content: SingleChildScrollView(child: Text(summary)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialog).pop(),
                  child: const Text('CLOSE'),
                ),
              ],
            ),
          ),
        );
  }

  static void showFeedback(
    BuildContext context, {
    required FeedbackPreferences value,
    required ValueChanged<FeedbackPreferences> onChanged,
  }) {
        showModalBottomSheet<void>(
          context: context,
          backgroundColor: const Color(0xFF17120B),
          builder: (_) => Theme(
            data: ThemeData.dark(),
            child: MatchFeedbackSettings(
              value: value,
              onChanged: onChanged,
            ),
          ),
        );
  }

}
