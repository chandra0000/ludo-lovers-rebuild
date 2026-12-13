import 'package:flutter/material.dart';

import '../../game/domain/mode_registry.dart';
import '../../theme/app_typography.dart';
import '../match/royal_backdrop.dart';

/// Read-only guidance derived from the same registry used to create matches.
class LocalPlayGuideScreen extends StatelessWidget {
  const LocalPlayGuideScreen({
    super.key,
    this.allowInternalModes = ModeRegistry.internalBuild,
  });

  final bool allowInternalModes;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTypography.background,
        appBar: AppBar(
          backgroundColor: AppTypography.background,
          foregroundColor: AppTypography.gold,
          toolbarHeight: 72,
          title: const Text('Help'),
        ),
        body: RoyalBackdrop(
          child: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ListView(
                  key: const Key('local_play_guide'),
                  padding: const EdgeInsets.all(20),
                  children: [
                    _heading('Ready to play?'),
                    const Text(
                      'Choose a local game, set your player names and pass the '
                      'phone between turns. No account is needed for local play.',
                      style: AppTypography.body,
                    ),
                    _heading('Set up your table'),
                    const Text(
                      'Play with two, three or four seats where the selected '
                      'mode allows. Two-player games use opposite colours. '
                      'VS Computer lets you choose computer opponents and '
                      'Easy, Medium or Hard difficulty.',
                      style: AppTypography.body,
                    ),
                    _heading('Roll, then move'),
                    const Text(
                      'Tap the gold die when it is your turn. A six releases a '
                      'pawn from its yard. Tap a highlighted legal pawn to move; '
                      'equivalent or single choices may move automatically. '
                      'For a stack, use the separate on-board pawn targets or '
                      'the accessible pawn actions. Wait for movement to finish '
                      'before rolling again.',
                      style: AppTypography.body,
                    ),
                    _heading('Pick your rules'),
                    const Text(
                      'Modes use different capture and bonus rules. Review '
                      'your choice before starting; an existing saved match '
                      'keeps the rules it began with.',
                      style: AppTypography.body,
                    ),
                    for (final definition in ModeRegistry.definitions)
                      if (ModeRegistry.canPlay(
                        definition.mode,
                        allowInternal: allowInternalModes,
                      ))
                        _modeGuide(definition),
                    _heading('Save and return'),
                    const Text(
                      'Return to the lobby using the match exit controls. '
                      'A saved game appears as Resume Saved Match on this '
                      'device. Keep the app data to keep that save. '
                      'Discard Saved Match removes the local saved game.',
                      style: AppTypography.body,
                    ),
                    _heading('Comfort and local interactions'),
                    const Text(
                      'Open Settings in a match for game sounds, haptics and '
                      'reduced motion. System reduced-motion settings take '
                      'priority. Profile chat and emoji are local reactions '
                      'on this device, not messages to online players.',
                      style: AppTypography.body,
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Widget _heading(String label) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 12),
        child: Semantics(
          header: true,
          child: Text(label, style: AppTypography.playerName),
        ),
      );

  Widget _modeGuide(ModeDefinition definition) {
    final profile = definition.ruleProfile;
    final bonuses = [
      if (profile.extraTurnOnSix) 'rolling a six',
      if (profile.extraTurnOnCapture) 'capturing an opponent',
      if (profile.extraTurnOnFinish) 'finishing a pawn',
    ];
    return Card(
      color: const Color(0xFF12121A),
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(definition.name, style: AppTypography.playerName),
            ),
            const SizedBox(height: 8),
            Text(definition.description, style: AppTypography.body),
            const SizedBox(height: 8),
            Text(
              '${definition.playerCounts.join(', ')} players',
              style: AppTypography.body,
            ),
            Text(
              'Bonus rolls: ${bonuses.join(', ')}.',
              style: AppTypography.body,
            ),
            Text(
              profile.threeConsecutiveSixesPenalty
                  ? 'Three consecutive sixes: the third roll forfeits the turn.'
                  : 'No three-sixes penalty in this mode.',
              style: AppTypography.body,
            ),
          ],
        ),
      ),
    );
  }
}
