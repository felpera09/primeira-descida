import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_chrome.dart';
import '../../data/local/app_store.dart';
import '../../data/models/championship.dart';
import '../../data/models/playbook.dart';
import '../../data/models/team.dart';
import '../../data/models/user.dart';

class PlaybooksScreen extends StatelessWidget {
  const PlaybooksScreen({super.key, required this.teamId});

  final String teamId;

  @override
  Widget build(BuildContext context) {
    final store = AppStoreScope.of(context);
    final team = store.teamById(teamId);
    if (team == null || !store.canUseTeam(teamId)) {
      return AppChrome(
        title: 'Time',
        leading: IconButton(
          tooltip: 'Times',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/teams'),
        ),
        child: const Center(child: Text('Você não tem acesso a este time.')),
      );
    }
    final books = store.playbooksOfTeam(teamId);
    final champs = store.championshipsOfTeam(teamId);
    final gerente = store.isGerente(teamId);
    final canEdit = store.canEditTeamContent(teamId);
    final role = store.roleOf(teamId);
    final compact = MediaQuery.sizeOf(context).width < 700;

    return AppChrome(
      title: team.name,
      leading: IconButton(
        tooltip: 'Times',
        icon: const Icon(Icons.arrow_back),
        onPressed: () => context.go('/teams'),
      ),
      actions: [
        if (canEdit)
          if (compact)
            IconButton.filled(
              tooltip: 'Novo playbook',
              onPressed: () => _editPlaybook(context),
              icon: const Icon(Icons.add),
            )
          else
            FilledButton.icon(
              onPressed: () => _editPlaybook(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Novo playbook'),
            ),
      ],
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          compact ? 12 : 24,
          8,
          compact ? 12 : 24,
          32,
        ),
        children: [
          _TeamBanner(
            team: team,
            gerente: gerente,
            roleLabel: role?.label ?? 'Membro',
          ),
          if (gerente) ...[
            const SizedBox(height: 16),
            _AccessPanel(teamId: teamId),
          ],
          const SizedBox(height: 20),
          Text('Playbooks', style: Theme.of(context).textTheme.titleMedium),
          if (!canEdit) ...[
            const SizedBox(height: 6),
            const Text(
              'Como jogador, você pode abrir as jogadas e dar play.',
              style: TextStyle(color: TaticsColors.mist),
            ),
          ],
          const SizedBox(height: 10),
          if (books.isEmpty)
            _Empty(onCreate: canEdit ? () => _editPlaybook(context) : null)
          else
            for (var index = 0; index < books.length; index++) ...[
              if (index > 0) const SizedBox(height: 10),
              _PlaybookTile(
                book: books[index],
                playCount: store.playsOf(books[index].id).length,
                canEdit: canEdit,
                onOpen: () => context.go('/playbooks/${books[index].id}'),
                onEdit: () => _editPlaybook(context, book: books[index]),
                onDelete: () => _confirmDelete(context, books[index]),
              ),
            ],
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Campeonatos',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (canEdit)
                OutlinedButton.icon(
                  onPressed: () => _editChampionship(context),
                  icon: const Icon(Icons.emoji_events_outlined, size: 18),
                  label: const Text('Novo campeonato'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (champs.isEmpty)
            _EmptyChampionships(
              onCreate: canEdit ? () => _editChampionship(context) : null,
            )
          else
            for (var index = 0; index < champs.length; index++) ...[
              if (index > 0) const SizedBox(height: 10),
              _ChampionshipTile(
                championship: champs[index],
                gameCount: store.gamesOfChampionship(champs[index].id).length,
                canEdit: canEdit,
                onOpen: () => context.go(
                  '/teams/$teamId/championships/${champs[index].id}',
                ),
                onEdit: () =>
                    _editChampionship(context, championship: champs[index]),
                onDelete: () =>
                    _confirmDeleteChampionship(context, champs[index]),
              ),
            ],
        ],
      ),
    );
  }

  Future<void> _editPlaybook(
    BuildContext context, {
    PlaybookRecord? book,
  }) async {
    final result = await showDialog<_PlaybookDraft>(
      context: context,
      builder: (context) => _PlaybookDialog(book: book),
    );
    if (result == null || !context.mounted) return;
    final store = AppStoreScope.of(context);
    if (book == null) {
      final created = await store.createPlaybook(
        teamId: teamId,
        name: result.name,
        description: result.description,
        kind: result.kind,
      );
      if (context.mounted) context.go('/playbooks/${created.id}');
    } else {
      await store.updatePlaybook(
        book.copyWith(name: result.name, description: result.description),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, PlaybookRecord book) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Apagar playbook?'),
          content: Text('Isso apaga "${book.name}" e todas as jogadas dele.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Apagar'),
            ),
          ],
        );
      },
    );
    if (ok == true && context.mounted) {
      await AppStoreScope.of(context).deletePlaybook(book.id);
    }
  }

  Future<void> _editChampionship(
    BuildContext context, {
    ChampionshipRecord? championship,
  }) async {
    final result = await showDialog<_ChampionshipDraft>(
      context: context,
      builder: (context) => _ChampionshipDialog(championship: championship),
    );
    if (result == null || !context.mounted) return;
    final store = AppStoreScope.of(context);
    try {
      if (championship == null) {
        final created = await store.createChampionship(
          teamId: teamId,
          name: result.name,
          season: result.season,
          description: result.description,
        );
        if (context.mounted) {
          context.go('/teams/$teamId/championships/${created.id}');
        }
      } else {
        await store.updateChampionship(
          championship.copyWith(
            name: result.name,
            season: result.season,
            description: result.description,
          ),
        );
      }
    } on TeamException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _confirmDeleteChampionship(
    BuildContext context,
    ChampionshipRecord championship,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Apagar campeonato?'),
          content: Text(
            'Isso apaga "${championship.name}", todos os jogos e estatísticas dele.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Apagar'),
            ),
          ],
        );
      },
    );
    if (ok == true && context.mounted) {
      await AppStoreScope.of(context).deleteChampionship(championship.id);
    }
  }
}

