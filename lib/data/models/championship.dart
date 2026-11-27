import 'dart:convert';
import 'dart:typed_data';

import 'ids.dart';

class ChampionshipPlayer {
  const ChampionshipPlayer({
    required this.id,
    required this.name,
    this.number = '',
    this.position = '',
    this.userId = '',
    this.photoDataUrl = '',
  });

  factory ChampionshipPlayer.create({
    required String name,
    String number = '',
    String position = '',
    String userId = '',
    String photoDataUrl = '',
  }) {
    return ChampionshipPlayer(
      id: newId(),
      name: name.trim().isEmpty ? 'Jogador' : name.trim(),
      number: number.trim(),
      position: position.trim().toUpperCase(),
      userId: userId,
      photoDataUrl: photoDataUrl,
    );
  }

  factory ChampionshipPlayer.fromJson(Map<String, dynamic> json) {
    return ChampionshipPlayer(
      id: json['id'] as String? ?? newId(),
      name: json['name'] as String? ?? 'Jogador',
      number: json['number'] as String? ?? '',
      position: json['position'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      photoDataUrl: json['photoDataUrl'] as String? ?? '',
    );
  }

  final String id;
  final String name;
  final String number;
  final String position;
  final String userId;
  final String photoDataUrl;

  String get displayLabel {
    final parts = <String>[if (number.isNotEmpty) '#$number', name];
    return parts.join(' ');
  }

  bool get hasPhoto => photoDataUrl.isNotEmpty;

  Uint8List? get photoBytes {
    if (photoDataUrl.isEmpty) return null;
    try {
      final comma = photoDataUrl.indexOf(',');
      final b64 = comma >= 0 ? photoDataUrl.substring(comma + 1) : photoDataUrl;
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }

  ChampionshipPlayer copyWith({
    String? name,
    String? number,
    String? position,
    String? userId,
    String? photoDataUrl,
  }) {
    return ChampionshipPlayer(
      id: id,
      name: name ?? this.name,
      number: number ?? this.number,
      position: position ?? this.position,
      userId: userId ?? this.userId,
      photoDataUrl: photoDataUrl ?? this.photoDataUrl,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'number': number,
    'position': position,
    'userId': userId,
    'photoDataUrl': photoDataUrl,
  };
}

class ChampionshipRecord {
  ChampionshipRecord({
    required this.id,
    required this.teamId,
    required this.name,
    this.season = '',
    this.description = '',
    this.players = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  factory ChampionshipRecord.create({
    required String teamId,
    required String name,
    String season = '',
    String description = '',
    List<ChampionshipPlayer> players = const [],
  }) {
    return ChampionshipRecord(
      id: newId(),
      teamId: teamId,
      name: name.trim().isEmpty ? 'Novo campeonato' : name.trim(),
      season: season.trim(),
      description: description.trim(),
      players: players,
    );
  }

  factory ChampionshipRecord.fromJson(Map<String, dynamic> json) {
    final rawPlayers = json['players'] as List<dynamic>? ?? const [];
    return ChampionshipRecord(
      id: json['id'] as String,
      teamId: json['teamId'] as String? ?? '',
      name: json['name'] as String? ?? 'Campeonato',
      season: json['season'] as String? ?? '',
      description: json['description'] as String? ?? '',
      players: [
        for (final item in rawPlayers)
          if (item is Map<String, dynamic>) ChampionshipPlayer.fromJson(item),
      ],
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  final String id;
  final String teamId;
  final String name;
  final String season;
  final String description;
  final List<ChampionshipPlayer> players;
  final DateTime createdAt;
  final DateTime updatedAt;

  ChampionshipRecord copyWith({
    String? name,
    String? season,
    String? description,
    List<ChampionshipPlayer>? players,
    DateTime? updatedAt,
  }) {
    return ChampionshipRecord(
      id: id,
      teamId: teamId,
      name: name ?? this.name,
      season: season ?? this.season,
      description: description ?? this.description,
      players: players ?? this.players,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'teamId': teamId,
    'name': name,
    'season': season,
    'description': description,
    'players': [for (final p in players) p.toJson()],
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };
}

enum GameStatus {
  live('Ao vivo'),
  finished('Encerrado');

  const GameStatus(this.label);
  final String label;

  static GameStatus fromName(String? raw) {
    for (final status in GameStatus.values) {
      if (status.name == raw) return status;
    }
    return GameStatus.live;
  }
}

class GameRecord {
  GameRecord({
    required this.id,
    required this.championshipId,
    required this.teamId,
    required this.opponent,
    this.round = '',
    this.status = GameStatus.live,
    this.opponentScore = 0,
    DateTime? playedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : playedAt = playedAt ?? DateTime.now(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  factory GameRecord.create({
    required String championshipId,
    required String teamId,
    required String opponent,
    String round = '',
    DateTime? playedAt,
  }) {
    return GameRecord(
      id: newId(),
      championshipId: championshipId,
      teamId: teamId,
      opponent: opponent.trim().isEmpty ? 'Adversário' : opponent.trim(),
      round: round.trim(),
      playedAt: playedAt,
    );
  }

  factory GameRecord.fromJson(Map<String, dynamic> json) {
    return GameRecord(
      id: json['id'] as String,
      championshipId: json['championshipId'] as String? ?? '',
      teamId: json['teamId'] as String? ?? '',
      opponent: json['opponent'] as String? ?? 'Adversário',
      round: json['round'] as String? ?? '',
      status: GameStatus.fromName(json['status'] as String?),
      opponentScore: (json['opponentScore'] as num?)?.toInt() ?? 0,
      playedAt:
          DateTime.tryParse(json['playedAt'] as String? ?? '') ??
          DateTime.now(),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  final String id;
  final String championshipId;
  final String teamId;
  final String opponent;
  final String round;
  final GameStatus status;
  final int opponentScore;
  final DateTime playedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isLive => status == GameStatus.live;

  GameRecord copyWith({
    String? opponent,
    String? round,
    GameStatus? status,
    int? opponentScore,
    DateTime? playedAt,
    DateTime? updatedAt,
  }) {
    return GameRecord(
      id: id,
      championshipId: championshipId,
      teamId: teamId,
      opponent: opponent ?? this.opponent,
      round: round ?? this.round,
      status: status ?? this.status,
      opponentScore: opponentScore ?? this.opponentScore,
      playedAt: playedAt ?? this.playedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'championshipId': championshipId,
    'teamId': teamId,
    'opponent': opponent,
    'round': round,
    'status': status.name,
    'opponentScore': opponentScore,
    'playedAt': playedAt.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };
}

enum StatEventType {
  passComplete('Passe completo', isOffense: true),
  passIncomplete('Passe incompleto', isOffense: true),
  rush('Corrida', isOffense: true),
  interceptionThrown('INT sofrida', isOffense: true),
  flagPull('Flag retirada', isOffense: false),
  sack('Sack', isOffense: false),
  passDeflection('Passe desviado', isOffense: false),
  interception('Interceptação', isOffense: false),
  safety('Safety', isOffense: false);

  const StatEventType(this.label, {required this.isOffense});
  final String label;
  final bool isOffense;

  static StatEventType fromName(String? raw) {
    for (final type in StatEventType.values) {
      if (type.name == raw) return type;
    }
    return StatEventType.passComplete;
  }
}

class GameStatEvent {
  GameStatEvent({
    required this.id,
    required this.gameId,
    required this.type,
    required this.primaryPlayerId,
    this.secondaryPlayerId = '',
    this.yards = 0,
    this.touchdown = false,
    this.extraPoint = 0,
    this.note = '',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory GameStatEvent.create({
    required String gameId,
    required StatEventType type,
    required String primaryPlayerId,
    String secondaryPlayerId = '',
    int yards = 0,
    bool touchdown = false,
    int extraPoint = 0,
    String note = '',
  }) {
    return GameStatEvent(
      id: newId(),
      gameId: gameId,
      type: type,
      primaryPlayerId: primaryPlayerId,
      secondaryPlayerId: secondaryPlayerId,
      yards: yards,
      touchdown: touchdown,
      extraPoint: extraPoint,
      note: note.trim(),
    );
  }

  factory GameStatEvent.fromJson(Map<String, dynamic> json) {
    return GameStatEvent(
      id: json['id'] as String? ?? newId(),
      gameId: json['gameId'] as String? ?? '',
      type: StatEventType.fromName(json['type'] as String?),
      primaryPlayerId: json['primaryPlayerId'] as String? ?? '',
      secondaryPlayerId: json['secondaryPlayerId'] as String? ?? '',
      yards: (json['yards'] as num?)?.toInt() ?? 0,
      touchdown: json['touchdown'] as bool? ?? false,
      extraPoint: (json['extraPoint'] as num?)?.toInt() ?? 0,
      note: json['note'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  final String id;
  final String gameId;
  final StatEventType type;

  /// Ataque: QB (passe/INT) ou corredor. Defesa: defensor principal.
  final String primaryPlayerId;

  /// Ataque: recebedor/alvo do passe.
  final String secondaryPlayerId;
  final int yards;
  final bool touchdown;

  /// 0 = jogada normal, 1 = XP 1 pt, 2 = XP 2 pts (ou retorno de XP na defesa).
  final int extraPoint;
  final String note;
  final DateTime createdAt;

  int get pointsScored {
    if (type == StatEventType.safety) return 2;
    if (touchdown) return 6;
    if (extraPoint == 1 || extraPoint == 2) return extraPoint;
    return 0;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'gameId': gameId,
    'type': type.name,
    'primaryPlayerId': primaryPlayerId,
    'secondaryPlayerId': secondaryPlayerId,
    'yards': yards,
    'touchdown': touchdown,
    'extraPoint': extraPoint,
    'note': note,
    'createdAt': createdAt.toIso8601String(),
  };
}

class PlayerStatLine {
  PlayerStatLine({required this.player});

  final ChampionshipPlayer player;

  // Passe (QB)
  int passCompletions = 0;
  int passAttempts = 0;
  int passYards = 0;
  int passTds = 0;
  int interceptionsThrown = 0;
  int passXp = 0;

  // Recepção
  int receptions = 0;
  int targets = 0;
  int recYards = 0;
  int recTds = 0;
  int recXp = 0;

  // Corrida
  int rushes = 0;
  int rushYards = 0;
  int rushTds = 0;
  int rushXp = 0;

  // Defesa
  int flagPulls = 0;
  int sacks = 0;
  int passDeflections = 0;
  int interceptions = 0;
  int intReturnYards = 0;
  int pickSixes = 0;
  int safeties = 0;
  int defXpReturns = 0;

  int get totalOffenseYards => passYards + recYards + rushYards;
  int get totalOffenseTds => passTds + recTds + rushTds;
  int get totalXp => passXp + recXp + rushXp;
  int get totalPoints =>
      (recTds + rushTds + pickSixes) * 6 +
      safeties * 2 +
      recXp +
      rushXp +
      defXpReturns * 2;
  int get totalDefensePlays =>
      flagPulls + sacks + passDeflections + interceptions + safeties;

  bool get hasOffenseStats =>
      passAttempts > 0 ||
      receptions > 0 ||
      targets > 0 ||
      rushes > 0 ||
      totalOffenseYards != 0 ||
      totalOffenseTds > 0 ||
      totalXp > 0;

  bool get hasDefenseStats =>
      flagPulls > 0 ||
      sacks > 0 ||
      passDeflections > 0 ||
      interceptions > 0 ||
      pickSixes > 0 ||
      safeties > 0 ||
      defXpReturns > 0;
}

abstract final class StatsCalculator {
  static int teamScore(Iterable<GameStatEvent> events) {
    var total = 0;
    for (final event in events) {
      total += event.pointsScored;
    }
    return total;
  }

  static List<PlayerStatLine> aggregate(
    List<ChampionshipPlayer> players,
    Iterable<GameStatEvent> events,
  ) {
    final map = <String, PlayerStatLine>{
      for (final player in players) player.id: PlayerStatLine(player: player),
    };

    PlayerStatLine? lineFor(String id) {
      if (id.isEmpty) return null;
      return map[id];
    }

    for (final event in events) {
      final primary = lineFor(event.primaryPlayerId);
      final secondary = lineFor(event.secondaryPlayerId);

      switch (event.type) {
        case StatEventType.passComplete:
          if (primary != null) {
            primary.passAttempts += 1;
            primary.passCompletions += 1;
            primary.passYards += event.yards;
            if (event.touchdown) primary.passTds += 1;
            if (event.extraPoint > 0) primary.passXp += 1;
          }
          if (secondary != null) {
            secondary.targets += 1;
            secondary.receptions += 1;
            secondary.recYards += event.yards;
            if (event.touchdown) secondary.recTds += 1;
            if (event.extraPoint > 0) secondary.recXp += 1;
          }
        case StatEventType.passIncomplete:
          if (primary != null) {
            primary.passAttempts += 1;
          }
          if (secondary != null) {
            secondary.targets += 1;
          }
        case StatEventType.rush:
          if (primary != null) {
            primary.rushes += 1;
            primary.rushYards += event.yards;
            if (event.touchdown) primary.rushTds += 1;
            if (event.extraPoint > 0) primary.rushXp += 1;
          }
        case StatEventType.interceptionThrown:
          if (primary != null) {
            primary.passAttempts += 1;
            primary.interceptionsThrown += 1;
          }
        case StatEventType.flagPull:
          if (primary != null) {
            primary.flagPulls += 1;
          }
        case StatEventType.sack:
          if (primary != null) {
            primary.sacks += 1;
          }
        case StatEventType.passDeflection:
          if (primary != null) {
            primary.passDeflections += 1;
          }
        case StatEventType.interception:
          if (primary != null) {
            primary.interceptions += 1;
            primary.intReturnYards += event.yards;
            if (event.touchdown) primary.pickSixes += 1;
            if (event.extraPoint == 2) primary.defXpReturns += 1;
          }
        case StatEventType.safety:
          if (primary != null) {
            primary.safeties += 1;
          }
      }
    }

    return map.values.toList();
  }
}
