import 'dart:convert';

import '../ai/seeded_ludo_ai.dart';
import '../ludo_game.dart';
import '../player_color.dart';
import '../match_player_profile.dart';
import '../match_configuration.dart';
import 'local_dice_state.dart';

/// Stores one local match so the app can recover after backgrounding or
/// process recreation. This is local-device persistence, not cloud sync.
class SavedMatch {
  SavedMatch({
    required this.game,
    required Set<PlayerColor> aiPlayers,
    required this.aiSeed,
    this.aiDifficulty = LudoAiDifficulty.medium,
    List<MatchPlayerProfile>? profiles,
    LocalDiceState? humanDiceState,
  })  : aiPlayers = Set<PlayerColor>.unmodifiable(aiPlayers),
        humanDiceState = humanDiceState ?? LocalDiceState.seeded(aiSeed),
        profiles = MatchPlayerProfile.roster(
          profiles ?? MatchPlayerProfile.local(aiPlayers: aiPlayers),
          aiPlayers: aiPlayers,
        );

  final LudoGame game;
  final Set<PlayerColor> aiPlayers;
  final int aiSeed;
  final LudoAiDifficulty aiDifficulty;
  final List<MatchPlayerProfile> profiles;
  final LocalDiceState humanDiceState;

  Map<String, Object?> toJson() => {
        'schemaVersion': 5,
        'humanDiceState': humanDiceState.toJson(),
        'configuration': game.configuration.toJson(),
        'profiles': profiles.map((profile) => profile.toJson()).toList(),
        'game': game.toSnapshot(),
        'aiPlayers': aiPlayers.map((player) => player.name).toList()..sort(),
        'aiSeed': aiSeed,
        'aiDifficulty': aiDifficulty.name,
      };

  factory SavedMatch.fromJson(Map<String, dynamic> json) {
    final schemaVersion = json['schemaVersion'];
    if ((schemaVersion != 1 &&
            schemaVersion != 2 &&
            schemaVersion != 3 &&
            schemaVersion != 4 &&
            schemaVersion != 5) ||
        json['game'] is! Map<String, dynamic> ||
        json['aiPlayers'] is! List ||
        json['aiSeed'] is! int ||
        (schemaVersion != 1 && json['aiDifficulty'] is! String) ||
        (schemaVersion >= 3 && json['profiles'] is! List)) {
      throw const FormatException('Malformed saved match.');
    }
    final rawAiPlayers = json['aiPlayers'] as List;
    if (rawAiPlayers.any((value) => value is! String)) {
      throw const FormatException('Malformed saved AI seats.');
    }
    final aiPlayers = rawAiPlayers
        .cast<String>()
        .map((name) => PlayerColor.values.byName(name))
        .toSet();
    if (aiPlayers.length != rawAiPlayers.length) {
      throw const FormatException('Duplicate saved AI seats.');
    }
    final difficultyName = schemaVersion != 1
        ? json['aiDifficulty'] as String
        : LudoAiDifficulty.medium.name;
    final difficulty = LudoAiDifficulty.values.firstWhere(
      (value) => value.name == difficultyName,
      orElse: () => throw const FormatException('Unknown saved AI difficulty.'),
    );
    final game = LudoGame.fromSnapshot(json['game'] as Map<String, dynamic>);
    if (aiPlayers.any((c) => !game.configuration.activePlayers.contains(c)) ||
        (schemaVersion >= 4 &&
            jsonEncode(
                  MatchConfiguration.fromJson(json['configuration']).toJson(),
                ) !=
                jsonEncode(game.configuration.toJson()))) {
      throw const FormatException(
        'Saved mode/AI seats disagree with engine state',
      );
    }
    return SavedMatch(
      game: game,
      aiPlayers: Set<PlayerColor>.unmodifiable(aiPlayers),
      aiSeed: json['aiSeed'] as int,
      aiDifficulty: difficulty,
      // Legacy envelopes never recorded RNG position. Retain their previous
      // first-restore seed behavior; subsequent v5 saves continue exactly.
      humanDiceState: schemaVersion == 5
          ? LocalDiceState.fromJson(json['humanDiceState'])
          : LocalDiceState.seeded(json['aiSeed'] as int),
      profiles: schemaVersion >= 3
          ? (json['profiles'] as List).map((value) {
              if (value is! Map<String, dynamic>) {
                throw const FormatException('Malformed player profile.');
              }
              return MatchPlayerProfile.fromJson(value);
            }).toList()
          : null,
    );
  }

  String encode() => jsonEncode(toJson());

  factory SavedMatch.decode(String value) {
    final decoded = jsonDecode(value);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Saved match must be a JSON object.');
    }
    return SavedMatch.fromJson(decoded);
  }
}
