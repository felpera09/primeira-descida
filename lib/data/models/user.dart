import 'ids.dart';

class UserAccount {
  UserAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.passwordHash,
    this.username = '',
  });

  factory UserAccount.create({
    required String name,
    required String email,
    required String passwordHash,
    String username = '',
  }) {
    return UserAccount(
      id: newId(),
      name: name.trim(),
      email: email.trim().toLowerCase(),
      passwordHash: passwordHash,
      username: username.trim().toLowerCase(),
    );
  }

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    return UserAccount(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      passwordHash: json['passwordHash'] as String? ?? '',
      username: json['username'] as String? ?? '',
    );
  }

  final String id;
  final String name;
  final String email;
  final String passwordHash;
  final String username;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'passwordHash': passwordHash,
    'username': username,
  };
}
