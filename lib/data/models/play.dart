import 'package:flutter/material.dart';

import 'ids.dart';

enum TeamSide { offense, defense }

enum RouteKind { route, pass, man }

enum EditorTool {
  pan,
  move,
  addOffense,
  addDefense,
  route,
  pass,
  zone,
  man,
  erase,
}

class PositionTemplate {
  const PositionTemplate({
    required this.label,
    required this.color,
    required this.side,
  });

  final String label;
  final Color color;
  final TeamSide side;

  static const offense = <PositionTemplate>[
    PositionTemplate(
      label: 'QB',
      color: Color(0xFFE7C15A),
      side: TeamSide.offense,
    ),
    PositionTemplate(
      label: 'C',
      color: Color(0xFF2B6CB0),
      side: TeamSide.offense,
    ),
    PositionTemplate(
      label: 'X',
      color: Color(0xFFC53030),
      side: TeamSide.offense,
    ),
    PositionTemplate(
      label: 'Z',
      color: Color(0xFF2F9E44),
      side: TeamSide.offense,
    ),
    PositionTemplate(
      label: 'S',
      color: Color(0xFFDD6B20),
      side: TeamSide.offense,
    ),
    PositionTemplate(
      label: 'RB',
      color: Color(0xFF7C3AED),
      side: TeamSide.offense,
    ),
  ];

  static const defense = <PositionTemplate>[
    PositionTemplate(
      label: 'R',
      color: Color(0xFF334155),
      side: TeamSide.defense,
    ),
    PositionTemplate(
      label: 'CB',
      color: Color(0xFF3F4B63),
      side: TeamSide.defense,
    ),
    PositionTemplate(
      label: 'LB',
      color: Color(0xFF475569),
      side: TeamSide.defense,
    ),
    PositionTemplate(
      label: 'S',
      color: Color(0xFF1E293B),
      side: TeamSide.defense,
    ),
    PositionTemplate(
      label: 'NB',
      color: Color(0xFF64748B),
      side: TeamSide.defense,
    ),
  ];

  static const zoneLabels = <String>[
    'Flat',
    'Hook',
    'Curl',
    'Hole',
    'Deep 1/3',
    'Deep 1/2',
    'Spy',
    'Cloud',
  ];
}

class FieldPlayer {
  FieldPlayer({
    required this.id,
    required this.side,
    required this.label,
    required this.color,
    required this.x,
    required this.y,
    this.isPrimary = false,
    this.coverage = '',
  });

  factory FieldPlayer.fromJson(Map<String, dynamic> json) {
    return FieldPlayer(
      id: json['id'] as String,
      side: TeamSide.values.byName(json['side'] as String),
      label: json['label'] as String,
      color: Color(json['color'] as int),
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      isPrimary: json['isPrimary'] as bool? ?? false,
      coverage: json['coverage'] as String? ?? '',
    );
  }

  final String id;
  final TeamSide side;
  final String label;
  final Color color;
  final double x;
  final double y;
  final bool isPrimary;
  final String coverage;

  Offset get yards => Offset(x, y);

  FieldPlayer copyWith({
    String? label,
    Color? color,
    double? x,
    double? y,
    bool? isPrimary,
    String? coverage,
    TeamSide? side,
  }) {
    return FieldPlayer(
      id: id,
      side: side ?? this.side,
      label: label ?? this.label,
      color: color ?? this.color,
      x: x ?? this.x,
      y: y ?? this.y,
      isPrimary: isPrimary ?? this.isPrimary,
      coverage: coverage ?? this.coverage,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'side': side.name,
    'label': label,
    'color': color.toARGB32(),
    'x': x,
    'y': y,
    'isPrimary': isPrimary,
    'coverage': coverage,
  };
}

class RouteStroke {
  RouteStroke({
    required this.id,
    required this.kind,
    required this.color,
    required this.points,
    this.playerId,
  });

  factory RouteStroke.fromJson(Map<String, dynamic> json) {
    return RouteStroke(
      id: json['id'] as String,
      kind: RouteKind.values.byName(json['kind'] as String),
      color: Color(json['color'] as int),
      playerId: json['playerId'] as String?,
      points: [
        for (final point in json['points'] as List)
          Offset(
            (point['x'] as num).toDouble(),
            (point['y'] as num).toDouble(),
          ),
      ],
    );
  }

