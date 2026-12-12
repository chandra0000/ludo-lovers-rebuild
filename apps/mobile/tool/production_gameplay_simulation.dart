import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:ludo_lovers/src/game/application/match_session.dart';
import 'package:ludo_lovers/src/game/domain/ai/seeded_ludo_ai.dart';
import 'package:ludo_lovers/src/game/domain/match_configuration.dart';
import 'package:ludo_lovers/src/game/domain/board_geometry.dart';
import 'package:ludo_lovers/src/game/domain/ludo_game.dart';
import 'package:ludo_lovers/src/game/domain/team_up_policy.dart';
import 'package:ludo_lovers/src/game/domain/mode_registry.dart';
import 'package:ludo_lovers/src/game/domain/persistence/saved_match.dart';

void require(bool condition, String message) {
  if (!condition) throw StateError(message);
}

({
  String snapshot,
  String eventTrace,
  int rolls,
  int restores,
  int probes,
  Map<String, int> eventCounts
}) simulate(
  MatchMode mode,
  int count,
  LudoAiDifficulty difficulty,
  int seed,
  int cap, {
  bool captureEvents = false,
}) {
  final matchId = '${mode.name}-$count-${difficulty.name}-$seed';
  var session = MatchSession.local(
    matchId: matchId,
    game: ModeRegistry.create(mode, playerCount: count),
  );
  final random = Random(seed);
  var rolls = 0;
  var restores = 0;
  var probes = 0;
  final initialProfile = session.game.ruleProfile;
  final initialRoster = session.game.players.map((p) => p.color).join(',');
  final eventTrace = StringBuffer();
  final eventCounts = <String, int>{};
  void reject(MatchCommand command, MatchCommandRejectionReason reason) {
    final result = session.execute(command);
    require(
      !result.accepted && result.rejectionReason == reason,
      'Expected rejection ${reason.name}, got ${result.rejectionReason}',
    );
    require(
      identical(result.session, session) && result.events.isEmpty,
      'Rejected command changed session or emitted events',
    );
    probes++;
  }

  while (session.game.winner == null &&
      (rolls < cap || session.game.diceValue != null)) {
    final before = session.game;
    final actor = session.actorFor(before.activePlayer);
    final id = 'command-${before.stateVersion}';
    final choice = before.diceValue == null
        ? null
        : const SeededLudoAi().choosePawn(
            before,
            seed: seed ^ before.stateVersion,
            difficulty: difficulty,
          );
    final MatchCommand command;
    if (before.diceValue == null) {
      rolls++;
      command = RollDiceCommand(
        matchId: matchId,
        actorId: actor,
        expectedStateVersion: before.stateVersion,
        commandId: id,
        value: random.nextInt(6) + 1,
      );
    } else if (choice == null) {
      require(before.legalPawnIndices().isEmpty, 'AI omitted a legal move');
      command = PassTurnCommand(
        matchId: matchId,
        actorId: actor,
        expectedStateVersion: before.stateVersion,
        commandId: id,
      );
    } else {
      require(
        before.legalPawnIndices().contains(choice),
        'AI chose illegal pawn',
      );
      command = MovePawnCommand(
        matchId: matchId,
        actorId: actor,
        expectedStateVersion: before.stateVersion,
        commandId: id,
        pawnIndex: choice,
      );
    }
    final result = session.execute(command);
    require(
        result.accepted,
        'Legal simulation command rejected: '
        '${result.rejectionReason}');
    session = result.session;
    final game = session.game;
    require(
      game.stateVersion == before.stateVersion + 1,
      'Version discontinuity',
    );
    require(
      game.appliedCommandIds.length == game.stateVersion,
      'Command receipt count mismatch',
    );
    require(
      game.configuration.activePlayers.contains(game.activePlayer),
      'Inactive turn recipient',
    );
    require(
      game.players.length == count &&
          game.players.map((p) => p.color).join(',') == initialRoster,
      'Roster changed',
    );
    require(game.ruleProfile == initialProfile, 'Rule profile changed');
    for (final player in game.players) {
      require(player.pawnProgress.length == 4, 'Pawn count changed');
      require(
        player.pawnProgress
            .every((p) => p >= -1 && p <= BoardGeometry.finishProgress),
        'Pawn outside authoritative progress range',
      );
    }
    var eventSequence = 0;
    for (final event in result.events) {
      final type = event.runtimeType.toString();
      eventCounts.update(type, (count) => count + 1, ifAbsent: () => 1);
      if (captureEvents) eventTrace.writeln(jsonEncode(eventReceipt(event)));
      require(
        event.stateVersion == game.stateVersion,
        'Event version mismatch',
      );
      require(event.sequence == eventSequence++, 'Event order discontinuity');
    }
    if (game.stateVersion % 100 == 0) {
      reject(command, MatchCommandRejectionReason.duplicateCommand);
      final currentActor = session.actorFor(game.activePlayer);
      RollDiceCommand probeRoll(
        String id, {
        int? version,
        String? actor,
        String? match,
        int value = 1,
      }) =>
          RollDiceCommand(
            matchId: match ?? matchId,
            actorId: actor ?? currentActor,
            expectedStateVersion: version ?? game.stateVersion,
            commandId: '$id-${game.stateVersion}',
            value: value,
          );
      reject(
        probeRoll('stale', version: game.stateVersion - 1),
        MatchCommandRejectionReason.staleState,
      );
      reject(
        probeRoll('future', version: game.stateVersion + 1),
        MatchCommandRejectionReason.staleState,
      );
      reject(
        probeRoll('wrong-match', match: 'other-$matchId'),
        MatchCommandRejectionReason.wrongMatch,
      );
      reject(
        probeRoll('wrong-actor', actor: 'unassigned-actor'),
        MatchCommandRejectionReason.wrongActor,
      );
      if (game.winner == null) {
        if (game.diceValue == null) {
          for (final invalid in [0, 7]) {
            reject(
              probeRoll('invalid-$invalid', value: invalid),
              MatchCommandRejectionReason.invalidDice,
            );
          }
          reject(
            MovePawnCommand(
              matchId: matchId,
              actorId: currentActor,
              expectedStateVersion: game.stateVersion,
              commandId: 'early-move-${game.stateVersion}',
              pawnIndex: 0,
            ),
            MatchCommandRejectionReason.noPendingRoll,
          );
        } else {
          reject(
            probeRoll('overlapping-roll'),
            MatchCommandRejectionReason.rollAlreadyPending,
          );
          reject(
            MovePawnCommand(
              matchId: matchId,
              actorId: currentActor,
              expectedStateVersion: game.stateVersion,
              commandId: 'invalid-pawn-${game.stateVersion}',
              pawnIndex: 4,
            ),
            MatchCommandRejectionReason.illegalMove,
          );
          if (!game.awaitingPass) {
            reject(
              PassTurnCommand(
                matchId: matchId,
                actorId: currentActor,
                expectedStateVersion: game.stateVersion,
                commandId: 'illegal-pass-${game.stateVersion}',
              ),
              MatchCommandRejectionReason.passNotAllowed,
            );
          }
        }
      }
      final restored = SavedMatch.decode(
        SavedMatch(
          game: game,
          aiPlayers: game.configuration.activePlayers.toSet(),
          aiSeed: seed,
          aiDifficulty: difficulty,
        ).encode(),
      );
      require(
        restored.game.encodeSnapshot() == game.encodeSnapshot(),
        'Saved snapshot changed during restoration',
      );
      session = MatchSession.local(matchId: matchId, game: restored.game);
      reject(command, MatchCommandRejectionReason.duplicateCommand);
      restores++;
    }
  }
  require(session.game.winner != null, 'Match reached cap without victory');
  final finalGame = session.game;
  if (finalGame.configuration.isTeamUp) {
    final winningTeam = finalGame.winningTeam;
    require(
      winningTeam != null &&
          TeamUpPolicy.teamFor(finalGame.winner!) == winningTeam,
      'Team victory identity mismatch',
    );
    require(
      finalGame.players
          .where((p) => TeamUpPolicy.teamFor(p.color) == winningTeam)
          .every((p) => p.hasWon),
      'Team won before all eight pawns finished',
    );
  } else {
    require(
      finalGame.players
              .singleWhere((p) => p.color == finalGame.winner)
              .pawnProgress
              .where((p) => p == BoardGeometry.finishProgress)
              .length >=
          finalGame.configuration.finishTarget,
      'Premature victory',
    );
  }
  final terminal = session.execute(
    RollDiceCommand(
      matchId: matchId,
      actorId: session.actorFor(finalGame.activePlayer),
      expectedStateVersion: finalGame.stateVersion,
      commandId: 'after-victory',
      value: 1,
    ),
  );
  require(
    !terminal.accepted &&
        identical(terminal.session, session) &&
        terminal.events.isEmpty &&
        terminal.rejectionReason == MatchCommandRejectionReason.gameFinished,
    'Finished match accepted input',
  );
  probes++;
  return (
    snapshot: session.game.encodeSnapshot(),
    eventTrace: eventTrace.toString(),
    eventCounts: eventCounts,
    rolls: rolls,
    restores: restores,
    probes: probes
  );
}