class _TeamBanner extends StatelessWidget {
  const _TeamBanner({
    required this.team,
    required this.gerente,
    required this.roleLabel,
  });

  final TeamRecord team;
  final bool gerente;
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TaticsColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TaticsColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stack = constraints.maxWidth < 520;
            final info = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  roleLabel,
                  style: const TextStyle(
                    color: TaticsColors.gold,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  gerente
                      ? 'Defina se cada pessoa é técnico ou jogador e envie o código de acesso.'
                      : roleLabel == 'Técnico'
                      ? 'Você pode criar e editar playbooks e jogadas deste time.'
                      : 'Você pode visualizar as jogadas e dar play.',
                  style: const TextStyle(color: TaticsColors.mist),
                ),
              ],
            );
            final code = Column(
              crossAxisAlignment: stack
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.end,
              children: [
                const Text(
                  'Código',
                  style: TextStyle(color: TaticsColors.mist, fontSize: 12),
                ),
                SelectableText(
                  team.code,
                  style: const TextStyle(
                    color: TaticsColors.gold,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
                Wrap(
                  spacing: 4,
                  children: [
                    TextButton.icon(
                      onPressed: () => _regenerateCode(context),
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Gerar outro'),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: team.code));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Código copiado.')),
                        );
                      },
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copiar'),
                    ),
                  ],
                ),
              ],
            );
            if (!gerente) return info;
            if (stack) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [info, const SizedBox(height: 12), code],
              );
            }
            return Row(
              children: [
                Expanded(child: info),
                const SizedBox(width: 16),
                code,
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _regenerateCode(BuildContext context) async {
    final store = AppStoreScope.of(context);
    try {
      await store.regenerateTeamCode(team.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Novo código gerado. O anterior não funciona mais.'),
        ),
      );
    } on TeamException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}

class _AccessPanel extends StatefulWidget {
  const _AccessPanel({required this.teamId});

  final String teamId;

  @override
  State<_AccessPanel> createState() => _AccessPanelState();
}

class _AccessPanelState extends State<_AccessPanel> {
  bool _expanded = false;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStoreScope.of(context);
    final people = store.accessesOf(widget.teamId);
    final pending = people.where((a) => !a.isActive).toList();
    final active = people.where((a) => a.isActive).toList();
    final query = _search.text.trim().toLowerCase();
    final filteredActive = query.isEmpty
        ? active
        : active.where((a) {
            final user = store.userById(a.userId);
            final name = (user?.name ?? '').toLowerCase();
            final email = (user?.email ?? '').toLowerCase();
            return name.contains(query) || email.contains(query);
          }).toList();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: TaticsColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: pending.isNotEmpty ? TaticsColors.gold : TaticsColors.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              child: Row(
                children: [
                  const Icon(
                    Icons.manage_accounts_outlined,
                    color: TaticsColors.gold,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Acessos',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          '${active.length} membro(s)',
                          style: const TextStyle(
                            color: TaticsColors.mist,
                            fontSize: 13,
                          ),
                        ),
                        if (pending.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: TaticsColors.gold.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: TaticsColors.gold),
                            ),
                            child: Text(
                              '${pending.length} pendente(s)',
                              style: const TextStyle(
                                color: TaticsColors.gold,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    _expanded ? 'Ocultar' : 'Gerenciar',
                    style: const TextStyle(
                      color: TaticsColors.mist,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: TaticsColors.mist,
                  ),
                ],
              ),
            ),
          ),
          if (pending.isNotEmpty && !_expanded) ...[
            const Divider(height: 1, color: TaticsColors.line),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Pedidos pendentes',
                    style: TextStyle(
                      color: TaticsColors.gold,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  for (final access in pending)
                    _AccessRow(
                      access: access,
                      user: store.userById(access.userId),
                    ),
                ],
              ),
            ),
          ],
          if (_expanded) ...[
            const Divider(height: 1, color: TaticsColors.line),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Aceite pedidos e defina o perfil: técnico edita jogadas; jogador só visualiza.',
                    style: TextStyle(color: TaticsColors.mist, fontSize: 12),
                  ),
                  if (pending.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Pendentes',
                      style: TextStyle(
                        color: TaticsColors.gold,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    for (final access in pending)
                      _AccessRow(
                        access: access,
                        user: store.userById(access.userId),
                      ),
                    const Divider(height: 16, color: TaticsColors.line),
                  ],
                  if (active.length > 6) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        isDense: true,
                        prefixIcon: Icon(Icons.search, size: 18),
                        hintText: 'Filtrar membro por nome ou e-mail...',
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          for (final access in filteredActive)
                            _AccessRow(
                              access: access,
                              user: store.userById(access.userId),
                            ),
                          if (filteredActive.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'Nenhum membro encontrado.',
                                style: TextStyle(color: TaticsColors.mist),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccessRow extends StatelessWidget {
  const _AccessRow({required this.access, required this.user});

  final TeamAccess access;
  final UserAccount? user;

  @override
  Widget build(BuildContext context) {
    final store = AppStoreScope.of(context);
    final name = user?.name ?? 'Usuário';
    final email = user?.email ?? '';

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        Text(
          email,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: TaticsColors.mist, fontSize: 12),
        ),
      ],
    );

    final controls = <Widget>[
      if (access.isGerente)
        const Text(
          'Gerente',
          style: TextStyle(
            color: TaticsColors.gold,
            fontWeight: FontWeight.w800,
          ),
        )
      else if (!access.isActive) ...[
        TextButton(
          onPressed: () => store.rejectAccess(access.id),
          child: const Text('Recusar'),
        ),
        PopupMenuButton<TeamRole>(
          tooltip: 'Aceitar como',
          onSelected: (role) => store.approveAccess(access.id, role: role),
          itemBuilder: (context) => [
            for (final role in TeamRole.assignable)
              PopupMenuItem(
                value: role,
                child: Text('Aceitar como ${role.label}'),
              ),
          ],
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              'Aceitar',
              style: TextStyle(
                color: TaticsColors.gold,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ] else ...[
        DropdownButton<TeamRole>(
          value: access.role == TeamRole.gerente
              ? TeamRole.tecnico
              : (access.role == TeamRole.tecnico
                    ? TeamRole.tecnico
                    : TeamRole.jogador),
          underline: const SizedBox.shrink(),
          items: [
            for (final role in TeamRole.assignable)
              DropdownMenuItem(value: role, child: Text(role.label)),
          ],
          onChanged: (role) async {
            if (role == null || role == access.role) return;
            try {
              await store.setMemberRole(access.id, role);
            } on TeamException catch (error) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(error.message)));
            }
          },
        ),
        TextButton(
          onPressed: () => store.rejectAccess(access.id),
          child: const Text('Remover'),
        ),
      ],
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 460) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                info,
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: controls,
                ),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: info),
              ...controls,
            ],
          );
        },
      ),
    );
  }
}