  final String id;
  final RouteKind kind;
  final Color color;
  final List<Offset> points;
  final String? playerId;

  RouteStroke copyWith({List<Offset>? points, Color? color}) {
    return RouteStroke(
      id: id,
      kind: kind,
      color: color ?? this.color,
      points: points ?? List<Offset>.from(this.points),
      playerId: playerId,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'color': color.toARGB32(),
    'playerId': playerId,
    'points': [
      for (final point in points) {'x': point.dx, 'y': point.dy},
    ],
  };
}

class CoverageZone {
  CoverageZone({
    required this.id,
    required this.label,
    required this.x,
    required this.y,
    required this.rx,
    required this.ry,
  });

  factory CoverageZone.fromJson(Map<String, dynamic> json) {
    return CoverageZone(
      id: json['id'] as String,
      label: json['label'] as String,
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      rx: (json['rx'] as num).toDouble(),
      ry: (json['ry'] as num).toDouble(),
    );
  }

  factory CoverageZone.fromCorners(
    Offset a,
    Offset b, {
    String label = 'Zona',
  }) {
    return CoverageZone(
      id: newId(),
      label: label,
      x: (a.dx + b.dx) / 2,
      y: (a.dy + b.dy) / 2,
      rx: (a.dx - b.dx).abs() / 2,
      ry: (a.dy - b.dy).abs() / 2,
    );
  }

  final String id;
  final String label;
  final double x;
  final double y;
  final double rx;
  final double ry;

  bool contains(Offset yards) {
    if (rx < 0.2 || ry < 0.2) return false;
    final dx = (yards.dx - x) / rx;
    final dy = (yards.dy - y) / ry;
    return dx * dx + dy * dy <= 1;
  }

  CoverageZone copyWith({
    String? label,
    double? x,
    double? y,
    double? rx,
    double? ry,
  }) {
    return CoverageZone(
      id: id,
      label: label ?? this.label,
      x: x ?? this.x,
      y: y ?? this.y,
      rx: rx ?? this.rx,
      ry: ry ?? this.ry,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'x': x,
    'y': y,
    'rx': rx,
    'ry': ry,
  };
}

class Play {
  Play({
    required this.id,
    required this.playbookId,
    required this.name,
    this.description = '',
    List<FieldPlayer>? players,
    List<RouteStroke>? routes,
    List<CoverageZone>? zones,
    this.losYards = 55,
    this.sortOrder = 0,
    this.script = '',
    this.formation = '',
    DateTime? updatedAt,
  }) : players = players ?? <FieldPlayer>[],
       routes = routes ?? <RouteStroke>[],
       zones = zones ?? <CoverageZone>[],
       updatedAt = updatedAt ?? DateTime.now();

  factory Play.blank({
    required String playbookId,
    String name = 'Nova jogada',
  }) {
    return Play(id: newId(), playbookId: playbookId, name: name);
  }

  factory Play.shotgun5v5({required String playbookId}) {
    const los = 55.0;
    const cx = 15.0;
    return Play(
      id: newId(),
      playbookId: playbookId,
      name: 'Shotgun 5v5',
      players: [
        FieldPlayer(
          id: newId(),
          side: TeamSide.offense,
          label: 'C',
          color: const Color(0xFF2B6CB0),
          x: cx,
          y: los,
        ),
        FieldPlayer(
          id: newId(),
          side: TeamSide.offense,
          label: 'QB',
          color: const Color(0xFFE7C15A),
          x: cx,
          y: los + 3,
        ),
        FieldPlayer(
          id: newId(),
          side: TeamSide.offense,
          label: 'X',
          color: const Color(0xFFC53030),
          x: 3.8,
          y: los,
        ),
        FieldPlayer(
          id: newId(),
          side: TeamSide.offense,
          label: 'Z',
          color: const Color(0xFF2F9E44),
          x: 26.2,
          y: los,
        ),
        FieldPlayer(
          id: newId(),
          side: TeamSide.offense,
          label: 'S',
          color: const Color(0xFFDD6B20),
          x: 9.6,
          y: los + 0.8,
        ),
        FieldPlayer(
          id: newId(),
          side: TeamSide.defense,
          label: 'R',
          color: const Color(0xFF334155),
          x: cx,
          y: los - 7,
          coverage: 'RUSH',
        ),
        FieldPlayer(
          id: newId(),
          side: TeamSide.defense,
          label: 'CB',
          color: const Color(0xFF3F4B63),
          x: 4.2,
          y: los - 8,
          coverage: 'MAN',
        ),
        FieldPlayer(
          id: newId(),
          side: TeamSide.defense,
          label: 'CB',
          color: const Color(0xFF3F4B63),
          x: 25.8,
          y: los - 8,
          coverage: 'MAN',
        ),
        FieldPlayer(
          id: newId(),
          side: TeamSide.defense,
          label: 'LB',
          color: const Color(0xFF475569),
          x: 10.2,
          y: los - 5,
          coverage: 'HOOK',
        ),
        FieldPlayer(
          id: newId(),
          side: TeamSide.defense,
          label: 'S',
          color: const Color(0xFF1E293B),
          x: 19.8,
          y: los - 11,
          coverage: 'DEEP',
        ),
      ],
    );
  }

