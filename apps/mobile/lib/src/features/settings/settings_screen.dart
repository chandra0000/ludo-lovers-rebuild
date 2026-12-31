import 'dart:async';
import 'package:flutter/material.dart';
import '../../game/domain/mode_registry.dart';
import '../../navigation/app_route_coordinator.dart';
import '../../theme/app_typography.dart';
import '../help/local_play_guide_screen.dart';
import '../match/royal_backdrop.dart';
import '../onboarding/onboarding_screen.dart';
import '../setup/game_setup_screen.dart';
import 'feedback_settings_controller.dart';
import 'feedback_settings_controls.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    this.allowInternalModes = ModeRegistry.internalBuild,
    this.controller,
    this.setupAvailable = true,
  });
  final bool allowInternalModes;
  final bool setupAvailable;

  /// Ownership transfers to this screen, including disposal.
  final FeedbackSettingsController? controller;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final FeedbackSettingsController _controller =
      widget.controller ?? FeedbackSettingsController();
  final _routes = AppRouteCoordinator();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    unawaited(_controller.load());
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _open(WidgetBuilder builder) => _routes.open(() async {
        if (!mounted) return;
        await Navigator.of(context)
            .push<void>(MaterialPageRoute<void>(builder: builder));
      });

  @override
  void dispose() {
    _routes.dispose();
    _controller.removeListener(_changed);
    _controller.dispose();
    super.dispose();
  }

  Widget _destination(
    String id,
    IconData icon,
    String title,
    String subtitle,
    WidgetBuilder builder, {
    bool enabled = true,
  }) =>
      ListTile(
        key: Key(id),
        enabled: enabled,
        minVerticalPadding: 16,
        leading: _largeText ? null : Icon(icon, color: AppTypography.gold),
        title: Text(title, style: AppTypography.playerName),
        subtitle: Text(subtitle, style: AppTypography.body),
        trailing: _largeText
            ? null
            : const Icon(Icons.chevron_right, color: AppTypography.gold),
        onTap: enabled ? () => unawaited(_open(builder)) : null,
      );

  bool get _largeText => MediaQuery.textScalerOf(context).scale(15) > 20;

  Widget _back() => IconButton(
        key: const Key('settings_back'),
        tooltip: 'Back',
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.arrow_back, color: AppTypography.gold),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF0A0D1C),
        body: RoyalBackdrop(
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: _largeText
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _back(),
                            const Text(
                              'Settings',
                              style: AppTypography.heading,
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            _back(),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Settings',
                                style: AppTypography.heading,
                              ),
                            ),
                          ],
                        ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    key: const Key('settings_scroll'),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (!_largeText)
                                const Text(
                                  'Make the game yours',
                                  style: AppTypography.playerName,
                                ),
                              const SizedBox(height: 8),
                              const Text(
                                'Your saved match stays intact.',
                                style: AppTypography.body,
                              ),
                              if (_controller.loading)
                                const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: LinearProgressIndicator(
                                    semanticsLabel: 'Loading settings',
                                  ),
                                ),
                              if (_controller.loadFailed ||
                                  _controller.saveFailed)
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          _controller.loadFailed
                                              ? 'Settings could not be loaded. Retry before changing them.'
                                              : 'Changes could not be saved. Retry to keep them for your next match.',
                                          key: const Key(
                                            'settings_storage_error',
                                          ),
                                          style: AppTypography.body,
                                          semanticsLabel: _controller.loadFailed
                                              ? 'Settings load failed'
                                              : 'Settings save failed',
                                        ),
                                        TextButton(
                                          key: const Key('settings_retry'),
                                          onPressed: () => unawaited(
                                            _controller.loadFailed
                                                ? _controller.load()
                                                : _controller.retrySave(),
                                          ),
                                          child: const Text('Retry'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              Card(
                                color: const Color(0xFF12121A),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  side: const BorderSide(
                                    color: Color(0x665F4A27),
                                  ),
                                ),
                                child: FeedbackSettingsControls(
                                  value: _controller.value,
                                  enabled: _controller.ready,
                                  onChanged: (value) =>
                                      unawaited(_controller.change(value)),
                                ),
                              ),
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  _controller.saving
                                      ? 'Saving preferences…'
                                      : _controller.saveFailed
                                          ? 'Not saved'
                                          : _controller.ready
                                              ? (_controller.hasSaved
                                                  ? 'Changes saved on this device'
                                                  : 'Preferences ready')
                                              : '',
                                  key: const Key('settings_save_status'),
                                  style: AppTypography.status,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Card(
                                color: const Color(0xFF12121A),
                                child: Column(
                                  children: [
                                    _destination(
                                      'settings_player_setup',
                                      Icons.manage_accounts_outlined,
                                      'Players & computer',
                                      widget.setupAvailable
                                          ? 'Names and AI difficulty for your next match'
                                          : 'Return to the lobby to retry local storage first.',
                                      (_) => GameSetupScreen(
                                        allowInternalModes:
                                            widget.allowInternalModes,
                                      ),
                                      enabled: widget.setupAvailable,
                                    ),
                                    _destination(
                                      'settings_rules',
                                      Icons.menu_book_outlined,
                                      'Rules & help',
                                      'Local modes, turns and saved matches',
                                      (_) => LocalPlayGuideScreen(
                                        allowInternalModes:
                                            widget.allowInternalModes,
                                      ),
                                    ),
                                    _destination(
                                      'settings_guide',
                                      Icons.explore_outlined,
                                      'Quick start guide',
                                      'Replay the optional introduction',
                                      (routeContext) => OnboardingScreen(
                                        onComplete: () =>
                                            Navigator.of(routeContext).pop(),
                                      ),
                                    ),
                                    _destination(
                                      'settings_licenses',
                                      Icons.info_outline,
                                      'Open-source licenses',
                                      'Bundled software and font notices',
                                      (_) => const LicensePage(
                                        applicationName: 'Ludo Lovers',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'On-device data',
                                style: AppTypography.playerName,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Local match progress, player names, AI difficulty and feedback preferences are stored on this device. Local chat and reactions are not an online messaging service.',
                                style: AppTypography.body,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