class _PlaybookDraft {
  const _PlaybookDraft({
    required this.name,
    required this.description,
    required this.kind,
  });

  final String name;
  final String description;
  final PlaybookKind kind;
}

class _PlaybookDialog extends StatefulWidget {
  const _PlaybookDialog({this.book});

  final PlaybookRecord? book;

  @override
  State<_PlaybookDialog> createState() => _PlaybookDialogState();
}

class _PlaybookDialogState extends State<_PlaybookDialog> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late PlaybookKind _kind;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.book?.name ?? '');
    _description = TextEditingController(text: widget.book?.description ?? '');
    _kind = widget.book?.kind ?? PlaybookKind.field;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    return AlertDialog(
      title: Text(book == null ? 'Novo playbook' : 'Editar playbook'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _name,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nome',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _description,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Descrição',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              if (book == null) ...[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Formato',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _KindCard(
                      title: 'Campo',
                      subtitle: 'Jogadores e rotas no campo.',
                      selected: _kind == PlaybookKind.field,
                      onTap: () => setState(() => _kind = PlaybookKind.field),
                    ),
                    const SizedBox(width: 10),
                    _KindCard(
                      title: 'Wrist coach',
                      subtitle: 'Campo livre só com os nomes das rotas.',
                      selected: _kind == PlaybookKind.wrist,
                      onTap: () => setState(() => _kind = PlaybookKind.wrist),
                    ),
                  ],
                ),
              ] else
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Formato: ${book.kind.label}',
                    style: const TextStyle(color: TaticsColors.mist),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _PlaybookDraft(
              name: _name.text,
              description: _description.text,
              kind: _kind,
            ),
          ),
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}

