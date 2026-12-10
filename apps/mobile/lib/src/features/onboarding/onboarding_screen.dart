import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme/app_typography.dart';
import '../home/home_screen.dart';
import '../match/royal_backdrop.dart';

/// Optional, replayable guidance. Startup continues directly to the lobby.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.onComplete, this.saveCompletion});
  final VoidCallback? onComplete;
  final Future<bool> Function()? saveCompletion;
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pages = PageController();
  int _page = 0;
  bool _saving = false;
  bool _saveFailed = false;
  bool _completed = false;
  static const _content = <({IconData icon, String title, String body})>[
    (
      icon: Icons.casino_rounded,
      title: 'Play',
      body:
          'Play with friends on one phone, or against the computer. No account needed.'
    ),
    (
      icon: Icons.groups_rounded,
      title: 'Set up',
      body:
          'Pick 2–4 players and edit names in setup. Two players sit on opposite colours.'
    ),
    (
      icon: Icons.touch_app_rounded,
      title: 'Move',
      body: 'Roll, then tap a highlighted pawn. One legal move is automatic.'
    ),
  ];

  Future<bool> _saveCompletion() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.setBool('onboarding_completed_v1', true);
  }

  Future<void> _finish() async {
    if (_saving || _completed) return;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      final saved = await (widget.saveCompletion ?? _saveCompletion)()
          .timeout(const Duration(seconds: 8));
      if (!saved) throw StateError('Completion was not saved');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveFailed = true;
      });
      return;
    }
    if (mounted) _leave();
  }

  void _leave() {
    if (_completed) return;
    _completed = true;
    if (widget.onComplete case final onComplete?) {
      onComplete();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
      );
    }
  }

  void _goTo(int page) {
    if (_saving || page < 0 || page >= _content.length) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      unawaited(
        _pages.animateToPage(
          page,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTypography.background,
        body: RoyalBackdrop(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            key: const Key('onboarding_back'),
                            tooltip:
                                _page == 0 ? 'Back to lobby' : 'Previous step',
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            onPressed: _saving
                                ? null
                                : _page == 0
                                    ? _leave
                                    : () => _goTo(_page - 1),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          Expanded(
                            child: Semantics(
                              liveRegion: true,
                              label: 'Step ${_page + 1} of ${_content.length}',
                              excludeSemantics: true,
                              child: Text(
                                '${_page + 1} / ${_content.length}',
                                textAlign: TextAlign.center,
                                style: AppTypography.status,
                              ),
                            ),
                          ),
                          TextButton(
                            key: const Key('skip_onboarding'),
                            onPressed: _saving ? null : _finish,
                            child: const Text('SKIP'),
                          ),
                        ],
                      ),
                      Expanded(
                        child: PageView.builder(
                          key: const Key('onboarding_pages'),
                          controller: _pages,
                          itemCount: _content.length,
                          onPageChanged: (index) =>
                              setState(() => _page = index),
                          itemBuilder: (context, index) {
                            final item = _content[index];
                            return LayoutBuilder(
                              builder: (context, constraints) {
                                final compact = constraints.maxHeight < 480 ||
                                    MediaQuery.textScalerOf(context)
                                            .scale(15) >=
                                        22.5;
                                final emblemSize = compact ? 64.0 : 120.0;
                                return SingleChildScrollView(
                                  key: ValueKey('onboarding_step_$index'),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: constraints.maxHeight,
                                    ),
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: compact ? 8 : 16,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          ExcludeSemantics(
                                            child: index == 0
                                                ? ClipOval(
                                                    child: Image.asset(
                                                      'assets/images/branding/ludo_lovers_icon.webp',
                                                      width: emblemSize,
                                                      height: emblemSize,
                                                      fit: BoxFit.contain,
                                                    ),
                                                  )
                                                : Container(
                                                    width: emblemSize,
                                                    height: emblemSize,
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                        0xFF211A0D,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        28,
                                                      ),
                                                      border: Border.all(
                                                        color:
                                                            AppTypography.gold,
                                                      ),
                                                    ),
                                                    child: Icon(
                                                      item.icon,
                                                      size: emblemSize * .48,
                                                      color: AppTypography.gold,
                                                    ),
                                                  ),
                                          ),
                                          SizedBox(height: compact ? 16 : 32),
                                          Semantics(
                                            header: true,
                                            child: Text(
                                              item.title,
                                              textAlign: TextAlign.center,
                                              style: AppTypography.heading,
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            item.body,
                                            textAlign: TextAlign.center,
                                            style: AppTypography.body
                                                .copyWith(height: 1.6),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                      if (_saveFailed) ...[
                        Semantics(
                          liveRegion: true,
                          child: const Text(
                            'Could not confirm your progress was saved. Try again, or return to the lobby.',
                            textAlign: TextAlign.center,
                            style: AppTypography.body,
                          ),
                        ),
                        TextButton(
                          key: const Key('onboarding_return_to_lobby'),
                          onPressed: _leave,
                          child: const Text('Return to lobby'),
                        ),
                      ],
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          key: const Key('onboarding_next'),
                          onPressed: _saving
                              ? null
                              : _saveFailed || _page == _content.length - 1
                                  ? _finish
                                  : () => _goTo(_page + 1),
                          child: Text(
                            _saving
                                ? 'SAVING…'
                                : _saveFailed
                                    ? 'TRY AGAIN'
                                    : _page == _content.length - 1
                                        ? 'GET STARTED'
                                        : 'NEXT',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
