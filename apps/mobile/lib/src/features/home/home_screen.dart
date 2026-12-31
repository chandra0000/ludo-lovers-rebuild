import '../../theme/app_typography.dart';
import 'package:flutter/material.dart';

import '../../game/domain/persistence/saved_match.dart';
import '../../game/domain/mode_registry.dart';
import '../../game/domain/match_configuration.dart';
import '../../game/domain/player_color.dart';
import '../match/match_screen.dart';
import '../help/local_play_guide_screen.dart';
import '../match/royal_backdrop.dart';
import '../onboarding/onboarding_screen.dart';
import '../setup/game_setup_screen.dart';
import '../setup/mode_selection_screen.dart';
import '../settings/settings_screen.dart';
import 'home_storage_controller.dart';
import 'home_storage_status.dart';
import '../../navigation/app_route_coordinator.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.storage = const LocalHomeStorage(),
    this.allowInternalModes = ModeRegistry.internalBuild,
  });
  final bool allowInternalModes;
  final HomeStorage storage;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _avatar = 'assets/images/board/extracted/avatar_aldo.webp';
  static const _gold = Color(0xFFFFC857);
  late final HomeStorageController _storage;
  SavedMatch? get _savedMatch => _storage.savedMatch;
  String? get _playerName => _storage.names[PlayerColor.orange];
  final _routes = AppRouteCoordinator();
  bool get _canResumeSaved =>
      _storage.ready &&
      _savedMatch != null &&
      ModeRegistry.canPlay(
        _savedMatch!.game.configuration.mode,
        allowInternal: widget.allowInternalModes,
      );

  @override
  void initState() {
    super.initState();
    _storage = HomeStorageController(storage: widget.storage);
    _storage.addListener(_storageChanged);
    _storage.reload();
  }

  void _storageChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadSavedMatch() => _storage.refreshMatch();
  Future<void> _loadPlayerName() => _storage.refreshNames();

  Future<void> _discardSavedMatch() async {
    if (!_storage.ready) return;
    await _routes.open(() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          title: Text(
            'Remove save?',
            style: AppTypography.heading.copyWith(fontSize: 26),
          ),
          content: const Text(
            'Only this saved match will be removed. Names and settings stay.',
          ),
          actions: [
            TextButton(
              key: const Key('cancel_discard_saved_match'),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep match'),
            ),
            FilledButton(
              key: const Key('confirm_discard_saved_match'),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Discard match'),
            ),
          ],
        ),
      );
      if (mounted && confirmed == true) await _storage.discard();
    });
  }

  Future<void> _resumeSavedMatch() async {
    if (!_canResumeSaved) return;
    final saved = _savedMatch!;
    await _openRoute(
      (_) => MatchScreen(
        initialGame: saved.game,
        aiPlayers: saved.aiPlayers,
        aiSeed: saved.aiSeed,
        profiles: saved.profiles,
        aiDifficulty: saved.aiDifficulty,
        initialDiceState: saved.humanDiceState,
      ),
      onReturn: _loadSavedMatch,
    );
  }

  @override
  void dispose() {
    _routes.dispose();
    _storage.removeListener(_storageChanged);
    _storage.dispose();
    super.dispose();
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
                            onPressed:
                                _storage.ready ? () => _openSetup() : null,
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
                          IconButton(
                            key: const Key('open_app_settings'),
                            tooltip: 'Settings',
                            onPressed: () => _openRoute(
                              (_) => SettingsScreen(
                                setupAvailable: _storage.ready,
                                allowInternalModes: widget.allowInternalModes,
                              ),
                              onReturn: _reloadLobby,
                            ),
                            icon: const Icon(
                              Icons.settings_outlined,
                              color: _gold,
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
                      HomeStorageStatus(storage: _storage),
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
                            onPressed:
                                _canResumeSaved ? _resumeSavedMatch : null,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('RESUME SAVED MATCH'),
                          ),
                        ),
                        if (_storage.ready && !_canResumeSaved)
                          const Text(
                            'This saved mode is not enabled in this build.',
                            style: TextStyle(color: Colors.white70),
                          ),
                        TextButton(
                          key: const Key('discard_saved_match'),
                          onPressed: _storage.ready ? _discardSavedMatch : null,
                          child: const Text(
                            'DISCARD SAVED MATCH',
                            style: TextStyle(color: Colors.white54),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      DecoratedBox(
                        decoration: ShapeDecoration(
                          shape: const StadiumBorder(),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: _storage.ready
                                ? const [Color(0xFFFFE48A), Color(0xFFF7A218)]
                                : const [Color(0xFF514936), Color(0xFF332D24)],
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
                          onPressed: _storage.ready ? () => _openSetup() : null,
                          child: Text(
                            'PLAY NOW',
                            style: AppTypography.button.copyWith(
                              fontSize: 18,
                              letterSpacing: 1.1,
                              color: _storage.ready
                                  ? const Color(0xFF17110A)
                                  : AppTypography.ivory,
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
                        onPressed: _storage.ready ? _openModeSelection : null,
                        icon: const Icon(Icons.dashboard_customize_outlined),
                        label: const Text('EXPLORE GAME MODES'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: const Key('open_play_guide'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: () => _openRoute(
                          (_) => LocalPlayGuideScreen(
                            allowInternalModes: widget.allowInternalModes,
                          ),
                        ),
                        icon: const Icon(Icons.help_outline),
                        label: const Text('RULES & HELP'),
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
    await _openRoute(
      (routeContext) => OnboardingScreen(
        onComplete: () => Navigator.of(routeContext).pop(),
      ),
    );
  }

  Future<void> _openRoute(
    WidgetBuilder builder, {
    Future<void> Function()? onReturn,
  }) =>
      _routes.open(() async {
        if (!mounted) return;
        await Navigator.of(context)
            .push<void>(MaterialPageRoute<void>(builder: builder));
        if (mounted) await onReturn?.call();
      });

  Future<void> _reloadLobby() async {
    await Future.wait([_loadSavedMatch(), _loadPlayerName()]);
  }

  Future<void> _openModeSelection() async {
    if (!_storage.ready) return;
    await _openRoute(
      (_) => ModeSelectionScreen(
        allowInternalModes: widget.allowInternalModes,
      ),
      onReturn: _reloadLobby,
    );
  }

  Future<void> _openSetup({
    MatchMode mode = MatchMode.compatibility,
    bool computer = false,
  }) async {
    if (!_storage.ready) return;
    await _openRoute(
      (_) => GameSetupScreen(
        mode: mode,
        preferComputer: computer,
        allowInternalModes: widget.allowInternalModes,
      ),
      onReturn: _reloadLobby,
    );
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
      onPressed: available && _storage.ready
          ? () => _openSetup(mode: mode, computer: computer)
          : null,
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
