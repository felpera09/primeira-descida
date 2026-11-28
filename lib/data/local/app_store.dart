import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/championship.dart';
import '../models/play.dart';
import '../models/playbook.dart';
import '../models/team.dart';
import '../models/user.dart';

class AppStore extends ChangeNotifier {
  AppStore({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  final List<UserAccount> users = [];
  final List<TeamRecord> teams = [];
  final List<TeamAccess> accesses = [];
  final List<PlaybookRecord> playbooks = [];
  final List<Play> plays = [];
  final List<ChampionshipRecord> championships = [];
  final List<GameRecord> games = [];
  final List<GameStatEvent> gameEvents = [];
  UserAccount? currentUser;
  bool ready = false;

  List<TeamAccess> get myAccesses {
    final userId = currentUser?.id;
    if (userId == null) return const [];
    final mine = accesses.where((item) => item.userId == userId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return mine;
  }

  List<PlaybookRecord> playbooksOfTeam(String teamId) {
    final books = playbooks.where((item) => item.teamId == teamId).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return books;
  }

  List<Play> playsOf(String playbookId) {
    final items = plays.where((play) => play.playbookId == playbookId).toList()
      ..sort((a, b) {
        final byOrder = a.sortOrder.compareTo(b.sortOrder);
        if (byOrder != 0) return byOrder;
        return a.updatedAt.compareTo(b.updatedAt);
      });
    return items;
  }

  PlaybookRecord? playbookById(String id) {
    for (final item in playbooks) {
      if (item.id == id) return item;
    }
    return null;
  }

  Play? playById(String id) {
    for (final item in plays) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> load() async {
    final user = _auth.currentUser;
    if (user != null) {
      await _hydrate(user);
    }
    ready = true;
    notifyListeners();
    _auth.authStateChanges().listen((next) {
      if (next == null && currentUser != null) {
        _clear();
        ready = true;
        notifyListeners();
      }
    });
  }

  /// Cria a conta e envia o e-mail de confirmação.
  /// Retorna `true` se o e-mail de confirmação foi enviado.
  Future<bool> register({
    required String name,
    required String email,
    required String username,
    required String password,
  }) async {
    final handle = _validUsername(username);
    if (handle == null) {
      throw const AuthException(
        'O nome de usuário usa letras, números e _, com 3 a 20 caracteres.',
      );
    }
    final normalizedEmail = email.trim().toLowerCase();
    try {
      final taken = await _db.collection('usernames').doc(handle).get();
      if (taken.exists) {
        throw const AuthException('Este nome de usuário já está em uso.');
      }
    } on AuthException {
      rethrow;
    } on FirebaseException {
      throw const AuthException(
        'Não foi possível verificar o nome de usuário.',
      );
    }
    User? user;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      user = credential.user;
      if (user == null) {
        throw const AuthException('Não foi possível criar a conta.');
      }
      await user.updateDisplayName(name.trim());
      final created = user;
      final claimed = await _db.runTransaction((tx) async {
        final handleRef = _db.collection('usernames').doc(handle);
        final existing = await tx.get(handleRef);
        if (existing.exists) return false;
        tx.set(handleRef, {'uid': created.uid, 'email': normalizedEmail});
        tx.set(_db.collection('users').doc(created.uid), {
          'name': name.trim(),
          'email': normalizedEmail,
          'username': handle,
        });
        return true;
      });
      if (!claimed) {
        await created.delete();
        throw const AuthException('Este nome de usuário já está em uso.');
      }
      var emailSent = false;
      try {
        await _auth.setLanguageCode('pt-BR');
        await created.sendEmailVerification();
        emailSent = true;
      } catch (_) {
        // A conta já foi criada; o envio do e-mail é best-effort.
      }
      await _hydrate(created);
      notifyListeners();
      return emailSent;
    } on FirebaseAuthException catch (error) {
      await user?.delete();
      throw AuthException(_authMessage(error));
    } on AuthException {
      rethrow;
    } on FirebaseException {
      await user?.delete();
      throw const AuthException('Este nome de usuário já está em uso.');
    }
  }

  Future<void> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final email = await _emailForLogin(identifier);
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException('E-mail, usuário ou senha inválidos.');
      }
      await _hydrate(user);
      notifyListeners();
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthException(_authMessage(error));
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    _clear();
    notifyListeners();
  }

  Future<TeamRecord> createTeam({required String name}) async {
    final user = _requireUser();
    final team = TeamRecord.create(
      name: name,
      code: _newTeamCode(),
      ownerId: user.id,
    );
    final access = TeamAccess.create(
      teamId: team.id,
      userId: user.id,
      role: TeamRole.gerente,
      status: AccessStatus.active,
    );
    await _db.collection('teams').doc(team.id).set(team.toJson());
    await _db.collection('inviteCodes').doc(team.code).set({
      'teamId': team.id,
      'teamName': team.name,
      'ownerId': user.id,
    });
    await _writeMembership(access, user);
    teams.add(team);
    accesses.add(access);
    notifyListeners();
    return team;
  }

  Future<String> regenerateTeamCode(String teamId) async {
    if (!isGerente(teamId)) {
      throw const TeamException('Só o gerente pode gerar um novo código.');
    }
    final team = teamById(teamId);
    if (team == null) {
      throw const TeamException('Time não encontrado.');
    }
    final next = _newTeamCode(except: team.code);
    final batch = _db.batch();
    batch.delete(_db.collection('inviteCodes').doc(team.code));
    batch.set(_db.collection('inviteCodes').doc(next), {
      'teamId': team.id,
      'teamName': team.name,
      'ownerId': team.ownerId,
    });
    batch.update(_db.collection('teams').doc(team.id), {'code': next});
    await batch.commit();
    final index = teams.indexWhere((item) => item.id == team.id);
    if (index >= 0) {
      teams[index] = TeamRecord(
        id: team.id,
        name: team.name,
        code: next,
        ownerId: team.ownerId,
        createdAt: team.createdAt,
      );
    }
    notifyListeners();
    return next;
  }

  Future<AccessRequest> requestAccess(String rawCode) async {
    final user = _requireUser();
    final code = rawCode.trim().toUpperCase();
    final snap = await _db.collection('inviteCodes').doc(code).get();
    if (!snap.exists) {
      throw const TeamException('Nenhum time encontrado com este código.');
    }
    final data = snap.data()!;
    final teamId = data['teamId'] as String;
    final existing = accessOf(teamId, user.id);
    if (existing != null) {
      if (existing.isActive) {
        final known = teamById(teamId);
        if (known != null) {
          return AccessRequest(
            team: known,
            outcome: AccessRequestOutcome.opened,
          );
        }
      } else {
        throw const TeamException('Seu pedido já está com o gerente.');
      }
    }
    final access = TeamAccess.create(
      teamId: teamId,
      userId: user.id,
      role: TeamRole.jogador,
      status: AccessStatus.pending,
    );
    await _writeMembership(access, user);
    final teamSnap = await _db.collection('teams').doc(teamId).get();
    if (!teamSnap.exists || teamSnap.data() == null) {
      throw const TeamException('Nenhum time encontrado com este código.');
    }
    final team = TeamRecord.fromJson(teamSnap.data()!);
    if (!teams.any((item) => item.id == team.id)) teams.add(team);
    accesses.add(access);
    notifyListeners();
    return AccessRequest(team: team, outcome: AccessRequestOutcome.sent);
  }

  Future<void> approveAccess(
    String accessId, {
    TeamRole role = TeamRole.jogador,
  }) async {
    final access = _accessById(accessId);
    if (access == null || !isGerente(access.teamId) || access.isGerente) return;
    final assigned = role == TeamRole.gerente ? TeamRole.jogador : role;
    final next = access.copyWith(status: AccessStatus.active, role: assigned);
    final person = userById(access.userId);
    await _writeMembership(
      next,
      person ??
          UserAccount(
            id: access.userId,
            name: 'Usuário',
            email: '',
            passwordHash: '',
          ),
    );
    final index = accesses.indexWhere((item) => item.id == accessId);
    if (index >= 0) accesses[index] = next;
    notifyListeners();
  }

  Future<void> setMemberRole(String accessId, TeamRole role) async {
    final access = _accessById(accessId);
    if (access == null || !isGerente(access.teamId) || access.isGerente) {
      throw const TeamException('Só o gerente pode alterar o perfil.');
    }
    if (!access.isActive) {
      throw const TeamException('Aceite o pedido antes de definir o perfil.');
    }
    if (role == TeamRole.gerente) {
      throw const TeamException('Não é possível atribuir o perfil de gerente.');
    }
    final next = access.copyWith(role: role);
    final person = userById(access.userId);
    await _writeMembership(
      next,
      person ??
          UserAccount(
            id: access.userId,
            name: 'Usuário',
            email: '',
            passwordHash: '',
          ),
    );
    final index = accesses.indexWhere((item) => item.id == accessId);
    if (index >= 0) accesses[index] = next;
    notifyListeners();
  }

  Future<void> rejectAccess(String accessId) async {
    final access = _accessById(accessId);
    if (access == null || !isGerente(access.teamId) || access.isGerente) return;
    final batch = _db.batch();
    batch.delete(_memberRef(access.teamId, access.userId));
    batch.delete(_membershipRef(access.userId, access.teamId));
    await batch.commit();
    accesses.removeWhere((item) => item.id == accessId);
    notifyListeners();
  }

  Future<PlaybookRecord> createPlaybook({
    required String teamId,
    required String name,
    String description = '',
    PlaybookKind kind = PlaybookKind.field,
  }) async {
    final user = _requireUser();
    if (!canEditTeamContent(teamId)) {
      throw const TeamException('Só técnico ou gerente podem criar playbooks.');
    }
    final record = PlaybookRecord.create(
      userId: user.id,
      teamId: teamId,
      name: name,
      description: description,
      kind: kind,
    );
    await _playbookRef(teamId, record.id).set(record.toJson());
    playbooks.insert(0, record);
    notifyListeners();
    return record;
  }

  Future<void> updatePlaybook(PlaybookRecord record) async {
    if (!canEditTeamContent(record.teamId)) {
      throw const TeamException(
        'Só técnico ou gerente podem editar playbooks.',
      );
    }
    final next = record.copyWith(updatedAt: DateTime.now());
    await _playbookRef(next.teamId, next.id).set(next.toJson());
    final index = playbooks.indexWhere((item) => item.id == next.id);
    if (index >= 0) playbooks[index] = next;
    notifyListeners();
  }

  Future<void> deletePlaybook(String id) async {
    final book = playbookById(id);
    if (book == null) return;
    if (!canEditTeamContent(book.teamId)) {
      throw const TeamException(
        'Só técnico ou gerente podem excluir playbooks.',
      );
    }
    final ref = _playbookRef(book.teamId, book.id);
    final stored = await ref.collection('plays').get();
    final batch = _db.batch();
    for (final doc in stored.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(ref);
    await batch.commit();
    playbooks.removeWhere((item) => item.id == id);
    plays.removeWhere((item) => item.playbookId == id);
    notifyListeners();
  }

  Future<void> reorderPlays(String playbookId, List<String> orderedIds) async {
    final book = playbookById(playbookId);
    if (book == null) return;
    if (!canEditTeamContent(book.teamId)) {
      throw const TeamException(
        'Só técnico ou gerente podem reordenar jogadas.',
      );
    }
    final batch = _db.batch();
    for (var i = 0; i < orderedIds.length; i++) {
      final index = plays.indexWhere((play) => play.id == orderedIds[i]);
      if (index < 0 || plays[index].playbookId != playbookId) continue;
      plays[index] = plays[index].copyWith(sortOrder: i);
      batch.update(_playRef(book.teamId, playbookId, orderedIds[i]), {
        'sortOrder': i,
      });
    }
    await batch.commit();
    notifyListeners();
  }

  Future<Play> savePlay(Play play) async {
    final book = playbookById(play.playbookId);
    if (book == null) {
      throw const TeamException('Playbook não encontrado.');
    }
    if (!canEditTeamContent(book.teamId)) {
      throw const TeamException('Só técnico ou gerente podem salvar jogadas.');
    }
    final index = plays.indexWhere((item) => item.id == play.id);
    final saved = play.copyWith(
      updatedAt: DateTime.now(),
      sortOrder: index >= 0 ? play.sortOrder : _nextSortOrder(play.playbookId),
    );
    await _playRef(book.teamId, book.id, saved.id).set(saved.toJson());
    if (index >= 0) {
      plays[index] = saved;
    } else {
      plays.insert(0, saved);
    }
    final bookIndex = playbooks.indexWhere((item) => item.id == book.id);
    if (bookIndex >= 0) {
      playbooks[bookIndex] = playbooks[bookIndex].copyWith(
        updatedAt: DateTime.now(),
      );
    }
    notifyListeners();
    return saved;
  }

  Future<void> deletePlay(String id) async {
    final play = playById(id);
    final book = play == null ? null : playbookById(play.playbookId);
    if (book != null && !canEditTeamContent(book.teamId)) {
      throw const TeamException('Só técnico ou gerente podem excluir jogadas.');
    }
    if (play != null && book != null) {
      await _playRef(book.teamId, book.id, play.id).delete();
    }
    plays.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  Future<Play> duplicatePlay(Play play) async {
    final book = playbookById(play.playbookId);
    if (book == null) {
      throw const TeamException('Playbook não encontrado.');
    }
    if (!canEditTeamContent(book.teamId)) {
      throw const TeamException('Só técnico ou gerente podem copiar jogadas.');
    }
    final copy = play.duplicate().copyWith(
      sortOrder: _nextSortOrder(play.playbookId),
    );
    await _playRef(book.teamId, book.id, copy.id).set(copy.toJson());
    plays.add(copy);
    notifyListeners();
    return copy;
  }

  Future<int> copyPlaysToPlaybook({
    required List<String> playIds,
    required String targetPlaybookId,
  }) async {
    final target = playbookById(targetPlaybookId);
    if (target == null) {
      throw const TeamException('Playbook de destino não encontrado.');
    }
    if (!canEditTeamContent(target.teamId)) {
      throw const TeamException('Só técnico ou gerente podem copiar jogadas.');
    }
    final selected = <Play>[];
    for (final id in playIds) {
      final play = playById(id);
      if (play == null) continue;
      final source = playbookById(play.playbookId);
      if (source == null) continue;
      if (source.teamId != target.teamId) {
        throw const TeamException(
          'Só é possível copiar jogadas entre playbooks do mesmo time.',
        );
      }
      if (source.kind != target.kind) {
        throw const TeamException(
          'O playbook de destino precisa ser do mesmo tipo.',
        );
      }
      if (source.id == target.id) continue;
      selected.add(play);
    }
    if (selected.isEmpty) {
      throw const TeamException('Nenhuma jogada válida para copiar.');
    }

    final batch = _db.batch();
    final copies = <Play>[];
    var order = _nextSortOrder(target.id);
    final now = DateTime.now();
    for (final play in selected) {
      final copy = play.duplicate().copyWith(
        playbookId: target.id,
        name: play.name,
        sortOrder: order++,
        updatedAt: now,
      );
      copies.add(copy);
      batch.set(_playRef(target.teamId, target.id, copy.id), copy.toJson());
    }
    batch.set(_playbookRef(target.teamId, target.id), {
      ...target.toJson(),
      'updatedAt': now.toIso8601String(),
    });
    await batch.commit();
    plays.addAll(copies);
    final bookIndex = playbooks.indexWhere((item) => item.id == target.id);
    if (bookIndex >= 0) {
      playbooks[bookIndex] = playbooks[bookIndex].copyWith(updatedAt: now);
    }
    notifyListeners();
    return copies.length;
  }

  List<ChampionshipRecord> championshipsOfTeam(String teamId) {
    final items = championships.where((item) => item.teamId == teamId).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return items;
  }

  ChampionshipRecord? championshipById(String id) {
    for (final item in championships) {
      if (item.id == id) return item;
    }
    return null;
  }

  List<GameRecord> gamesOfChampionship(String championshipId) {
    final items =
        games.where((item) => item.championshipId == championshipId).toList()
          ..sort((a, b) => b.playedAt.compareTo(a.playedAt));
    return items;
  }

  GameRecord? gameById(String id) {
    for (final item in games) {
      if (item.id == id) return item;
    }
    return null;
  }

  List<GameStatEvent> eventsOfGame(String gameId) {
    final items = gameEvents.where((item) => item.gameId == gameId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  List<GameStatEvent> eventsOfChampionship(String championshipId) {
    final gameIds = {
      for (final game in games)
        if (game.championshipId == championshipId) game.id,
    };
    return [
      for (final event in gameEvents)
        if (gameIds.contains(event.gameId)) event,
    ];
  }

  Future<ChampionshipRecord> createChampionship({
    required String teamId,
    required String name,
    String season = '',
    String description = '',
  }) async {
    _requireUser();
    if (!canEditTeamContent(teamId)) {
      throw const TeamException(
        'Só técnico ou gerente podem criar campeonatos.',
      );
    }
    final record = ChampionshipRecord.create(
      teamId: teamId,
      name: name,
      season: season,
      description: description,
    );
    await _championshipRef(teamId, record.id).set(record.toJson());
    championships.insert(0, record);
    notifyListeners();
    return record;
  }

  Future<void> updateChampionship(ChampionshipRecord record) async {
    if (!canEditTeamContent(record.teamId)) {
      throw const TeamException(
        'Só técnico ou gerente podem editar campeonatos.',
      );
    }
    final next = record.copyWith(updatedAt: DateTime.now());
    await _championshipRef(next.teamId, next.id).set(next.toJson());
    final index = championships.indexWhere((item) => item.id == next.id);
    if (index >= 0) championships[index] = next;
    notifyListeners();
  }

  Future<void> deleteChampionship(String id) async {
    final champ = championshipById(id);
    if (champ == null) return;
    if (!canEditTeamContent(champ.teamId)) {
      throw const TeamException(
        'Só técnico ou gerente podem excluir campeonatos.',
      );
    }
    final champRef = _championshipRef(champ.teamId, champ.id);
    final storedGames = await champRef.collection('games').get();
    final batch = _db.batch();
    for (final gameDoc in storedGames.docs) {
      final storedEvents = await gameDoc.reference.collection('events').get();
      for (final ev in storedEvents.docs) {
        batch.delete(ev.reference);
      }
      batch.delete(gameDoc.reference);
    }
    batch.delete(champRef);
    await batch.commit();
    final removedGameIds = {
      for (final game in games)
        if (game.championshipId == id) game.id,
    };
    championships.removeWhere((item) => item.id == id);
    games.removeWhere((item) => item.championshipId == id);
    gameEvents.removeWhere((item) => removedGameIds.contains(item.gameId));
    notifyListeners();
  }

  Future<ChampionshipPlayer> addChampionshipPlayer({
    required String championshipId,
    required String name,
    String number = '',
    String position = '',
    String userId = '',
    String photoDataUrl = '',
  }) async {
    final champ = championshipById(championshipId);
    if (champ == null) {
      throw const TeamException('Campeonato não encontrado.');
    }
    if (!canEditTeamContent(champ.teamId)) {
      throw const TeamException(
        'Só técnico ou gerente podem gerenciar o elenco.',
      );
    }
    final player = ChampionshipPlayer.create(
      name: name,
      number: number,
      position: position,
      userId: userId,
      photoDataUrl: photoDataUrl,
    );
    final updated = champ.copyWith(
      players: [...champ.players, player],
      updatedAt: DateTime.now(),
    );
    await _championshipRef(champ.teamId, champ.id).set(updated.toJson());
    final index = championships.indexWhere((item) => item.id == champ.id);
    if (index >= 0) championships[index] = updated;
    notifyListeners();
    return player;
  }

  Future<void> updateChampionshipPlayer({
    required String championshipId,
    required ChampionshipPlayer player,
  }) async {
    final champ = championshipById(championshipId);
    if (champ == null) {
      throw const TeamException('Campeonato não encontrado.');
    }
    if (!canEditTeamContent(champ.teamId)) {
      throw const TeamException(
        'Só técnico ou gerente podem gerenciar o elenco.',
      );
    }
    final cleaned = player.copyWith(
      name: player.name.trim().isEmpty ? 'Jogador' : player.name.trim(),
      number: player.number.trim(),
      position: player.position.trim().toUpperCase(),
    );
    final updated = champ.copyWith(
      players: [
        for (final p in champ.players)
          if (p.id == cleaned.id) cleaned else p,
      ],
      updatedAt: DateTime.now(),
    );
    await _championshipRef(champ.teamId, champ.id).set(updated.toJson());
    final index = championships.indexWhere((item) => item.id == champ.id);
    if (index >= 0) championships[index] = updated;
    notifyListeners();
  }

  Future<void> removeChampionshipPlayer({
    required String championshipId,
    required String playerId,
  }) async {
    final champ = championshipById(championshipId);
    if (champ == null) return;
    if (!canEditTeamContent(champ.teamId)) {
      throw const TeamException(
        'Só técnico ou gerente podem gerenciar o elenco.',
      );
    }
    final updated = champ.copyWith(
      players: [
        for (final p in champ.players)
          if (p.id != playerId) p,
      ],
      updatedAt: DateTime.now(),
    );
    await _championshipRef(champ.teamId, champ.id).set(updated.toJson());
    final index = championships.indexWhere((item) => item.id == champ.id);
    if (index >= 0) championships[index] = updated;
    notifyListeners();
  }

  Future<GameRecord> createGame({
    required String championshipId,
    required String opponent,
    String round = '',
    DateTime? playedAt,
  }) async {
    final champ = championshipById(championshipId);
    if (champ == null) {
      throw const TeamException('Campeonato não encontrado.');
    }
    if (!canEditTeamContent(champ.teamId)) {
      throw const TeamException('Só técnico ou gerente podem criar jogos.');
    }
    final game = GameRecord.create(
      championshipId: champ.id,
      teamId: champ.teamId,
      opponent: opponent,
      round: round,
      playedAt: playedAt,
    );
    await _gameRef(champ.teamId, champ.id, game.id).set(game.toJson());
    games.insert(0, game);
    notifyListeners();
    return game;
  }

  Future<void> updateGame(GameRecord game) async {
    if (!canEditTeamContent(game.teamId)) {
      throw const TeamException('Só técnico ou gerente podem editar jogos.');
    }
    final next = game.copyWith(updatedAt: DateTime.now());
    await _gameRef(
      next.teamId,
      next.championshipId,
      next.id,
    ).set(next.toJson());
    final index = games.indexWhere((item) => item.id == next.id);
    if (index >= 0) {
      games[index] = next;
    } else {
      games.insert(0, next);
    }
    notifyListeners();
  }

  Future<void> deleteGame(String gameId) async {
    final game = gameById(gameId);
    if (game == null) return;
    if (!canEditTeamContent(game.teamId)) {
      throw const TeamException('Só técnico ou gerente podem excluir jogos.');
    }
    final ref = _gameRef(game.teamId, game.championshipId, game.id);
    final storedEvents = await ref.collection('events').get();
    final batch = _db.batch();
    for (final doc in storedEvents.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(ref);
    await batch.commit();
    games.removeWhere((item) => item.id == gameId);
    gameEvents.removeWhere((item) => item.gameId == gameId);
    notifyListeners();
  }

  Future<GameStatEvent> addGameEvent({
    required GameRecord game,
    required StatEventType type,
    required String primaryPlayerId,
    String secondaryPlayerId = '',
    int yards = 0,
    bool touchdown = false,
    int extraPoint = 0,
    String note = '',
  }) async {
    if (!canEditTeamContent(game.teamId)) {
      throw const TeamException(
        'Só técnico ou gerente podem registrar estatísticas.',
      );
    }
    final event = GameStatEvent.create(
      gameId: game.id,
      type: type,
      primaryPlayerId: primaryPlayerId,
      secondaryPlayerId: secondaryPlayerId,
      yards: yards,
      touchdown: touchdown,
      extraPoint: extraPoint,
      note: note,
    );
    await _eventRef(
      game.teamId,
      game.championshipId,
      game.id,
      event.id,
    ).set(event.toJson());
    gameEvents.add(event);
    notifyListeners();
    return event;
  }

  Future<void> deleteGameEvent({
    required GameRecord game,
    required String eventId,
  }) async {
    if (!canEditTeamContent(game.teamId)) {
      throw const TeamException('Só técnico ou gerente podem remover lances.');
    }
    await _eventRef(
      game.teamId,
      game.championshipId,
      game.id,
      eventId,
    ).delete();
    gameEvents.removeWhere((item) => item.id == eventId);
    notifyListeners();
  }

  Future<void> clearGame(GameRecord game) async {
    if (!canEditTeamContent(game.teamId)) {
      throw const TeamException(
        'Só técnico ou gerente podem limpar os lances.',
      );
    }
    final gameRef = _gameRef(game.teamId, game.championshipId, game.id);
    final eventsSnap = await gameRef.collection('events').get();
    final updated = game.copyWith(opponentScore: 0, updatedAt: DateTime.now());
    final docs = eventsSnap.docs;
    const chunkSize = 400;
    for (var i = 0; i < docs.length; i += chunkSize) {
      final batch = _db.batch();
      final end = (i + chunkSize < docs.length) ? i + chunkSize : docs.length;
      for (var j = i; j < end; j++) {
        batch.delete(docs[j].reference);
      }
      if (end == docs.length) {
        batch.set(gameRef, updated.toJson());
      }
      await batch.commit();
    }
    if (docs.isEmpty) {
      await gameRef.set(updated.toJson());
    }
    gameEvents.removeWhere((item) => item.gameId == game.id);
    final index = games.indexWhere((item) => item.id == game.id);
    if (index >= 0) {
      games[index] = updated;
    }
    notifyListeners();
  }

  Stream<ChampionshipRecord?> watchChampionship(
    String teamId,
    String championshipId,
  ) {
    return _championshipRef(teamId, championshipId).snapshots().map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null || data.isEmpty) return null;
      final record = ChampionshipRecord.fromJson(data);
      final index = championships.indexWhere((item) => item.id == record.id);
      if (index >= 0) {
        championships[index] = record;
      } else {
        championships.add(record);
      }
      return record;
    });
  }

  Stream<GameRecord?> watchGame(
    String teamId,
    String championshipId,
    String gameId,
  ) {
    return _gameRef(teamId, championshipId, gameId).snapshots().map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null || data.isEmpty) return null;
      final record = GameRecord.fromJson(data);
      final index = games.indexWhere((item) => item.id == record.id);
      if (index >= 0) {
        games[index] = record;
      } else {
        games.add(record);
      }
      return record;
    });
  }

