import '../models/play.dart';
import '../models/playbook.dart';
import '../models/team.dart';
import '../models/user.dart';

/// Contrato do backend compartilhado.
///
/// Hoje o aplicativo usa [AppStore] com SharedPreferences. Quando o Firebase
/// estiver configurado, uma implementação desta interface (Firestore) pode
/// substituir a persistência sem mudar as telas.
///
/// Coleções previstas:
/// - `users/{userId}`
/// - `teams/{teamId}` com `code`, `name` e `ownerId` (gerente)
/// - `accesses/{accessId}` com `teamId`, `userId`, `role` e `status`
/// - `playbooks/{playbookId}` com `teamId`
/// - `plays/{playId}` com `playbookId`
abstract class TaticsBackend {
  Future<UserAccount?> signIn({
    required String email,
    required String password,
  });

  Future<void> signOut();

  Future<TeamRecord> createTeam({
    required String name,
    required String ownerId,
  });

  Future<AccessRequest> requestAccess({
    required String userId,
    required String code,
  });

  Future<void> setAccessStatus({
    required String accessId,
    required AccessStatus status,
  });

  Future<List<PlaybookRecord>> playbooksOf(String teamId);

  Future<void> savePlaybook(PlaybookRecord playbook);

  Future<void> deletePlaybook(String playbookId);

  Future<List<Play>> playsOf(String playbookId);

  Future<void> savePlay(Play play);

  Future<void> deletePlay(String playId);
}