void main(List<String> args) {
  String option(String name, String fallback) => args
      .firstWhere(
        (a) => a.startsWith('--$name='),
        orElse: () => '--$name=$fallback',
      )
      .split('=')
      .skip(1)
      .join('=');
  final samples = int.parse(option('samples', '100'));
  final seedBase = int.parse(option('seed-base', '20261128'));
  final cap = int.parse(option('max-rolls', '10000'));
  final output =
      File(option('output', 'test-artifacts/production-simulation.json'));
  require(
    samples > 0 && samples <= 1000 && cap > 0,
    'Invalid simulation bounds',
  );
  final started = Stopwatch()..start();
  final results = <Map<String, Object>>[];
  var completed = 0;
  var replayed = 0;
  var attempted = 0;
  final report = <String, Object?>{
    'sourceCommit':
        Process.runSync('git', ['rev-parse', 'HEAD']).stdout.toString().trim(),
    'applicationLibTree':
        Process.runSync('git', ['rev-parse', 'HEAD:apps/mobile/lib'])
            .stdout
            .toString()
            .trim(),
    'runnerBlob': Process.runSync(
      'git',
      ['hash-object', 'tool/production_gameplay_simulation.dart'],
    ).stdout.toString().trim(),
    'hostOs': Platform.operatingSystem,
    'counterScope':
        'Restoration/rejection counts cover primary matches; replays are counted separately.',
    'schemaVersion': 2,
    'status': 'running',
    'runtime': Platform.version,
    'seedBase': seedBase,
    'samplesPerConfiguration': samples,
    'maxRollsPerMatch': cap,
    'physicalDevice': false,
    'method':
        'MatchSession seeded legal AI commands with snapshot recovery and rejection probes',
    'results': results,
  };
  try {
    for (final mode in MatchMode.values) {
      for (final count in ModeRegistry.definition(mode).playerCounts) {
        for (final difficulty in LudoAiDifficulty.values) {
          final lengths = <int>[];
          var restores = 0;
          var probes = 0;
          final eventCounts = <String, int>{};
          for (var sample = 0; sample < samples; sample++) {
            final seed = seedBase + sample;
            report['currentCase'] =
                '${mode.name}/$count/${difficulty.name}/$seed';
            attempted++;
            final result = simulate(
              mode,
              count,
              difficulty,
              seed,
              cap,
              captureEvents: sample == 0,
            );
            lengths.add(result.rolls);
            restores += result.restores;
            probes += result.probes;
            for (final entry in result.eventCounts.entries) {
              eventCounts.update(
                entry.key,
                (count) => count + entry.value,
                ifAbsent: () => entry.value,
              );
            }
            completed++;
            if (sample == 0) {
              attempted++;
              final replay = simulate(
                mode,
                count,
                difficulty,
                seed,
                cap,
                captureEvents: true,
              );
              require(
                replay.snapshot == result.snapshot &&
                    replay.rolls == result.rolls &&
                    replay.eventTrace == result.eventTrace,
                'Seed replay differs',
              );
              replayed++;
            }
          }
          lengths.sort();
          results.add({
            'mode': mode.name,
            'players': count,
            'difficulty': difficulty.name,
            'seedFirst': seedBase,
            'seedLast': seedBase + samples - 1,
            'completed': lengths.length,
            'medianRolls': lengths[lengths.length ~/ 2],
            'p95Rolls': lengths[((lengths.length - 1) * .95).round()],
            'snapshotRestorations': restores,
            'rejectedCommandProbes': probes,
            'eventCounts': eventCounts,
          });
          stdout.writeln('Completed ${report['currentCase']}');
        }
      }
    }
    report['status'] = 'passed';
  } catch (error, stack) {
    report['status'] = 'failed';
    report['failure'] = error.toString();
    stderr.writeln('$error\n$stack');
    exitCode = 1;
  } finally {
    report['elapsedSeconds'] = started.elapsedMilliseconds / 1000;
    report['completedMatches'] = completed;
    report['replayedMatches'] = replayed;
    report['totalExecutedMatches'] = attempted;
    output.parent.createSync(recursive: true);
    output.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(report)}\n',
    );
    stdout.writeln(
      '${report['status']}: $completed matches, $replayed replays; ${output.path}',
    );
  }
}

/// Full event payloads, not just final positions, must match seeded replays.
List<Object?> eventReceipt(LudoGameEvent event) => [
      event.runtimeType.toString(),
      event.sequence,
      event.stateVersion,
      ...switch (event) {
        DiceRolled e => [e.player.name, e.value],
        PawnMoved e => [e.player.name, e.pawnIndex, e.from, e.to],
        PawnCaptured e => [e.by.name, e.victim.name, e.pawnIndex],
        TeamPawnCaptured e => [
            e.byTeam.name,
            e.victim.name,
            e.pawnIndex,
            e.cause.name,
          ],
        TeamStackPriorityChanged e => [e.cell, e.priority?.name],
        TeamTurnTransferred e => [e.scheduled.name, e.recipient.name, e.bonus],
        TeamWon e => [e.team.name, e.finalPlayer.name],
        TurnChanged e => [e.from.name, e.to.name],
        ConsecutiveSixPenalty e => [e.player.name],
        PlayerWon e => [e.player.name],
        NoLegalMoveEvent e => [e.player.name, e.diceValue],
        ExtraTurnGranted e => [e.player.name],
        PawnFinished e => [e.player.name, e.pawnIndex],
        GameCompleted e => [e.winner.name],
      },
    ];