  Stream<List<GameStatEvent>> watchGameEvents(
    String teamId,
    String championshipId,
    String gameId,
  ) {
    return _gameRef(
      teamId,
      championshipId,
      gameId,
    ).collection('events').snapshots().map((snap) {
      final items = [
        for (final doc in snap.docs)
          if (doc.data().isNotEmpty) GameStatEvent.fromJson(doc.data()),
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      gameEvents.removeWhere((item) => item.gameId == gameId);
      gameEvents.addAll(items);
      return items;
    });
  }

  TeamRecord? teamById(String id) {
    for (final team in teams) {
      if (team.id == id) return team;
    }
    return null;
  }

  TeamAccess? accessOf(String teamId, String? userId) {
    if (userId == null) return null;
    for (final access in accesses) {
      if (access.teamId == teamId && access.userId == userId) return access;
    }
    return null;
  }

  bool canUseTeam(String teamId) {
    return accessOf(teamId, currentUser?.id)?.isActive ?? false;
  }

  bool isGerente(String teamId) {
    final access = accessOf(teamId, currentUser?.id);
    return access != null && access.isGerente && access.isActive;
  }

  bool canEditTeamContent(String teamId) {
    final access = accessOf(teamId, currentUser?.id);
    return access?.canEditPlays ?? false;
  }

  TeamRole? roleOf(String teamId) {
    return accessOf(teamId, currentUser?.id)?.role;
  }

  List<TeamAccess> accessesOf(String teamId) {
    int rank(TeamRole role) => switch (role) {
      TeamRole.gerente => 0,
      TeamRole.tecnico => 1,
      TeamRole.jogador => 2,
    };
    final items = accesses.where((item) => item.teamId == teamId).toList()
      ..sort((a, b) {
        final byRole = rank(a.role).compareTo(rank(b.role));
        if (byRole != 0) return byRole;
        return a.createdAt.compareTo(b.createdAt);
      });
    return items;
  }

  UserAccount? userById(String id) {
    for (final user in users) {
      if (user.id == id) return user;
    }
    return null;
  }

  Future<void> _hydrate(User user) async {
    final profile = await _db.collection('users').doc(user.uid).get();
    final name = (profile.data()?['name'] as String?)?.trim();
    currentUser = UserAccount(
      id: user.uid,
      name: (name == null || name.isEmpty)
          ? (user.displayName ?? 'Jogador')
          : name,
      email: user.email ?? '',
      passwordHash: '',
      username: (profile.data()?['username'] as String?)?.trim() ?? '',
    );
    users
      ..clear()
      ..add(currentUser!);
    teams.clear();
    accesses.clear();
    playbooks.clear();
    plays.clear();
    championships.clear();
    games.clear();
    gameEvents.clear();

    final memberships = await _db
        .collection('users')
        .doc(user.uid)
        .collection('memberships')
        .get();
    for (final membership in memberships.docs) {
      final teamId = membership.id;
      final data = membership.data();
      final teamSnap = await _db.collection('teams').doc(teamId).get();
      if (!teamSnap.exists || teamSnap.data() == null) continue;
      final team = TeamRecord.fromJson(teamSnap.data()!);
      teams.add(team);
      final status = AccessStatus.fromName(data['status'] as String?);
      if (status == AccessStatus.active) {
        final members = await _db
            .collection('teams')
            .doc(teamId)
            .collection('members')
            .get();
        for (final member in members.docs) {
          _rememberMember(teamId, member.id, member.data());
        }
        final books = await _db
            .collection('teams')
            .doc(teamId)
            .collection('playbooks')
            .get();
        for (final book in books.docs) {
          if (book.data().isEmpty) continue;
          final record = PlaybookRecord.fromJson(book.data());
          playbooks.add(record);
          final storedPlays = await book.reference.collection('plays').get();
          for (final play in storedPlays.docs) {
            plays.add(Play.fromJson(play.data()));
          }
        }
        final storedChamps = await _db
            .collection('teams')
            .doc(teamId)
            .collection('championships')
            .get();
        for (final champ in storedChamps.docs) {
          if (champ.data().isEmpty) continue;
          final record = ChampionshipRecord.fromJson(champ.data());
          championships.add(record);
          final storedGames = await champ.reference.collection('games').get();
          for (final gameDoc in storedGames.docs) {
            if (gameDoc.data().isEmpty) continue;
            final game = GameRecord.fromJson(gameDoc.data());
            games.add(game);
            final storedEvents = await gameDoc.reference
                .collection('events')
                .get();
            for (final ev in storedEvents.docs) {
              if (ev.data().isEmpty) continue;
              gameEvents.add(GameStatEvent.fromJson(ev.data()));
            }
          }
        }
      } else {
        accesses.add(
          TeamAccess(
            id: '${teamId}_${user.uid}',
            teamId: teamId,
            userId: user.uid,
            role: TeamRole.fromName(data['role'] as String?),
            status: status,
            createdAt:
                DateTime.tryParse(data['createdAt'] as String? ?? '') ??
                DateTime.now(),
          ),
        );
      }
    }
  }

  void _rememberMember(
    String teamId,
    String userId,
    Map<String, dynamic> data,
  ) {
    final account = UserAccount(
      id: userId,
      name: data['name'] as String? ?? 'Usuário',
      email: data['email'] as String? ?? '',
      passwordHash: '',
    );
    if (!users.any((item) => item.id == userId)) users.add(account);
    accesses.removeWhere(
      (item) => item.teamId == teamId && item.userId == userId,
    );
    accesses.add(
      TeamAccess(
        id: '${teamId}_$userId',
        teamId: teamId,
        userId: userId,
        role: TeamRole.fromName(data['role'] as String?),
        status: AccessStatus.fromName(data['status'] as String?),
        createdAt:
            DateTime.tryParse(data['createdAt'] as String? ?? '') ??
            DateTime.now(),
      ),
    );
  }

  Future<void> _writeMembership(TeamAccess access, UserAccount person) async {
    final payload = {
      'uid': person.id,
      'role': access.role.name,
      'status': access.status.name,
      'name': person.name,
      'email': person.email,
      'createdAt': access.createdAt.toIso8601String(),
    };
    final batch = _db.batch();
    batch.set(_memberRef(access.teamId, person.id), payload);
    batch.set(_membershipRef(person.id, access.teamId), {
      'role': access.role.name,
      'status': access.status.name,
      'createdAt': access.createdAt.toIso8601String(),
    });
    await batch.commit();
  }

  void _clear() {
    currentUser = null;
    users.clear();
    teams.clear();
    accesses.clear();
    playbooks.clear();
    plays.clear();
    championships.clear();
    games.clear();
    gameEvents.clear();
  }

  UserAccount _requireUser() {
    final user = currentUser;
    if (user == null) throw const AuthException('Faça login para continuar.');
    return user;
  }

  TeamAccess? _accessById(String id) {
    for (final access in accesses) {
      if (access.id == id) return access;
    }
    return null;
  }

  int _nextSortOrder(String playbookId) {
    final mine = plays.where((play) => play.playbookId == playbookId);
    if (mine.isEmpty) return 0;
    return mine.map((play) => play.sortOrder).reduce((a, b) => a > b ? a : b) +
        1;
  }

  String _newTeamCode({String? except}) {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    while (true) {
      final code = String.fromCharCodes([
        for (var i = 0; i < 6; i++)
          alphabet.codeUnitAt(random.nextInt(alphabet.length)),
      ]);
      if (code == except) continue;
      if (teams.every((team) => team.code != code)) return code;
    }
  }

  DocumentReference<Map<String, dynamic>> _memberRef(
    String teamId,
    String userId,
  ) {
    return _db
        .collection('teams')
        .doc(teamId)
        .collection('members')
        .doc(userId);
  }

  DocumentReference<Map<String, dynamic>> _membershipRef(
    String userId,
    String teamId,
  ) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('memberships')
        .doc(teamId);
  }

