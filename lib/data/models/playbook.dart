import 'ids.dart';

enum PlaybookKind {
  field('Campo'),
  wrist('Wrist coach');

  const PlaybookKind(this.label);
  final String label;

  static PlaybookKind fromName(String? raw) {
    for (final kind in PlaybookKind.values) {
      if (kind.name == raw) return kind;
    }
    return PlaybookKind.field;
  }
}

class PlaybookRecord {
  PlaybookRecord({
    required this.id,
    required this.userId,
    required this.teamId,
    required this.name,
    this.description = '',
    this.kind = PlaybookKind.field,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  factory PlaybookRecord.create({
    required String userId,
    required String teamId,
    required String name,
    String description = '',
    PlaybookKind kind = PlaybookKind.field,
  }) {
    return PlaybookRecord(
      id: newId(),
      userId: userId,
      teamId: teamId,
      name: name.trim().isEmpty ? 'Novo playbook' : name.trim(),
      description: description.trim(),
      kind: kind,
    );
  }

  factory PlaybookRecord.fromJson(Map<String, dynamic> json) {
    return PlaybookRecord(
      id: json['id'] as String,
      userId: json['userId'] as String,
      teamId: json['teamId'] as String? ?? '',
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      kind: PlaybookKind.fromName(json['kind'] as String?),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  final String id;
  final String userId;
  final String teamId;
  final String name;
  final String description;
  final PlaybookKind kind;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isWrist => kind == PlaybookKind.wrist;

  PlaybookRecord copyWith({
    String? name,
    String? description,
    String? teamId,
    PlaybookKind? kind,
    DateTime? updatedAt,
  }) {
    return PlaybookRecord(
      id: id,
      userId: userId,
      teamId: teamId ?? this.teamId,
      name: name ?? this.name,
      description: description ?? this.description,
      kind: kind ?? this.kind,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'teamId': teamId,
    'name': name,
    'description': description,
    'kind': kind.name,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };
}
