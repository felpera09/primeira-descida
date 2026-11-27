import 'ids.dart';

enum TeamRole {
  gerente('Gerente'),
  tecnico('Técnico'),
  jogador('Jogador');

  const TeamRole(this.label);
  final String label;

  static TeamRole fromName(String? raw) {
    if (raw == 'membro') return TeamRole.jogador;
    for (final role in TeamRole.values) {
      if (role.name == raw) return role;
    }
    return TeamRole.jogador;
  }

  /// Perfis que o gerente pode atribuir a membros.
  static const assignable = <TeamRole>[TeamRole.tecnico, TeamRole.jogador];

  bool get canEditPlays => this == TeamRole.gerente || this == TeamRole.tecnico;
}

enum AccessStatus {
  pending,
  active;

  static AccessStatus fromName(String? raw) {
    if (raw == 'active') return AccessStatus.active;
    return AccessStatus.pending;
  }
}

class TeamRecord {
  TeamRecord({
    required this.id,
    required this.name,
    required this.code,
    required this.ownerId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory TeamRecord.create({
    required String name,
    required String code,
    required String ownerId,
  }) {
    return TeamRecord(
      id: newId(),
      name: name.trim().isEmpty ? 'Novo time' : name.trim(),
      code: code,
      ownerId: ownerId,
    );
  }

  factory TeamRecord.fromJson(Map<String, dynamic> json) {
    return TeamRecord(
      id: json['id'] as String,
      name: json['name'] as String,
      code: json['code'] as String,
      ownerId: json['ownerId'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  final String id;
  final String name;
  final String code;
  final String ownerId;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'code': code,
    'ownerId': ownerId,
    'createdAt': createdAt.toIso8601String(),
  };
}

class TeamAccess {
  TeamAccess({
    required this.id,
    required this.teamId,
    required this.userId,
    required this.role,
    required this.status,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory TeamAccess.create({
    required String teamId,
    required String userId,
    required TeamRole role,
    required AccessStatus status,
  }) {
    return TeamAccess(
      id: newId(),
      teamId: teamId,
      userId: userId,
      role: role,
      status: status,
    );
  }

  factory TeamAccess.fromJson(Map<String, dynamic> json) {
    return TeamAccess(
      id: json['id'] as String,
      teamId: json['teamId'] as String,
      userId: json['userId'] as String,
      role: TeamRole.fromName(json['role'] as String?),
      status: AccessStatus.fromName(json['status'] as String?),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  final String id;
  final String teamId;
  final String userId;
  final TeamRole role;
  final AccessStatus status;
  final DateTime createdAt;

  bool get isGerente => role == TeamRole.gerente;
  bool get isTecnico => role == TeamRole.tecnico;
  bool get isJogador => role == TeamRole.jogador;
  bool get isActive => status == AccessStatus.active;
  bool get canEditPlays => isActive && role.canEditPlays;

  TeamAccess copyWith({AccessStatus? status, TeamRole? role}) {
    return TeamAccess(
      id: id,
      teamId: teamId,
      userId: userId,
      role: role ?? this.role,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'teamId': teamId,
    'userId': userId,
    'role': role.name,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
  };
}

enum AccessRequestOutcome { opened, sent }

class AccessRequest {
  const AccessRequest({required this.team, required this.outcome});

  final TeamRecord team;
  final AccessRequestOutcome outcome;
}

class TeamException implements Exception {
  const TeamException(this.message);
  final String message;

  @override
  String toString() => message;
}