class _KindCard extends StatelessWidget {
  const _KindCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: selected ? const Color(0xFF1E3A5F) : TaticsColors.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? const Color(0xFF60A5FA) : TaticsColors.line,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: TaticsColors.mist,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({this.onCreate});

  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            onCreate == null
                ? 'Nenhum playbook neste time ainda.'
                : 'Nenhum playbook neste time.',
            style: const TextStyle(color: TaticsColors.mist),
          ),
          if (onCreate != null) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Criar playbook'),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlaybookTile extends StatelessWidget {
  const _PlaybookTile({
    required this.book,
    required this.playCount,
    required this.canEdit,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final PlaybookRecord book;
  final int playCount;
  final bool canEdit;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: TaticsColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: TaticsColors.line),
      ),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            children: [
              const Icon(Icons.folder_outlined, color: TaticsColors.gold),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      book.description.isEmpty
                          ? '${book.kind.label}  ·  $playCount jogada(s)'
                          : '${book.kind.label}  ·  ${book.description}  ·  $playCount jogada(s)',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: TaticsColors.mist),
                    ),
                  ],
                ),
              ),
              if (canEdit) ...[
                IconButton(
                  tooltip: 'Editar',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Apagar',
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ChampionshipDraft {
  const _ChampionshipDraft({
    required this.name,
    required this.season,
    required this.description,
  });

  final String name;
  final String season;
  final String description;
}

class _ChampionshipDialog extends StatefulWidget {
  const _ChampionshipDialog({this.championship});

  final ChampionshipRecord? championship;

  @override
  State<_ChampionshipDialog> createState() => _ChampionshipDialogState();
}

class _ChampionshipDialogState extends State<_ChampionshipDialog> {
  late final TextEditingController _name;
  late final TextEditingController _season;
  late final TextEditingController _description;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.championship?.name ?? '');
    _season = TextEditingController(
      text: widget.championship?.season ?? '${DateTime.now().year}',
    );
    _description = TextEditingController(
      text: widget.championship?.description ?? '',
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _season.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.championship != null;
    return AlertDialog(
      title: Text(editing ? 'Editar campeonato' : 'Novo campeonato'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _name,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nome do campeonato',
                  hintText: 'Ex: Copa Flag Paulista',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _season,
                decoration: const InputDecoration(
                  labelText: 'Temporada / Ano',
                  hintText: 'Ex: 2026',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _description,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Descrição (opcional)',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _ChampionshipDraft(
              name: _name.text,
              season: _season.text,
              description: _description.text,
            ),
          ),
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}

class _EmptyChampionships extends StatelessWidget {
  const _EmptyChampionships({this.onCreate});

  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            onCreate == null
                ? 'Nenhum campeonato neste time ainda.'
                : 'Crie um campeonato para registrar jogos e estatísticas de Flag Football em tempo real.',
            style: const TextStyle(color: TaticsColors.mist),
          ),
          if (onCreate != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.emoji_events_outlined, size: 18),
              label: const Text('Criar campeonato'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChampionshipTile extends StatelessWidget {
  const _ChampionshipTile({
    required this.championship,
    required this.gameCount,
    required this.canEdit,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final ChampionshipRecord championship;
  final int gameCount;
  final bool canEdit;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final parts = <String>[
      if (championship.season.isNotEmpty) championship.season,
      '$gameCount jogo(s)',
      '${championship.players.length} jogador(es)',
    ];
    return Material(
      color: TaticsColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: TaticsColors.line),
      ),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            children: [
              const Icon(Icons.emoji_events_outlined, color: TaticsColors.gold),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      championship.name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      parts.join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: TaticsColors.mist),
                    ),
                  ],
                ),
              ),
              if (canEdit) ...[
                IconButton(
                  tooltip: 'Editar',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Apagar',
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