  DocumentReference<Map<String, dynamic>> _playbookRef(
    String teamId,
    String playbookId,
  ) {
    return _db
        .collection('teams')
        .doc(teamId)
        .collection('playbooks')
        .doc(playbookId);
  }

  DocumentReference<Map<String, dynamic>> _playRef(
    String teamId,
    String playbookId,
    String playId,
  ) {
    return _playbookRef(teamId, playbookId).collection('plays').doc(playId);
  }

  DocumentReference<Map<String, dynamic>> _championshipRef(
    String teamId,
    String championshipId,
  ) {
    return _db
        .collection('teams')
        .doc(teamId)
        .collection('championships')
        .doc(championshipId);
  }

  DocumentReference<Map<String, dynamic>> _gameRef(
    String teamId,
    String championshipId,
    String gameId,
  ) {
    return _championshipRef(
      teamId,
      championshipId,
    ).collection('games').doc(gameId);
  }

  DocumentReference<Map<String, dynamic>> _eventRef(
    String teamId,
    String championshipId,
    String gameId,
    String eventId,
  ) {
    return _gameRef(
      teamId,
      championshipId,
      gameId,
    ).collection('events').doc(eventId);
  }

  String? _validUsername(String raw) {
    final value = raw.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(value)) return null;
    return value;
  }

  Future<String> _emailForLogin(String raw) async {
    final value = raw.trim();
    if (value.contains('@')) return value.toLowerCase();
    final handle = _validUsername(value);
    if (handle == null) {
      throw const AuthException('E-mail, usuário ou senha inválidos.');
    }
    DocumentSnapshot<Map<String, dynamic>> snap;
    try {
      snap = await _db.collection('usernames').doc(handle).get();
    } on FirebaseException {
      throw const AuthException('Não foi possível entrar. Tente de novo.');
    }
    final email = snap.data()?['email'] as String?;
    if (email == null || email.isEmpty) {
      throw const AuthException('E-mail, usuário ou senha inválidos.');
    }
    return email;
  }

  String _authMessage(FirebaseAuthException error) {
    return switch (error.code) {
      'invalid-email' => 'Informe um e-mail válido.',
      'email-already-in-use' => 'Já existe uma conta com este e-mail.',
      'weak-password' => 'A senha precisa ter pelo menos 6 caracteres.',
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' => 'E-mail, usuário ou senha inválidos.',
      _ => 'Não foi possível entrar. Tente de novo.',
    };
  }
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AppStoreScope extends InheritedNotifier<AppStore> {
  const AppStoreScope({
    super.key,
    required AppStore store,
    required super.child,
  }) : super(notifier: store);

  static AppStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStoreScope>();
    assert(scope != null, 'AppStoreScope não encontrado.');
    return scope!.notifier!;
  }
}
