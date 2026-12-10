import '../../theme/app_typography.dart';
import 'package:flutter/material.dart';

import '../../game/domain/persistence/saved_match.dart';
import '../../game/domain/mode_registry.dart';
import '../../game/domain/match_configuration.dart';
import '../../game/domain/player_color.dart';
import '../../game/infrastructure/persistence/player_name_preferences.dart';
import '../../game/infrastructure/persistence/saved_match_store.dart';
import '../match/match_screen.dart';
import '../match/royal_backdrop.dart';
import '../onboarding/onboarding_screen.dart';
import '../setup/game_setup_screen.dart';
import '../setup/mode_selection_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.allowInternalModes = ModeRegistry.internalBuild,
  });
  final bool allowInternalModes;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _avatar = 'assets/images/board/extracted/avatar_aldo.webp';
  static const _gold = Color(0xFFFFC857);
  final SavedMatchStore _savedMatchStore = const SavedMatchStore();
  SavedMatch? _savedMatch;
  String? _playerName;
  bool _openingQuickStart = false;
  bool get _canResumeSaved =>
      _savedMatch != null &&
      ModeRegistry.canPlay(
        _savedMatch!.game.configuration.mode,
        allowInternal: widget.allowInternalModes,
      );

  @override
  void initState() {
    super.initState();
    _loadSavedMatch();
    _loadPlayerName();
  }

  Future<void> _loadSavedMatch() async {
    final saved = await _savedMatchStore.load();
    if (mounted) setState(() => _savedMatch = saved);
  }

  Future<void> _loadPlayerName() async {
    final names = await const PlayerNamePreferences().load();
    if (mounted) setState(() => _playerName = names[PlayerColor.orange]);
  }

  Future<void> _discardSavedMatch() async {
    await _savedMatchStore.clear();
    if (mounted) setState(() => _savedMatch = null);
  }

  static const _background = Color(0xFF080808);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 18;
    final logoSize =
        largeText ? 80.0 : (width * .29).clamp(88.0, 132.0).toDouble();

    return Scaffold(
      backgroundColor: _background,
      body: RoyalBackdrop(
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: largeText ? 16 : 24,
                  vertical: 16,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Edit player names',
                            onPressed: () => _openSetup(),
                            icon: const Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                CircleAvatar(
                                  radius: 26,
                                  backgroundColor: _gold,
                                  child: CircleAvatar(
                                    radius: 24,
                                    backgroundImage: AssetImage(_avatar),
                                  ),
                                ),
                                CircleAvatar(
                                  radius: 9,
                                  backgroundColor: _gold,
                                  child: Icon(
                                    Icons.edit,
                                    size: 12,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _playerName ?? 'Player',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.playerName,
                                ),
                                if (!largeText)
                                  const Text(
                                    'LUDO LOVERS',
                                    style: AppTypography.heading,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (largeText)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            'LUDO LOVERS',
                            textAlign: TextAlign.center,
                            style: AppTypography.heading,
                          ),
                        ),
                      SizedBox(
                        height: logoSize + 20,
                        width: double.infinity,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            gradient: RadialGradient(
                              radius: .54,
                              colors: [
                                Color(0xCC7B358D),
                                Color(0x887A390C),
                                Colors.transparent,
                              ],
                            ),
                          ),
                          child: Center(
                            child: ClipOval(
                              child: Image.asset(
                                'assets/images/branding/ludo_lovers_icon.webp',
                                key: const Key('brand_logo'),
                                width: logoSize,
                                height: logoSize,
                                fit: BoxFit.cover,
                                filterQuality: FilterQuality.high,
                                semanticLabel: 'Ludo Lovers',
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (_savedMatch != null) ...[
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            key: const Key('resume_saved_match'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _gold,
                              side: const BorderSide(color: _gold),
                              minimumSize: const Size.fromHeight(52),
                            ),
                            onPressed: _canResumeSaved
                                ? () => Navigator.of(context)
                                    .push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => MatchScreen(
                                          initialGame: _savedMatch!.game,
                                          aiPlayers: _savedMatch!.aiPlayers,
                                          aiSeed: _savedMatch!.aiSeed,
                                          profiles: _savedMatch!.profiles,
                                          aiDifficulty:
                                              _savedMatch!.aiDifficulty,
                                        ),
                                      ),
                                    )
                                    .then((_) => _loadSavedMatch())
                                : null,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('RESUME SAVED MATCH'),
                          ),
                        ),
                        if (!_canResumeSaved)
                          const Text(
                            'This saved mode is not enabled in this build.',
                            style: TextStyle(color: Colors.white70),
                          ),
                        TextButton(
                          key: const Key('discard_saved_match'),
                          onPressed: _discardSavedMatch,
                          child: const Text(
                            'DISCARD SAVED MATCH',
                            style: TextStyle(color: Colors.white54),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      DecoratedBox(
                        decoration: const ShapeDecoration(
                          shape: StadiumBorder(),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFFFE48A), Color(0xFFF7A218)],
                          ),
                        ),
                        child: FilledButton(
                          key: const Key('open_game_setup'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: const Color(0xFF17110A),
                            minimumSize: const Size(double.infinity, 56),
                            shape: const StadiumBorder(
                              side: BorderSide(color: Color(0xFFFFEA9A)),
                            ),
                            elevation: 0,
                          ),
                          onPressed: () => _openSetup(),
                          child: Text(
                            'PLAY NOW',
                            style: AppTypography.button.copyWith(
                              fontSize: 18,
                              letterSpacing: 1.1,
                              color: const Color(0xFF17110A),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const Key('open_onboarding_guide'),
                          onPressed: _openQuickStart,
                          icon: const Icon(Icons.help_outline_rounded),
                          label: const Text(
                            'Quick start guide',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      _modeChoices(largeText),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: const Key('open_mode_selection'),
                        onPressed: _openModeSelection,
                        icon: const Icon(Icons.dashboard_customize_outlined),
                        label: const Text('EXPLORE GAME MODES'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeChoices(bool stacked) {
    final tiles = [
      _modeTile(
        'Classic',
        Icons.public_rounded,
        const Color(0xFFA5E651),
        mode: MatchMode.classic,
      ),
      _modeTile(
        'Quick',
        Icons.bolt_rounded,
        const Color(0xFFFF72B8),
        mode: MatchMode.quick,
      ),
      _modeTile(
        'Team Up',
        Icons.groups_rounded,
        const Color(0xFFC0B6FF),
        mode: MatchMode.teamUp,
      ),
      _modeTile(
        'VS Computer',
        Icons.smart_toy_rounded,
        const Color(0xFF72D9FC),
        computer: true,
      ),
      _modeTile(
        'Local',
        Icons.devices_rounded,
        const Color(0xFFFFD36B),
        mode: MatchMode.classic,
      ),
    ];
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < tiles.length; index++)
            Padding(
              padding:
                  EdgeInsets.only(bottom: index == tiles.length - 1 ? 0 : 10),
              child: tiles[index],
            ),
        ],
      );
    }
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: tiles[0]),
            const SizedBox(width: 8),
            Expanded(child: tiles[1]),
            const SizedBox(width: 8),
            Expanded(child: tiles[2]),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: tiles[3]),
            const SizedBox(width: 10),
            Expanded(child: tiles[4]),
          ],
        ),
      ],
    );
  }

  Future<void> _openQuickStart() async {
    if (_openingQuickStart) return;
    _openingQuickStart = true;
    try {
      final navigator = Navigator.of(context);
      await navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => OnboardingScreen(onComplete: () => navigator.pop()),
        ),
      );
    } finally {
      _openingQuickStart = false;
    }
  }

  Future<void> _openModeSelection() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ModeSelectionScreen(
          allowInternalModes: widget.allowInternalModes,
        ),
      ),
    );
    await Future.wait([_loadSavedMatch(), _loadPlayerName()]);
  }

  Future<void> _openSetup({
    MatchMode mode = MatchMode.compatibility,
    bool computer = false,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameSetupScreen(
          mode: mode,
          preferComputer: computer,
          allowInternalModes: widget.allowInternalModes,
        ),
      ),
    );
    await Future.wait([_loadSavedMatch(), _loadPlayerName()]);
  }

  Widget _modeTile(
    String title,
    IconData icon,
    Color accent, {
    MatchMode mode = MatchMode.compatibility,
    bool computer = false,
  }) {
    final available = ModeRegistry.canPlay(
      mode,
      allowInternal: widget.allowInternalModes,
    );
    final border = accent.withValues(alpha: available ? .85 : .4);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 92),
        foregroundColor: accent,
        disabledForegroundColor: accent.withValues(alpha: .65),
        backgroundColor: accent.withValues(alpha: .10),
        disabledBackgroundColor: accent.withValues(alpha: .06),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed:
          available ? () => _openSetup(mode: mode, computer: computer) : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [accent.withValues(alpha: .28), Colors.transparent],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(icon, size: computer ? 40 : 32),
            ),
          ),
          const SizedBox(height: 6),
          Text(title, textAlign: TextAlign.center),
          if (!available)
            mode == MatchMode.teamUp
                ? const Text(
                    '🔒 COMING SOON',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11),
                  )
                : const Icon(
                    Icons.lock_outline,
                    size: 15,
                    semanticLabel: 'Currently unavailable',
                  ),
        ],
      ),
    );
  }
}