  factory Play.fromJson(Map<String, dynamic> json) {
    return Play(
      id: json['id'] as String,
      playbookId: json['playbookId'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      losYards: (json['losYards'] as num?)?.toDouble() ?? 55,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      script: json['script'] as String? ?? '',
      formation: json['formation'] as String? ?? '',
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      players: [
        for (final item in json['players'] as List? ?? const [])
          FieldPlayer.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
      routes: [
        for (final item in json['routes'] as List? ?? const [])
          RouteStroke.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
      zones: [
        for (final item in json['zones'] as List? ?? const [])
          CoverageZone.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
    );
  }

  final String id;
  final String playbookId;
  final String name;
  final String description;
  final List<FieldPlayer> players;
  final List<RouteStroke> routes;
  final List<CoverageZone> zones;
  final double losYards;
  final int sortOrder;
  final String script;
  final String formation;
  final DateTime updatedAt;

  int get offenseCount =>
      players.where((p) => p.side == TeamSide.offense).length;
  int get defenseCount =>
      players.where((p) => p.side == TeamSide.defense).length;

  Play copyWith({
    String? name,
    String? description,
    List<FieldPlayer>? players,
    List<RouteStroke>? routes,
    List<CoverageZone>? zones,
    double? losYards,
    int? sortOrder,
    String? script,
    String? formation,
    DateTime? updatedAt,
    String? playbookId,
  }) {
    return Play(
      id: id,
      playbookId: playbookId ?? this.playbookId,
      name: name ?? this.name,
      description: description ?? this.description,
      players: players ?? this.players.map((p) => p.copyWith()).toList(),
      routes: routes ?? this.routes.map((r) => r.copyWith()).toList(),
      zones: zones ?? this.zones.map((z) => z.copyWith()).toList(),
      losYards: losYards ?? this.losYards,
      sortOrder: sortOrder ?? this.sortOrder,
      script: script ?? this.script,
      formation: formation ?? this.formation,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Play snapshot() => copyWith(updatedAt: updatedAt);

  Play duplicate() {
    final ids = <String, String>{
      for (final player in players) player.id: newId(),
    };
    return Play(
      id: newId(),
      playbookId: playbookId,
      name: '$name (cópia)',
      description: description,
      losYards: losYards,
      sortOrder: sortOrder,
      script: script,
      formation: formation,
      players: [
        for (final player in players)
          FieldPlayer(
            id: ids[player.id]!,
            side: player.side,
            label: player.label,
            color: player.color,
            x: player.x,
            y: player.y,
            isPrimary: player.isPrimary,
            coverage: player.coverage,
          ),
      ],
      routes: [
        for (final route in routes)
          RouteStroke(
            id: newId(),
            kind: route.kind,
            color: route.color,
            playerId: route.playerId == null ? null : ids[route.playerId],
            points: List<Offset>.from(route.points),
          ),
      ],
      zones: [
        for (final zone in zones)
          CoverageZone(
            id: newId(),
            label: zone.label,
            x: zone.x,
            y: zone.y,
            rx: zone.rx,
            ry: zone.ry,
          ),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'playbookId': playbookId,
    'name': name,
    'description': description,
    'losYards': losYards,
    'sortOrder': sortOrder,
    'script': script,
    'formation': formation,
    'updatedAt': updatedAt.toIso8601String(),
    'players': [for (final player in players) player.toJson()],
    'routes': [for (final route in routes) route.toJson()],
    'zones': [for (final zone in zones) zone.toJson()],
  };

  static String newId() => newIdFromClock();
}

String newIdFromClock() => newId();
